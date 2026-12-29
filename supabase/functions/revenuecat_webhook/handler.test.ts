import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { type Deps, handleRequest } from "./handler.ts";
import { type FakeStore, fakeStore } from "./test_fakes.ts";
import { APP_USER_ID, buildEvent, buildPassEvent } from "./test_fixtures.ts";

const AUTH_HEADER = "Bearer shared-secret-configured-in-revenuecat";

function request(
  body: unknown,
  authHeader: string | null = AUTH_HEADER,
): Request {
  const headers = new Headers();
  if (authHeader) headers.set("Authorization", authHeader);
  return new Request("https://example.com/revenuecat_webhook", {
    method: "POST",
    headers,
    body: JSON.stringify(body),
  });
}

function setup(): { store: FakeStore; logs: string[]; deps: Deps } {
  const store = fakeStore();
  const logs: string[] = [];
  return {
    store,
    logs,
    deps: { store, expectedAuthHeader: AUTH_HEADER, log: (m) => logs.push(m) },
  };
}

async function send(deps: Deps, body: unknown) {
  const res = await handleRequest(request(body), deps);
  return { status: res.status, body: await res.json() };
}

// --- Auth and shape ----------------------------------------------------

Deno.test("a non-POST method is refused", async () => {
  const { deps } = setup();
  const res = await handleRequest(
    new Request("https://example.com/x", { method: "GET" }),
    deps,
  );
  assertEquals(res.status, 405);
});

Deno.test("no Authorization header: 401, logged, nothing written", async () => {
  const { deps, store, logs } = setup();
  const res = await handleRequest(request(buildPassEvent(), null), deps);
  assertEquals(res.status, 401);
  assertEquals(store.ledger.length, 0);
  assertEquals(logs.length, 1);
});

Deno.test("a wrong Authorization header: 401, logged without its value", async () => {
  const { deps, store, logs } = setup();
  const res = await handleRequest(
    request(buildPassEvent(), "Bearer guess"),
    deps,
  );
  assertEquals(res.status, 401);
  assertEquals(store.ledger.length, 0);
  assertEquals(logs.some((l) => l.includes("guess")), false);
});

Deno.test("an unset secret refuses everything", async () => {
  const { deps } = setup();
  const res = await handleRequest(
    request(buildPassEvent(), ""),
    { ...deps, expectedAuthHeader: "" },
  );
  assertEquals(res.status, 401);
});

Deno.test("a malformed payload: 400", async () => {
  const { deps } = setup();
  assertEquals((await send(deps, { not: "an event" })).status, 400);
});

Deno.test("TEST is acknowledged and changes nothing", async () => {
  const { deps, store } = setup();
  const r = await send(deps, buildEvent({ type: "TEST" }));
  assertEquals(r.status, 200);
  assertEquals(store.pro.size, 0);
});

Deno.test("an event for a deleted account changes nothing and stores no user id (#683)", async () => {
  for (const event of [buildEvent({ type: "RENEWAL" }), buildPassEvent()]) {
    const { deps, store, logs } = setup();
    store.deletedUsers.add(APP_USER_ID);
    const r = await send(deps, event);
    assertEquals(r.status, 200);
    assertEquals(store.pro.size, 0);
    assertEquals(store.ledger.length, 0);
    assertEquals(store.recordedUsers, [null]);
    assertEquals(logs.some((l) => l.includes(APP_USER_ID)), false);
    assertEquals((await send(deps, event)).body.duplicate, true);
  }
});

Deno.test("when the account can't be checked: 500, and the retry applies (#683)", async () => {
  const { deps, store } = setup();
  store.authDown = true;
  assertEquals((await send(deps, buildPassEvent())).status, 500);
  assertEquals(store.events.size, 0);
  store.authDown = false;
  assertEquals((await send(deps, buildPassEvent())).status, 200);
  assertEquals(store.ledger.length, 1);
  assertEquals(store.recordedUsers, [APP_USER_ID]);
});

Deno.test("an anonymous RevenueCat id is acknowledged, not applied", async () => {
  const { deps, store, logs } = setup();
  const r = await send(
    deps,
    buildPassEvent({ app_user_id: "$RCAnonymousID:abc" }),
  );
  assertEquals(r.status, 200);
  assertEquals(store.ledger.length, 0);
  assertEquals(logs.length, 1);
});

// --- Film passes ---------------------------------------------------------

Deno.test("NON_RENEWING_PURCHASE of a 3-pack credits 3 passes", async () => {
  const { deps, store } = setup();
  const r = await send(deps, buildPassEvent());
  assertEquals(r.body.passes_credited, true);
  assertEquals(store.balance(APP_USER_ID), 3);
});

Deno.test("a 1-pass purchase credits 1; a quantity multiplies", async () => {
  const { deps, store } = setup();
  await send(deps, buildPassEvent({ product_id: "storyni_film_pass_1" }));
  await send(
    deps,
    buildPassEvent({ product_id: "storyni_film_pass_1", quantity: 2 }),
  );
  assertEquals(store.balance(APP_USER_ID), 3);
});

Deno.test("the same event delivered twice changes nothing", async () => {
  const { deps, store } = setup();
  const event = buildPassEvent();
  await send(deps, event);
  const again = await send(deps, event);
  assertEquals(again.body.duplicate, true);
  assertEquals(store.balance(APP_USER_ID), 3);
});

Deno.test("the same transaction under a new event id credits once", async () => {
  const { deps, store } = setup();
  await send(deps, buildPassEvent({ transaction_id: "t-1" }));
  const r = await send(deps, buildPassEvent({ transaction_id: "t-1" }));
  assertEquals(r.body.passes_credited, false);
  assertEquals(store.balance(APP_USER_ID), 3);
});

