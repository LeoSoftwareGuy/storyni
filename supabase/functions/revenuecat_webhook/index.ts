// Entry point deployed by Supabase (`supabase functions deploy
// revenuecat_webhook`, JWT verification off: supabase/config.toml). Wires
// real dependencies and starts the server; kept separate from handler.ts
// so tests exercise the request logic without this Deno.serve running.

import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { handleRequest, type WebhookStore } from "./handler.ts";

// deno-lint-ignore no-explicit-any
function supabaseStore(client: any): WebhookStore {
  const rpc = async (fn: string, args: Record<string, unknown>) => {
    const { data, error } = await client.rpc(fn, args);
    if (error) throw new Error(`${fn}: ${error.message}`);
    return data;
  };
  return {
    async seen(eventId) {
      const { data, error } = await client.from("revenuecat_events")
        .select("id").eq("id", eventId).maybeSingle();
      if (error) throw new Error(`revenuecat_events: ${error.message}`);
      return data !== null;
    },
    async userExists(userId) {
      const { error } = await client.auth.admin.getUserById(userId);
      // Any other error is thrown, so RevenueCat retries: a purchase is
      // never dropped because Auth was down.
      if (error && error.status !== 404) {
        throw new Error(`auth user: ${error.message}`);
      }
      return !error;
    },
    async record(eventId, type, appUserId) {
      const { error } = await client.from("revenuecat_events")
        .upsert({ id: eventId, type, app_user_id: appUserId }, {
          onConflict: "id",
          ignoreDuplicates: true,
        });
      if (error) throw new Error(`revenuecat_events: ${error.message}`);
    },
    async creditPasses(p) {
      return await rpc("credit_film_passes", {
        p_user_id: p.userId,
        p_passes: p.passes,
        p_product_id: p.productId,
        p_store: p.store,
        p_transaction_id: p.transactionId,
      }) === true;
    },
    async refundPasses(p) {
      return await rpc("refund_film_passes", {
        p_user_id: p.userId,
        p_passes: p.passes,
        p_product_id: p.productId,
        p_store: p.store,
        p_transaction_id: p.transactionId,
        p_reversed: p.reversed,
      }) === true;
    },
    async applyPro(p) {
      return await rpc("apply_pro_event", {
        p_user_id: p.userId,
        p_kind: p.kind,
        p_expires_at: p.expiresAt,
        p_event_at: p.eventAt,
      }) === true;
    },
  };
}

Deno.serve((req) => {
  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const expectedAuthHeader = Deno.env.get("REVENUECAT_WEBHOOK_AUTH_HEADER") ??
    "";

  const store = supabaseStore(createClient(supabaseUrl, serviceRoleKey));
  return handleRequest(req, { store, expectedAuthHeader });
});
