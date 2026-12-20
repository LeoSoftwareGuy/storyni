// Film passes (#600): the store products and what they grant. Shared by
// revenuecat_webhook and sync_entitlement. The ids are the ones in
// docs/film-passes-setup.md, the same on every store (iOS now; Play later
// through RevenueCat), so nothing here depends on the store.

// The RevenueCat entitlement Pro unlocks (#137, kept).
export const PRO_ENTITLEMENT_ID = "pro";

// Consumables: product id → passes granted.
export const PASS_PRODUCTS: Readonly<Record<string, number>> = {
  storyni_film_pass_1: 1,
  storyni_film_pass_3: 3,
};

// Passes one purchase of [productId] grants, or null when it isn't a pass.
export function passesFor(productId: unknown): number | null {
  if (typeof productId !== "string") return null;
  return PASS_PRODUCTS[productId] ?? null;
}

// The store name as the webhook spells it ("APP_STORE"); the REST API says
// "app_store". One spelling keeps a purchase's ledger key the same from
// both, so it's credited once.
export function normalizeStore(store: unknown): string {
  return typeof store === "string" && store.length > 0
    ? store.toUpperCase()
    : "UNKNOWN";
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

// Our app user ids are Supabase user ids (`Purchases.logIn`); RevenueCat's
// anonymous ids ($RCAnonymousID:…) are not.
export function isUserId(id: unknown): id is string {
  return typeof id === "string" && UUID.test(id);
}
