import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  type Deps,
  filesUnder,
  handleRequest,
  isAppleUser,
  PAGE,
  type StorageEntry,
} from "./handler.ts";

const USER = "user-1";

function request(body: unknown = {}, auth: string | null = "Bearer t") {
  return new Request("http://localhost/delete_account", {
    method: "POST",
    headers: auth ? { Authorization: auth } : {},
    body: JSON.stringify(body),
  });
}

// A Storage of paths per bucket; folders are implied by the paths.
function fakeStorage(buckets: Record<string, string[]>) {
  const files = new Map(
    Object.entries(buckets).map(([b, paths]) => [b, new Set(paths)]),
  );
  const storage: Deps["storage"] = {
    list: (bucket, prefix, offset) => {
      const names = new Map<string, StorageEntry>();
      for (const path of files.get(bucket) ?? []) {
        if (!path.startsWith(`${prefix}/`)) continue;
        const rest = path.slice(prefix.length + 1);
        const [head, ...tail] = rest.split("/");
        names.set(head, { name: head, id: tail.length ? null : `id-${path}` });
      }
      const sorted = [...names.values()].sort((a, b) =>
        a.name.localeCompare(b.name)
      );
      return Promise.resolve(sorted.slice(offset, offset + PAGE));
    },
    remove: (bucket, paths) => {
      for (const p of paths) files.get(bucket)?.delete(p);
      return Promise.resolve();
    },
  };
  return { files, storage };
}

// deno-lint-ignore no-explicit-any
function deps(overrides: Partial<Deps> = {}, user: any = { id: USER }) {
  const calls: string[] = [];
  const { files, storage } = fakeStorage({
    "trip-photos": [
      `${USER}/trip-a/p1.jpg`,
      `${USER}/trip-a/thumbs/p1.jpg`,
      `${USER}/trip-b/cover.jpg`,
      `someone-else/trip-c/p9.jpg`,
    ],
    avatars: [`${USER}/avatar.jpg`, `someone-else/avatar.jpg`],
  });
  const logs: Record<string, unknown>[] = [];
  const d: Deps = {
    authClient: () => ({
      auth: {
        getUser: () =>
          Promise.resolve(
            user
              ? { data: { user }, error: null }
              : { data: { user: null }, error: { message: "bad jwt" } },
          ),
      },
    }),
    storage: {
      list: storage.list,
      remove: (b, p) => {
        calls.push(`remove:${b}`);
        return storage.remove(b, p);
      },
    },
    deleteRevenueCatCustomer: (id) => {
      calls.push(`revenuecat:${id}`);
      return Promise.resolve();
    },
    clearRevenueCatEvents: (id) => {
      calls.push(`events:${id}`);
      return Promise.resolve();
    },
    deleteAuthUser: (id) => {
      calls.push(`auth:${id}`);
      return Promise.resolve();
    },
    revokeApple: (code) => {
      calls.push(`apple:${code}`);
      return Promise.resolve();
    },
    log: (e) => logs.push(e),
    ...overrides,
  };
  return { d, calls, files, logs };
}

Deno.test("deletes the caller's files, RevenueCat customer, then the auth user last", async () => {
  const { d, calls, files } = deps();
  const res = await handleRequest(request(), d);
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { deleted: true });
  assertEquals([...files.get("trip-photos")!], ["someone-else/trip-c/p9.jpg"]);
  assertEquals([...files.get("avatars")!], ["someone-else/avatar.jpg"]);
  assertEquals(calls, [
    "remove:trip-photos",
    "remove:avatars",
    `revenuecat:${USER}`,
    `events:${USER}`,
    `auth:${USER}`,
  ]);
});

Deno.test("an email user never touches Apple", async () => {
  const { d, calls } = deps();
  await handleRequest(request({ apple_authorization_code: "x" }), d);
  assert(!calls.some((c) => c.startsWith("apple")));
});

Deno.test("an Apple user's token is revoked first, from the app's fresh code", async () => {
  const { d, calls } = deps({}, {
    id: USER,
    app_metadata: { providers: ["apple"] },
  });
  const res = await handleRequest(
    request({ apple_authorization_code: "code-1" }),
    d,
  );
  assertEquals(res.status, 200);
  assertEquals(calls[0], "apple:code-1");
  assertEquals(calls.at(-1), `auth:${USER}`);
});

