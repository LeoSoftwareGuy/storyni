// Request handling for revenuecat_webhook (#138, Film passes #600),
// separated from index.ts's Deno.serve bootstrap so it can be exercised in
// tests without starting a server.
//
// Auth: RevenueCat webhooks carry no signature; RevenueCat sends a fixed
// `Authorization` header value set in its dashboard. It's compared,
// timing-safe, with REVENUECAT_WEBHOOK_AUTH_HEADER (Supabase secrets).
// Anything else gets 401 and a log line (never the header's value). The
// function is deployed with JWT verification off (supabase/config.toml),
// since that header is not a Supabase JWT.
//
// Idempotent: an event id already handled changes nothing. The writes are
// idempotent on their own too (a pass purchase is keyed by its store
// transaction, Pro events apply only when newer than the last one), so a
// delivery that fails half-way is safe to retry; the id is recorded last.
//
// Events:
// - Film pass products (consumables): NON_RENEWING_PURCHASE credits the
//   passes; CANCELLATION (RevenueCat's refund of a non-renewing purchase)
//   debits them; REFUND_REVERSED credits them back. Unlocks made with them
//   always stay.
// - Pro (entitlement `pro`): INITIAL_PURCHASE, RENEWAL, PRODUCT_CHANGE,
//   UNCANCELLATION, SUBSCRIPTION_EXTENDED, TEMPORARY_ENTITLEMENT_GRANT →
//   active until expiration; EXPIRATION → ended (unlocks stay);
//   CANCELLATION, BILLING_ISSUE, SUBSCRIPTION_PAUSED → expiry date only
//   (access runs until EXPIRATION, RevenueCat's guidance).
// - TRANSFER carries no app_user_id (only transferred_from / _to) and no
//   expiry: acknowledged and logged; sync_entitlement repairs Pro from
//   RevenueCat's API when the app next asks. Passes never move: they live
//   on our server, on the account.
// - Any event for an account that no longer exists (Apple can renew Pro
//   after Delete account, #683): acknowledged, no change, and its id is
//   recorded without the user's.
// - Anything else (TEST, experiments, aliases…): acknowledged, no change.

import { timingSafeEqual } from "https://deno.land/std@0.224.0/crypto/timing_safe_equal.ts";
import {
  isUserId,
  normalizeStore,
  passesFor,
  PRO_ENTITLEMENT_ID,
} from "../_shared/film_products.ts";

export type ProKind = "access" | "expired" | "info";

// The writes the webhook makes, implemented over Supabase in index.ts
// (the SQL functions of migration 20261220120000) and in memory in tests.
export interface WebhookStore {
  seen(eventId: string): Promise<boolean>;
  userExists(userId: string): Promise<boolean>;
  record(
    eventId: string,
    type: string,
    appUserId: string | null,
  ): Promise<void>;
  creditPasses(p: PassWrite): Promise<boolean>;
  refundPasses(p: PassWrite & { reversed: boolean }): Promise<boolean>;
  applyPro(p: {
    userId: string;
    kind: ProKind;
    expiresAt: string | null;
    eventAt: string;
  }): Promise<boolean>;
}

export interface PassWrite {
  userId: string;
  passes: number;
  productId: string;
  store: string;
  transactionId: string;
}

export type LogLike = (message: string) => void;

export interface Deps {
  store: WebhookStore;
  expectedAuthHeader: string;
  log?: LogLike;
}

const PRO_ACCESS = new Set([
  "INITIAL_PURCHASE",
  "RENEWAL",
  "PRODUCT_CHANGE",
  "UNCANCELLATION",
  "SUBSCRIPTION_EXTENDED",
  "TEMPORARY_ENTITLEMENT_GRANT",
]);
const PRO_INFO = new Set([
  "CANCELLATION",
  "BILLING_ISSUE",
  "SUBSCRIPTION_PAUSED",
]);

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}

function isAuthorized(req: Request, expected: string): boolean {
  const header = req.headers.get("Authorization");
  if (!header || !expected) return false;
  const a = new TextEncoder().encode(header);
  const b = new TextEncoder().encode(expected);
  // Unequal length is itself a safe (non-secret-dependent) rejection.
  if (a.byteLength !== b.byteLength) return false;
  return timingSafeEqual(a, b);
}

const iso = (ms: unknown): string | null =>
  typeof ms === "number" ? new Date(ms).toISOString() : null;

