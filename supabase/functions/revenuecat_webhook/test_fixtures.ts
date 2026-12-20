// Sample RevenueCat webhook payloads
// (https://www.revenuecat.com/docs/integrations/webhooks/event-types-and-fields),
// trimmed to the fields handler.ts reads. `app_user_id` is our Supabase
// user id since the client identifies with `Purchases.logIn`.

const APP_USER_ID = "8d6f1c2e-0b7a-4c39-9a51-2f4e6d1b3c70";

let counter = 0;

// A Pro event (entitlement `pro`), a fresh event id each call.
// deno-lint-ignore no-explicit-any
export function buildEvent(overrides: Record<string, any> = {}) {
  counter++;
  return {
    api_version: "1.0",
    event: {
      id: `evt_${counter}`,
      type: "INITIAL_PURCHASE",
      app_user_id: APP_USER_ID,
      original_app_user_id: APP_USER_ID,
      product_id: "storyni_pro_yearly",
      entitlement_ids: ["pro"],
      period_type: "NORMAL",
      purchased_at_ms: 1_700_000_000_000,
      expiration_at_ms: 1_731_536_000_000,
      event_timestamp_ms: 1_700_000_000_000 + counter,
      environment: "SANDBOX",
      store: "APP_STORE",
      transaction_id: `2000000${counter}`,
      ...overrides,
    },
  };
}

// A Film pass purchase (consumable: no entitlement).
// deno-lint-ignore no-explicit-any
export function buildPassEvent(overrides: Record<string, any> = {}) {
  return buildEvent({
    type: "NON_RENEWING_PURCHASE",
    product_id: "storyni_film_pass_3",
    entitlement_ids: null,
    expiration_at_ms: null,
    ...overrides,
  });
}

export { APP_USER_ID };
