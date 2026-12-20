import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { type Deps, handleRequest } from "./handler.ts";
import { fakeAuthClient, fakeServiceClient } from "./test_fakes.ts";

const USER_ID = "u1";
const NOW = new Date("2026-10-21T12:00:00Z");
const FUTURE = "2026-10-21T12:05:00.000Z"; // sandbox-short, still active
const PAST = "2026-10-21T11:55:00.000Z";

function request(authHeader: string | null = "Bearer jwt"): Request {
  const headers = new Headers();
  if (authHeader) headers.set("Authorization", authHeader);
  return new Request("https://example.com/sync_entitlement", {
    method: "POST",
    headers,
  });
}

function baseDeps(overrides: Partial<Deps> = {}): Deps {
  return {
    serviceClient: fakeServiceClient({
      rows: [{ user_id: USER_ID, tier: "free", expires_at: null }],
    }),
    authClient: fakeAuthClient(USER_ID),
    getProEntitlement: () => Promise.resolve(null),
    now: () => NOW,
    ...overrides,
  };
}

Deno.test("handleRequest rejects a non-POST method", async () => {
  const req = new Request("https://example.com/sync_entitlement", {
    method: "GET",
  });
  const res = await handleRequest(req, baseDeps());
  assertEquals(res.status, 405);
});

Deno.test("handleRequest rejects a missing Authorization header", async () => {
  const res = await handleRequest(request(null), baseDeps());
  assertEquals(res.status, 401);
});

Deno.test("handleRequest rejects an invalid session", async () => {
  const res = await handleRequest(
    request(),
    baseDeps({ authClient: fakeAuthClient(null) }),
  );
  assertEquals(res.status, 401);
});

Deno.test(
  "an active RevenueCat pro entitlement repairs a stale free row",
  async () => {
    const serviceClient = fakeServiceClient({
      rows: [{ user_id: USER_ID, tier: "free", expires_at: null }],
    });
    const lookedUp: string[] = [];
    const res = await handleRequest(
      request(),
      baseDeps({
        serviceClient,
        getProEntitlement: (id) => {
          lookedUp.push(id);
          return Promise.resolve({ expiresAt: FUTURE });
        },
      }),
    );

    assertEquals(res.status, 200);
    assertEquals(lookedUp, [USER_ID]); // keyed off the JWT, nothing else
    assertEquals(serviceClient.upserts, [{
      table: "entitlements",
      row: {
        user_id: USER_ID,
        tier: "pro",
        expires_at: FUTURE,
        revenuecat_customer_id: USER_ID,
      },
      onConflict: "user_id",
    }]);
    assertEquals(await res.json(), {
      tier: "pro",
      revenuecat_customer_id: USER_ID,
      expires_at: FUTURE,
    });
  },
);

Deno.test("a non-expiring pro grant is written with a null expiry", async () => {
  const serviceClient = fakeServiceClient();
  const res = await handleRequest(
    request(),
    baseDeps({
      serviceClient,
      getProEntitlement: () => Promise.resolve({ expiresAt: null }),
    }),
  );
  assertEquals(res.status, 200);
  assertEquals(serviceClient.upserts[0].row.expires_at, null);
  assertEquals((await res.json()).tier, "pro");
});

Deno.test("no pro entitlement in RevenueCat never writes", async () => {
  const serviceClient = fakeServiceClient({
    rows: [{ user_id: USER_ID, tier: "free", expires_at: null }],
  });
  const res = await handleRequest(request(), baseDeps({ serviceClient }));

  assertEquals(res.status, 200);
  assertEquals(serviceClient.upserts, []);
  assertEquals((await res.json()).tier, "free");
});

Deno.test(
  "an expired RevenueCat entitlement never writes (no downgrade either)",
  async () => {
    const serviceClient = fakeServiceClient({
      rows: [{ user_id: USER_ID, tier: "pro", expires_at: FUTURE }],
    });
    const res = await handleRequest(
      request(),
      baseDeps({
        serviceClient,
        getProEntitlement: () => Promise.resolve({ expiresAt: PAST }),
      }),
    );

    assertEquals(res.status, 200);
    assertEquals(serviceClient.upserts, []);
    assertEquals((await res.json()).tier, "pro"); // left to the webhook
  },
);

Deno.test("a missing row reads back as free", async () => {
  const res = await handleRequest(
    request(),
    baseDeps({ serviceClient: fakeServiceClient() }),
  );
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { tier: "free" });
});

Deno.test("a RevenueCat outage is a 502, not a silent free", async () => {
  const serviceClient = fakeServiceClient();
  const res = await handleRequest(
    request(),
    baseDeps({
      serviceClient,
      getProEntitlement: () => Promise.reject(new Error("503")),
    }),
  );
  assertEquals(res.status, 502);
  assertEquals(serviceClient.upserts, []);
});

Deno.test("an upsert failure is a 500", async () => {
  const res = await handleRequest(
    request(),
    baseDeps({
      serviceClient: fakeServiceClient({ upsertError: { message: "boom" } }),
      getProEntitlement: () => Promise.resolve({ expiresAt: FUTURE }),
    }),
  );
  assertEquals(res.status, 500);
});

Deno.test("a read-back failure is a 500", async () => {
  const res = await handleRequest(
    request(),
    baseDeps({
      serviceClient: fakeServiceClient({ readError: { message: "boom" } }),
    }),
  );
  assertEquals(res.status, 500);
});

// --- Film passes (#600) -------------------------------------------------

const PASS_PURCHASES = [
  { productId: "storyni_film_pass_3", store: "app_store", transactionId: "t1" },
  { productId: "storyni_film_pass_1", store: "app_store", transactionId: "t2" },
  { productId: "something_else", store: "app_store", transactionId: "t3" },
];

Deno.test("pass purchases are credited and the balance returned", async () => {
  const serviceClient = fakeServiceClient();
  const res = await handleRequest(
    request(),
    baseDeps({
      serviceClient,
      getPassPurchases: () => Promise.resolve(PASS_PURCHASES),
    }),
  );
  assertEquals(res.status, 200);
  assertEquals((await res.json()).passes, 4);
  assertEquals([...serviceClient.ledger.keys()], [
    "APP_STORE:t1",
    "APP_STORE:t2",
  ]);
});

Deno.test("a second sync (or after the webhook) credits nothing more", async () => {
  const serviceClient = fakeServiceClient();
  const deps = baseDeps({
    serviceClient,
    getPassPurchases: () => Promise.resolve(PASS_PURCHASES),
  });
  await handleRequest(request(), deps);
  const res = await handleRequest(request(), deps);
  assertEquals((await res.json()).passes, 4);
});

Deno.test("a pass lookup failure is a 502", async () => {
  const res = await handleRequest(
    request(),
    baseDeps({ getPassPurchases: () => Promise.reject(new Error("503")) }),
  );
  assertEquals(res.status, 502);
});

Deno.test("a credit failure is a 500", async () => {
  const res = await handleRequest(
    request(),
    baseDeps({
      serviceClient: fakeServiceClient({ rpcError: { message: "down" } }),
      getPassPurchases: () => Promise.resolve(PASS_PURCHASES),
    }),
  );
  assertEquals(res.status, 500);
});