export async function handleRequest(
  req: Request,
  deps: Deps,
): Promise<Response> {
  const log = deps.log ?? ((m: string) => console.error(m));
  if (req.method !== "POST") {
    return json({ error: "method not allowed" }, 405);
  }

  if (!isAuthorized(req, deps.expectedAuthHeader)) {
    log(
      `[revenuecat_webhook] 401: ${
        req.headers.has("Authorization")
          ? "wrong Authorization header"
          : "no Authorization header"
      }`,
    );
    return json({ error: "unauthorized" }, 401);
  }

  const body = await req.json().catch(() => null);
  const event = body?.event;
  if (
    !event || typeof event.type !== "string" || typeof event.id !== "string"
  ) {
    return json({ error: "malformed payload" }, 400);
  }
  const type: string = event.type;
  const eventId: string = event.id;
  const appUserId: string | null = typeof event.app_user_id === "string"
    ? event.app_user_id
    : null;

  try {
    if (await deps.store.seen(eventId)) {
      return json({ ok: true, duplicate: true }, 200);
    }
    if (isUserId(appUserId) && !(await deps.store.userExists(appUserId))) {
      await deps.store.record(eventId, type, null);
      return json({ ok: true, skipped: "no such account" }, 200);
    }
    const result = await handle(event, type, appUserId, deps.store, log);
    await deps.store.record(eventId, type, appUserId);
    return json({ ok: true, ...result }, 200);
  } catch (e) {
    // 500 → RevenueCat retries; every write is idempotent.
    log(`[revenuecat_webhook] ${type} ${eventId} failed: ${String(e)}`);
    return json({ error: "failed to apply the event" }, 500);
  }
}

async function handle(
  // deno-lint-ignore no-explicit-any
  event: Record<string, any>,
  type: string,
  appUserId: string | null,
  store: WebhookStore,
  log: LogLike,
): Promise<Record<string, unknown>> {
  if (type === "TEST") return { skipped: "test event" };

  if (type === "TRANSFER") {
    log(
      `[revenuecat_webhook] TRANSFER ${event.id}: not applied; sync_entitlement repairs Pro`,
    );
    return { skipped: "transfer" };
  }

  if (!isUserId(appUserId)) {
    log(
      `[revenuecat_webhook] ${type} ${event.id}: app_user_id is not a Storyni user id`,
    );
    return { skipped: "not a Storyni user" };
  }

  // Film passes.
  const passes = passesFor(event.product_id);
  if (passes !== null) {
    const quantity = typeof event.quantity === "number" && event.quantity > 0
      ? Math.floor(event.quantity)
      : 1;
    const transactionId = event.transaction_id;
    if (typeof transactionId !== "string" || transactionId.length === 0) {
      log(
        `[revenuecat_webhook] ${type} ${event.id}: pass event without transaction_id`,
      );
      return { skipped: "no transaction id" };
    }
    const write: PassWrite = {
      userId: appUserId,
      passes: passes * quantity,
      productId: event.product_id,
      store: normalizeStore(event.store),
      transactionId,
    };
    if (type === "NON_RENEWING_PURCHASE") {
      return { passes_credited: await store.creditPasses(write) };
    }
    if (type === "CANCELLATION") {
      return {
        passes_refunded: await store.refundPasses({
          ...write,
          reversed: false,
        }),
      };
    }
    if (type === "REFUND_REVERSED") {
      return {
        passes_restored: await store.refundPasses({ ...write, reversed: true }),
      };
    }
    return { skipped: `pass event ${type}` };
  }

  // Pro.
  const entitlements: unknown = event.entitlement_ids;
  if (
    !Array.isArray(entitlements) || !entitlements.includes(PRO_ENTITLEMENT_ID)
  ) {
    return { skipped: "not a pass or the pro entitlement" };
  }
  const kind: ProKind | null = PRO_ACCESS.has(type)
    ? "access"
    : type === "EXPIRATION"
    ? "expired"
    : PRO_INFO.has(type)
    ? "info"
    : null;
  if (kind === null) return { skipped: `unhandled event type: ${type}` };

  const eventAt = iso(event.event_timestamp_ms) ?? new Date().toISOString();
  const applied = await store.applyPro({
    userId: appUserId,
    kind,
    expiresAt: iso(event.expiration_at_ms),
    eventAt,
  });
  return { pro_applied: applied };
}