Deno.test("a failed write returns 500 and the retry applies once", async () => {
  const { deps, store } = setup();
  const event = buildPassEvent();
  store.failNextWrite = true;
  assertEquals((await send(deps, event)).status, 500);
  assertEquals(store.events.size, 0);
  assertEquals((await send(deps, event)).status, 200);
  assertEquals(store.balance(APP_USER_ID), 3);
});

Deno.test("CANCELLATION of a pass purchase refunds it, once", async () => {
  const { deps, store } = setup();
  await send(deps, buildPassEvent({ transaction_id: "t-2" }));
  const refund = {
    type: "CANCELLATION",
    cancel_reason: "CUSTOMER_SUPPORT",
    transaction_id: "t-2",
  };
  assertEquals(
    (await send(deps, buildPassEvent(refund))).body.passes_refunded,
    true,
  );
  assertEquals(
    (await send(deps, buildPassEvent(refund))).body.passes_refunded,
    false,
  );
  assertEquals(store.balance(APP_USER_ID), 0);
});

Deno.test("a refund of an unknown purchase does nothing", async () => {
  const { deps, store } = setup();
  await send(
    deps,
    buildPassEvent({ type: "CANCELLATION", transaction_id: "nope" }),
  );
  assertEquals(store.balance(APP_USER_ID), 0);
});

Deno.test("REFUND_REVERSED credits the refunded passes back", async () => {
  const { deps, store } = setup();
  await send(deps, buildPassEvent({ transaction_id: "t-3" }));
  await send(
    deps,
    buildPassEvent({ type: "CANCELLATION", transaction_id: "t-3" }),
  );
  const r = await send(
    deps,
    buildPassEvent({ type: "REFUND_REVERSED", transaction_id: "t-3" }),
  );
  assertEquals(r.body.passes_restored, true);
  assertEquals(store.balance(APP_USER_ID), 3);
});

Deno.test("a pass event without a transaction id is skipped and logged", async () => {
  const { deps, store, logs } = setup();
  await send(deps, buildPassEvent({ transaction_id: undefined }));
  assertEquals(store.ledger.length, 0);
  assertEquals(logs.length, 1);
});

Deno.test("the store spelling is normalised into the ledger key", async () => {
  const { deps, store } = setup();
  await send(
    deps,
    buildPassEvent({ transaction_id: "t-4", store: "app_store" }),
  );
  assertEquals(store.ledger[0].key, "purchase:APP_STORE:t-4");
});

// --- Pro -----------------------------------------------------------------

for (
  const type of [
    "INITIAL_PURCHASE",
    "RENEWAL",
    "PRODUCT_CHANGE",
    "UNCANCELLATION",
    "SUBSCRIPTION_EXTENDED",
    "TEMPORARY_ENTITLEMENT_GRANT",
  ]
) {
  Deno.test(`${type} makes the user Pro until expiration`, async () => {
    const { deps, store } = setup();
    const r = await send(deps, buildEvent({ type }));
    assertEquals(r.body.pro_applied, true);
    assertEquals(store.pro.get(APP_USER_ID)?.tier, "pro");
    assertEquals(
      store.pro.get(APP_USER_ID)?.expiresAt,
      new Date(1_731_536_000_000).toISOString(),
    );
  });
}

for (const type of ["CANCELLATION", "BILLING_ISSUE", "SUBSCRIPTION_PAUSED"]) {
  Deno.test(`${type} keeps Pro until EXPIRATION`, async () => {
    const { deps, store } = setup();
    await send(deps, buildEvent());
    await send(deps, buildEvent({ type, expiration_at_ms: 1_731_000_000_000 }));
    assertEquals(store.pro.get(APP_USER_ID)?.tier, "pro");
  });
}

Deno.test("EXPIRATION ends Pro and records when", async () => {
  const { deps, store } = setup();
  await send(deps, buildEvent());
  await send(deps, buildEvent({ type: "EXPIRATION" }));
  const row = store.pro.get(APP_USER_ID)!;
  assertEquals(row.tier, "free");
  assertEquals(row.endedAt, new Date(1_731_536_000_000).toISOString());
});

Deno.test("an older Pro event arriving late never overwrites a newer one", async () => {
  const { deps, store } = setup();
  await send(
    deps,
    buildEvent({ type: "EXPIRATION", event_timestamp_ms: 2_000 }),
  );
  const late = await send(
    deps,
    buildEvent({ type: "RENEWAL", event_timestamp_ms: 1_000 }),
  );
  assertEquals(late.body.pro_applied, false);
  assertEquals(store.pro.get(APP_USER_ID)?.tier, "free");
});

Deno.test("TRANSFER is acknowledged and logged, nothing applied", async () => {
  const { deps, store, logs } = setup();
  const r = await send(
    deps,
    buildEvent({
      type: "TRANSFER",
      app_user_id: undefined,
      transferred_from: ["a"],
      transferred_to: [APP_USER_ID],
    }),
  );
  assertEquals(r.status, 200);
  assertEquals(store.pro.size, 0);
  assertEquals(logs.length, 1);
});

Deno.test("an event for another entitlement is skipped", async () => {
  const { deps, store } = setup();
  await send(deps, buildEvent({ entitlement_ids: ["other"], product_id: "x" }));
  assertEquals(store.pro.size, 0);
});

Deno.test("an unhandled Pro event type is skipped", async () => {
  const { deps, store } = setup();
  const r = await send(
    deps,
    buildEvent({ type: "PRICE_INCREASE_CONSENT_REQUIRED" }),
  );
  assertEquals(r.status, 200);
  assertEquals(store.pro.size, 0);
});
