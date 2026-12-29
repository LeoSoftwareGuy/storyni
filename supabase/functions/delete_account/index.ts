// Entry point deployed by Supabase (`supabase functions deploy
// delete_account`, #656). Wires the real dependencies; the request logic is
// in handler.ts so tests never start this server.

import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { handleRequest } from "./handler.ts";
import { deletePostHogPersons } from "./posthog.ts";
import { appleConfigFrom, revokeAppleAuthorizationCode } from "./apple.ts";

const REVENUECAT_SUBSCRIBERS = "https://api.revenuecat.com/v1/subscribers";

Deno.serve((req) => {
  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const revenueCatSecretKey = Deno.env.get("REVENUECAT_SECRET_API_KEY")!;
  const postHogKey = Deno.env.get("POSTHOG_PERSONAL_API_KEY");
  const apple = appleConfigFrom((name) => Deno.env.get(name));

  const service = createClient(supabaseUrl, serviceRoleKey);
  const authClient = (authHeader: string) =>
    createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });

  return handleRequest(req, {
    authClient,
    storage: {
      list: async (bucket, prefix, offset) => {
        const { data, error } = await service.storage.from(bucket).list(
          prefix,
          { limit: 1000, offset },
        );
        if (error) throw new Error(error.message);
        return (data ?? []).map((e: { name: string; id: string | null }) => ({
          name: e.name,
          id: e.id ?? null,
        }));
      },
      remove: async (bucket, paths) => {
        const { error } = await service.storage.from(bucket).remove(paths);
        if (error) throw new Error(error.message);
      },
    },
    deleteRevenueCatCustomer: async (appUserId) => {
      const res = await fetch(
        `${REVENUECAT_SUBSCRIBERS}/${encodeURIComponent(appUserId)}`,
        {
          method: "DELETE",
          headers: { Authorization: `Bearer ${revenueCatSecretKey}` },
        },
      );
      // An unknown customer (never bought, or already deleted) is done.
      if (!res.ok && res.status !== 404) {
        throw new Error(`revenuecat delete: ${res.status}`);
      }
    },
    clearRevenueCatEvents: async (appUserId) => {
      const { error } = await service.from("revenuecat_events")
        .update({ app_user_id: null })
        .eq("app_user_id", appUserId);
      if (error) throw new Error(error.message);
    },
    deleteAuthUser: async (userId) => {
      const { error } = await service.auth.admin.deleteUser(userId);
      if (error && error.status !== 404) throw new Error(error.message);
    },
    deleteAnalytics: postHogKey
      ? (ids) => deletePostHogPersons(ids, postHogKey)
      : undefined,
    revokeApple: apple
      ? (code) => revokeAppleAuthorizationCode(code, apple)
      : undefined,
  });
});
