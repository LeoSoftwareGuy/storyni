// The director's daily budget and lock (#596, docs/film-refresh-rules.md).
//
// A draft film is rebuilt by code on every open, for free. The director
// (AI) looks again only when its inputs changed (director.ts,
// directorIsStale), and at most aiRefreshesPerMemoryPerDay times a memory
// and aiRefreshesPerUserPerDay times a user a day, the same for everyone.
// The values live in film_refresh_limits.json. Past a cap the film still
// updates by code, and the AI catches up the next day. Dev Plan inspector
// re-runs take the lock but are never counted.
//
// The counting and the lock are one RPC (migration
// 20261219120000_director_refresh_budget.sql), so two opens at the same
// moment can't both call the AI, nor two memories both take a user's last
// refresh.

import limits from "./film_refresh_limits.json" with { type: "json" };
import { logEvent, type LogLike } from "./anthropic.ts";

export const FILM_REFRESH_LIMITS: Readonly<{
  aiRefreshesPerMemoryPerDay: number;
  aiRefreshesPerUserPerDay: number;
  failedRunRefundsPerMemoryPerDay: number;
  lockSeconds: number;
}> = Object.freeze({ ...limits });

// What a claim got: the AI may run ('ok'), another open is running it
// ('locked'), today's memory or user cap is used, or the check itself
// failed ('unavailable': fail closed, the film plays by code).
export type RefreshClaim =
  | "ok"
  | "locked"
  | "memory_cap"
  | "user_cap"
  | "unavailable";

export interface RefreshBudget {
  // Takes the memory's lock and, when [counted], one of today's refreshes.
  claim(args: {
    tripId: string;
    userId: string;
    day: string;
    counted: boolean;
  }): Promise<RefreshClaim>;
  // Frees the lock once the run is over (also after a failed run).
  release(tripId: string): Promise<void>;
  // Gives back a counted refresh whose run failed (#622), at most
  // failedRunRefundsPerMemoryPerDay times a memory a day; past that the
  // failed run counts. Whether it was given back; a failed refund is
  // logged and the refresh stays counted.
  refund(
    args: { tripId: string; userId: string; day: string },
  ): Promise<boolean>;
}

// The user's local day, 'YYYY-MM-DD', from the app's UTC offset (minutes);
// UTC without one. A day of the budget is the user's own day, so
// "tomorrow" in the cap hint is theirs.
export function localDay(now: Date, utcOffsetMinutes?: number): string {
  return new Date(now.getTime() + (utcOffsetMinutes ?? 0) * 60_000)
    .toISOString()
    .slice(0, 10);
}

// deno-lint-ignore no-explicit-any
type SupabaseClient = any;

const CLAIMS: readonly string[] = ["ok", "locked", "memory_cap", "user_cap"];

// The budget on the database (claim_director_refresh /
// release_director_lock, refund_director_refresh). A failed claim fails closed (Leo, #597): no AI
// run, the film plays by code, and it is logged.
export function rpcRefreshBudget(
  client: SupabaseClient,
  log: LogLike = console.error,
): RefreshBudget {
  return {
    async claim({ tripId, userId, day, counted }) {
      try {
        const { data, error } = await client.rpc("claim_director_refresh", {
          p_trip_id: tripId,
          p_user_id: userId,
          p_day: day,
          p_memory_cap: FILM_REFRESH_LIMITS.aiRefreshesPerMemoryPerDay,
          p_user_cap: FILM_REFRESH_LIMITS.aiRefreshesPerUserPerDay,
          p_counted: counted,
          p_lock_seconds: FILM_REFRESH_LIMITS.lockSeconds,
        });
        if (error) throw new Error(error.message);
        if (typeof data === "string" && CLAIMS.includes(data)) {
          return data as RefreshClaim;
        }
        throw new Error(`unexpected claim: ${JSON.stringify(data)}`);
      } catch (err) {
        logEvent(log, "director_budget_unavailable", {
          trip_id: tripId,
          detail: (err as Error).message,
        });
        return "unavailable";
      }
    },
    async refund({ tripId, userId, day }) {
      try {
        const { data, error } = await client.rpc("refund_director_refresh", {
          p_trip_id: tripId,
          p_user_id: userId,
          p_day: day,
          p_refund_cap: FILM_REFRESH_LIMITS.failedRunRefundsPerMemoryPerDay,
        });
        if (error) throw new Error(error.message);
        return data === true;
      } catch (err) {
        logEvent(log, "director_refund_failed", {
          trip_id: tripId,
          detail: (err as Error).message,
        });
        return false;
      }
    },
    async release(tripId) {
      try {
        const { error } = await client.rpc("release_director_lock", {
          p_trip_id: tripId,
        });
        if (error) throw new Error(error.message);
      } catch (err) {
        // The lock runs out on its own (lockSeconds).
        logEvent(log, "director_lock_not_released", {
          trip_id: tripId,
          detail: (err as Error).message,
        });
      }
    },
  };
}
