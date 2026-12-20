// RevenueCat REST API read (#267) — the one call sync_entitlement makes to
// RevenueCat. Kept in its own module (same split as generate_wrap_up's
// anthropic.ts) so handler tests inject a fake instead of hitting the
// network.
//
// GET /v1/subscribers/{app_user_id} returns the subscriber's entitlements
// keyed by identifier, each with an ISO `expires_date` (null = lifetime) and
// an optional `grace_period_expires_date` while a billing retry is pending.

import { PRO_ENTITLEMENT_ID } from "../_shared/film_products.ts";

const SUBSCRIBERS_URL = "https://api.revenuecat.com/v1/subscribers";

/// The subscriber's pro entitlement as RevenueCat sees it. `expiresAt` is
/// the later of `expires_date` and any grace period — the moment access
/// actually ends — or null for a non-expiring grant.
export interface ProEntitlement {
  expiresAt: string | null;
}

export type FetchFn = (
  input: string,
  init?: RequestInit,
) => Promise<Response>;

/// A Film pass purchase as RevenueCat's API lists it (#600):
/// `subscriber.non_subscriptions[product_id][]`. Only purchases with a
/// `store_transaction_id` are returned: that id is the same as the
/// webhook's `transaction_id`, so the ledger credits a purchase once
/// whichever path sees it first. One without it is left to the webhook.
export interface PassPurchase {
  productId: string;
  store: string;
  transactionId: string;
}

export interface Subscriber {
  pro: ProEntitlement | null;
  purchases: PassPurchase[];
}

/// Reads the subscriber once. Throws on any non-2xx so the handler can
/// report a 502 rather than mistake an outage for "free".
export async function fetchSubscriber(
  appUserId: string,
  secretApiKey: string,
  fetchFn: FetchFn = fetch,
): Promise<Subscriber> {
  const res = await fetchFn(
    `${SUBSCRIBERS_URL}/${encodeURIComponent(appUserId)}`,
    {
      headers: {
        Authorization: `Bearer ${secretApiKey}`,
        "Content-Type": "application/json",
      },
    },
  );
  if (!res.ok) {
    throw new Error(`RevenueCat subscriber lookup failed: ${res.status}`);
  }
  const body = await res.json();
  const entitlement = body?.subscriber?.entitlements?.[PRO_ENTITLEMENT_ID];
  const purchases: PassPurchase[] = [];
  const non = body?.subscriber?.non_subscriptions;
  if (non && typeof non === "object") {
    for (const [productId, list] of Object.entries(non)) {
      if (!Array.isArray(list)) continue;
      for (const p of list) {
        const transactionId = p?.store_transaction_id;
        if (typeof transactionId !== "string" || transactionId.length === 0) {
          continue;
        }
        purchases.push({
          productId,
          store: typeof p?.store === "string" ? p.store : "",
          transactionId,
        });
      }
    }
  }
  return {
    pro: entitlement ? { expiresAt: latestExpiry(entitlement) } : null,
    purchases,
  };
}

/// `null` = RevenueCat has no pro entitlement for this user (never bought,
/// or it isn't in the payload). Throws on any non-2xx.
export async function fetchProEntitlement(
  appUserId: string,
  secretApiKey: string,
  fetchFn: FetchFn = fetch,
): Promise<ProEntitlement | null> {
  return (await fetchSubscriber(appUserId, secretApiKey, fetchFn)).pro;
}

// deno-lint-ignore no-explicit-any
function latestExpiry(entitlement: Record<string, any>): string | null {
  const expires = entitlement.expires_date;
  if (typeof expires !== "string") return null; // lifetime / promotional
  const grace = entitlement.grace_period_expires_date;
  if (typeof grace === "string" && Date.parse(grace) > Date.parse(expires)) {
    return new Date(grace).toISOString();
  }
  return new Date(expires).toISOString();
}
