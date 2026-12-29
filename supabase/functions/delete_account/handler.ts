// delete_account (#656): deletes the caller's account and everything of
// theirs, as App Store Guideline 5.1.1(v) requires. The caller is known only
// by their JWT: there is no user id in the request to spoof, so you can only
// delete yourself.
//
// Order, each step safe to run again if a later one fails:
//   1. Sign in with Apple: an Apple user's token is revoked (Apple's
//      /auth/revoke), from an authorization code the app gets by showing the
//      Apple sheet once more. Nothing is deleted if it fails.
//   2. PostHog: the persons with the random ids the app sends, and their
//      events (#670). An app that never sent analytics sends no ids. Before
//      Storage: nothing of ours is deleted if it fails.
//   3. Storage: every file under `<user id>/` in `trip-photos` and
//      `avatars` (Postgres can't delete Storage objects).
//   4. RevenueCat: the customer record (an unknown one counts as done).
//   5. `revenuecat_events`: the user's id is removed; the event ids stay so a
//      redelivered webhook isn't credited twice.
//   6. The auth user: every table cascades from it (profiles, trips and all
//      under them, entitlements, the pass ledger, client_events…;
//      `delete_account.test.sql` checks none is missed).

import { analyticsIdsFrom } from "./posthog.ts";

// deno-lint-ignore no-explicit-any
type SupabaseClient = any;

export const BUCKETS = ["trip-photos", "avatars"] as const;

export interface StorageEntry {
  name: string;
  // Null for a folder.
  id: string | null;
}

export interface Deps {
  authClient: (authHeader: string) => SupabaseClient;
  storage: {
    // One page of [prefix]'s entries.
    list: (
      bucket: string,
      prefix: string,
      offset: number,
    ) => Promise<StorageEntry[]>;
    remove: (bucket: string, paths: string[]) => Promise<void>;
  };
  deleteRevenueCatCustomer: (appUserId: string) => Promise<void>;
  clearRevenueCatEvents: (appUserId: string) => Promise<void>;
  // An already deleted user counts as done.
  deleteAuthUser: (userId: string) => Promise<void>;
  // Absent: the PostHog key isn't set.
  deleteAnalytics?: (ids: string[]) => Promise<void>;
  // Absent: the Apple secrets aren't set.
  revokeApple?: (authorizationCode: string) => Promise<void>;
  log?: (event: Record<string, unknown>) => void;
}

export const PAGE = 1000;

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}

// deno-lint-ignore no-explicit-any
export function isAppleUser(user: any): boolean {
  const providers = user?.app_metadata?.providers;
  if (Array.isArray(providers) && providers.includes("apple")) return true;
  const identities = user?.identities;
  return Array.isArray(identities) &&
    // deno-lint-ignore no-explicit-any
    identities.some((i: any) => i?.provider === "apple");
}

// Every file path under [prefix] (a folder, no trailing slash), folders
// walked into.
export async function filesUnder(
  storage: Deps["storage"],
  bucket: string,
  prefix: string,
): Promise<string[]> {
  const files: string[] = [];
  const folders = [prefix];
  while (folders.length > 0) {
    const folder = folders.pop()!;
    for (let offset = 0;; offset += PAGE) {
      const page = await storage.list(bucket, folder, offset);
      for (const entry of page) {
        const path = `${folder}/${entry.name}`;
        if (entry.id === null) folders.push(path);
        else files.push(path);
      }
      if (page.length < PAGE) break;
    }
  }
  return files;
}

class StepError extends Error {
  constructor(readonly step: string, cause: unknown) {
    super(cause instanceof Error ? cause.message : String(cause));
  }
}

async function step<T>(name: string, run: () => Promise<T>): Promise<T> {
  try {
    return await run();
  } catch (e) {
    throw new StepError(name, e);
  }
}

export async function handleRequest(
  req: Request,
  deps: Deps,
): Promise<Response> {
  if (req.method !== "POST") {
    return json({ error: "method not allowed" }, 405);
  }
  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return json({ error: "missing authorization" }, 401);

  const { data: userData, error: userError } = await deps.authClient(authHeader)
    .auth.getUser();
  if (userError || !userData?.user) {
    return json({ error: "invalid session" }, 401);
  }
  const user = userData.user;
  const userId: string = user.id;
  const body = await req.json().catch(() => ({}));
  const appleCode = (body as Record<string, unknown>).apple_authorization_code;
  const analyticsIds = analyticsIdsFrom(
    (body as Record<string, unknown>).analytics_ids,
  );
  const log = deps.log ?? ((e) => console.log(JSON.stringify(e)));

  const apple = isAppleUser(user);
  if (apple && (typeof appleCode !== "string" || appleCode.length === 0)) {
    return json({
      error: "sign in with Apple again to delete this account",
      code: "apple_reauth_required",
    }, 400);
  }

  try {
    if (apple) {
      const revoke = deps.revokeApple;
      if (!revoke) throw new StepError("apple_revoke", "not configured");
      await step("apple_revoke", () => revoke(appleCode as string));
    }
    if (analyticsIds.length > 0) {
      const deleteAnalytics = deps.deleteAnalytics;
      if (!deleteAnalytics) throw new StepError("posthog", "not configured");
      await step("posthog", () => deleteAnalytics(analyticsIds));
    }
    for (const bucket of BUCKETS) {
      const files = await step(
        `storage_list:${bucket}`,
        () => filesUnder(deps.storage, bucket, userId),
      );
      for (let i = 0; i < files.length; i += PAGE) {
        await step(
          `storage_remove:${bucket}`,
          () => deps.storage.remove(bucket, files.slice(i, i + PAGE)),
        );
      }
    }
    await step("revenuecat", () => deps.deleteRevenueCatCustomer(userId));
    await step(
      "revenuecat_events",
      () => deps.clearRevenueCatEvents(userId),
    );
    await step("auth_user", () => deps.deleteAuthUser(userId));
  } catch (e) {
    const failed = e instanceof StepError ? e.step : "unknown";
    // No personal data in the log: the user id only.
    log({
      event: "delete_account_failed",
      user_id: userId,
      step: failed,
      error: e instanceof Error ? e.message : String(e),
    });
    return json(
      { error: "the account could not be deleted", step: failed },
      500,
    );
  }
  log({ event: "delete_account_done", user_id: userId, apple });
  return json({ deleted: true }, 200);
}
