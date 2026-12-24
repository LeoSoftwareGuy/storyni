import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  FILM_REFRESH_LIMITS,
  localDay,
  rpcRefreshBudget,
} from "./refresh_budget.ts";

// docs/film-refresh-rules.md (#596): the same for everyone.
Deno.test("the limits are 3 a memory and 12 a user a day", () => {
  assertEquals(FILM_REFRESH_LIMITS.aiRefreshesPerMemoryPerDay, 3);
  assertEquals(FILM_REFRESH_LIMITS.aiRefreshesPerUserPerDay, 12);
  // At most 3 failed runs a memory a day give their refresh back (#622).
  assertEquals(FILM_REFRESH_LIMITS.failedRunRefundsPerMemoryPerDay, 3);
  assert(FILM_REFRESH_LIMITS.lockSeconds > 0);
});

Deno.test("localDay is the user's own day", () => {
  const now = new Date("2026-12-19T23:30:00Z");
  assertEquals(localDay(now), "2026-12-19");
  assertEquals(localDay(now, 120), "2026-12-20");
  assertEquals(localDay(new Date("2026-12-20T01:00:00Z"), -180), "2026-12-19");
});

function fakeRpc(answer: { data: unknown; error: { message: string } | null }) {
  const calls: { fn: string; args: Record<string, unknown> }[] = [];
  return {
    calls,
    client: {
      rpc(fn: string, args: Record<string, unknown>) {
        calls.push({ fn, args });
        return Promise.resolve(answer);
      },
    },
  };
}

const CLAIM = {
  tripId: "trip-1",
  userId: "user-1",
  day: "2026-12-19",
  counted: true,
};

Deno.test("claim passes the shared caps and returns the database's answer", async () => {
  for (const answer of ["ok", "locked", "memory_cap", "user_cap"]) {
    const rpc = fakeRpc({ data: answer, error: null });
    assertEquals(await rpcRefreshBudget(rpc.client).claim(CLAIM), answer);
    assertEquals(rpc.calls, [{
      fn: "claim_director_refresh",
      args: {
        p_trip_id: "trip-1",
        p_user_id: "user-1",
        p_day: "2026-12-19",
        p_memory_cap: 3,
        p_user_cap: 12,
        p_counted: true,
        p_lock_seconds: FILM_REFRESH_LIMITS.lockSeconds,
      },
    }]);
  }
});

Deno.test("a failed or odd claim fails closed, logged (#597)", async () => {
  for (
    const answer of [
      { data: null, error: { message: "function not found" } },
      { data: "maybe", error: null },
    ]
  ) {
    const logs: string[] = [];
    const budget = rpcRefreshBudget(
      fakeRpc(answer).client,
      (l) => logs.push(l),
    );
    assertEquals(await budget.claim(CLAIM), "unavailable");
    assert(logs[0].includes("director_budget_unavailable"));
  }
});

Deno.test("release frees the lock; a failure is only logged", async () => {
  const rpc = fakeRpc({ data: null, error: null });
  await rpcRefreshBudget(rpc.client).release("trip-1");
  assertEquals(rpc.calls, [{
    fn: "release_director_lock",
    args: { p_trip_id: "trip-1" },
  }]);

  const logs: string[] = [];
  await rpcRefreshBudget(
    fakeRpc({ data: null, error: { message: "down" } }).client,
    (l) => logs.push(l),
  ).release("trip-1");
  assert(logs[0].includes("director_lock_not_released"));
});

Deno.test("refund gives back that memory's refresh; a failure is only logged (#622)", async () => {
  const rpc = fakeRpc({ data: true, error: null });
  assertEquals(
    await rpcRefreshBudget(rpc.client).refund({
      tripId: "trip-1",
      userId: "user-1",
      day: "2026-12-19",
    }),
    true,
  );
  assertEquals(rpc.calls, [{
    fn: "refund_director_refresh",
    args: {
      p_trip_id: "trip-1",
      p_user_id: "user-1",
      p_day: "2026-12-19",
      p_refund_cap: 3,
    },
  }]);
  // Past the day's 3 refunds the database says no: the run counts.
  assertEquals(
    await rpcRefreshBudget(fakeRpc({ data: false, error: null }).client)
      .refund({ tripId: "trip-1", userId: "user-1", day: "2026-12-19" }),
    false,
  );

  const logs: string[] = [];
  await rpcRefreshBudget(
    fakeRpc({ data: null, error: { message: "down" } }).client,
    (l) => logs.push(l),
  ).refund({ tripId: "trip-1", userId: "user-1", day: "2026-12-19" });
  assert(logs[0].includes("director_refund_failed"));
});