Deno.test("an Apple user without a code: 400, nothing deleted", async () => {
  const { d, calls, files } = deps({}, {
    id: USER,
    identities: [{ provider: "email" }, { provider: "apple" }],
  });
  const res = await handleRequest(request(), d);
  assertEquals(res.status, 400);
  assertEquals((await res.json()).code, "apple_reauth_required");
  assertEquals(calls, []);
  assertEquals(files.get("avatars")!.size, 2);
});

Deno.test("a failed Apple revoke deletes nothing; neither do missing Apple secrets", async () => {
  const apple = { id: USER, app_metadata: { providers: ["apple"] } };
  for (
    const revokeApple of [
      () => Promise.reject(new Error("apple revoke: 400 invalid_grant")),
      undefined,
    ]
  ) {
    const { d, calls, files, logs } = deps({ revokeApple }, apple);
    const res = await handleRequest(
      request({ apple_authorization_code: "c" }),
      d,
    );
    assertEquals(res.status, 500);
    assertEquals((await res.json()).step, "apple_revoke");
    assertEquals(calls.filter((c) => !c.startsWith("apple")), []);
    assertEquals(files.get("avatars")!.size, 2);
    assertEquals(logs[0].event, "delete_account_failed");
  }
});

Deno.test("a failed step keeps the auth user, and a retry finishes", async () => {
  let fail = true;
  const { d, calls, files } = deps({
    deleteRevenueCatCustomer: () =>
      fail ? Promise.reject(new Error("503")) : Promise.resolve(),
  });
  const first = await handleRequest(request(), d);
  assertEquals(first.status, 500);
  assertEquals((await first.json()).step, "revenuecat");
  assert(!calls.some((c) => c.startsWith("auth:")));

  fail = false;
  const second = await handleRequest(request(), d);
  assertEquals(second.status, 200);
  assertEquals(calls.at(-1), `auth:${USER}`);
  assertEquals(files.get("trip-photos")!.size, 1);
});

Deno.test("no JWT or a bad one: 401, nothing deleted", async () => {
  const { d, calls } = deps();
  assertEquals((await handleRequest(request({}, null), d)).status, 401);
  const bad = deps({}, null);
  assertEquals((await handleRequest(request(), bad.d)).status, 401);
  assertEquals([...calls, ...bad.calls], []);
});

Deno.test("filesUnder walks folders and pages", async () => {
  const many = Array.from(
    { length: PAGE + 5 },
    (_, i) => `${USER}/t/p${i}.jpg`,
  );
  const { storage } = fakeStorage({ b: [...many, `${USER}/a.jpg`, "x/y.jpg"] });
  const files = await filesUnder(storage, "b", USER);
  assertEquals(files.length, PAGE + 6);
  assert(!files.includes("x/y.jpg"));
});

Deno.test("isAppleUser reads providers or identities", () => {
  assert(isAppleUser({ app_metadata: { providers: ["apple"] } }));
  assert(isAppleUser({ identities: [{ provider: "apple" }] }));
  assert(!isAppleUser({ app_metadata: { providers: ["email"] } }));
  assert(!isAppleUser({}));
});

const ANALYTICS_ID = "0190a5b2-7c1e-7d3f-8a4b-1c2d3e4f5a6b";

Deno.test("the app's analytics ids are deleted before the auth user (#670)", async () => {
  const deleted: string[][] = [];
  const { d, calls } = deps({
    deleteAnalytics: (ids) => {
      deleted.push(ids);
      return Promise.resolve();
    },
  });
  const res = await handleRequest(
    request({ analytics_ids: [ANALYTICS_ID, "someone@example.com"] }),
    d,
  );
  assertEquals(res.status, 200);
  assertEquals(deleted, [[ANALYTICS_ID]]);
  assertEquals(calls.at(-1), `auth:${USER}`);
});

Deno.test("analytics that can't be deleted keep the account, to try again (#670)", async () => {
  for (
    const deleteAnalytics of [
      undefined,
      () => Promise.reject(new Error("posthog delete: 500")),
    ]
  ) {
    const { d, calls, files, logs } = deps({ deleteAnalytics });
    const res = await handleRequest(
      request({ analytics_ids: [ANALYTICS_ID] }),
      d,
    );
    assertEquals(res.status, 500);
    assertEquals((await res.json()).step, "posthog");
    assertEquals(calls, []);
    assertEquals(files.get("trip-photos")!.size, 4);
    assertEquals(logs[0].step, "posthog");
  }
});
