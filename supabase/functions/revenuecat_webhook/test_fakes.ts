// An in-memory WebhookStore with the database's rules (#600): a pass
// purchase credits once per (store, transaction), a refund needs its
// purchase and debits once, a reversed refund needs its refund, and a Pro
// event applies only when it's no older than the last one applied.

import type { PassWrite, ProKind, WebhookStore } from "./handler.ts";

export interface FakeStore extends WebhookStore {
  events: Set<string>;
  // The user id stored with each event.
  recordedUsers: (string | null)[];
  deletedUsers: Set<string>;
  authDown?: boolean;
  ledger: { key: string; userId: string; delta: number }[];
  pro: Map<
    string,
    {
      tier: string;
      expiresAt: string | null;
      endedAt: string | null;
      lastEventAt: string | null;
    }
  >;
  balance(userId: string): number;
  failNextWrite?: boolean;
}

export function fakeStore(): FakeStore {
  const s: FakeStore = {
    events: new Set(),
    recordedUsers: [],
    deletedUsers: new Set(),
    ledger: [],
    pro: new Map(),
    balance(userId) {
      return s.ledger.filter((r) => r.userId === userId)
        .reduce((a, r) => a + r.delta, 0);
    },
    seen(eventId) {
      return Promise.resolve(s.events.has(eventId));
    },
    userExists(userId) {
      return s.authDown
        ? Promise.reject(new Error("auth down"))
        : Promise.resolve(!s.deletedUsers.has(userId));
    },
    record(eventId, _type, appUserId) {
      s.events.add(eventId);
      s.recordedUsers.push(appUserId);
      return Promise.resolve();
    },
    creditPasses(p: PassWrite) {
      if (s.failNextWrite) {
        s.failNextWrite = false;
        return Promise.reject(new Error("database down"));
      }
      const key = `purchase:${p.store}:${p.transactionId}`;
      if (s.ledger.some((r) => r.key === key)) return Promise.resolve(false);
      s.ledger.push({ key, userId: p.userId, delta: p.passes });
      return Promise.resolve(true);
    },
    refundPasses(p: PassWrite & { reversed: boolean }) {
      const k = `${p.store}:${p.transactionId}`;
      if (!s.ledger.some((r) => r.key === `purchase:${k}`)) {
        return Promise.resolve(false);
      }
      if (p.reversed && !s.ledger.some((r) => r.key === `refund:${k}`)) {
        return Promise.resolve(false);
      }
      const key = `${p.reversed ? "refund_reversed" : "refund"}:${k}`;
      if (s.ledger.some((r) => r.key === key)) return Promise.resolve(false);
      s.ledger.push({
        key,
        userId: p.userId,
        delta: p.reversed ? p.passes : -p.passes,
      });
      return Promise.resolve(true);
    },
    applyPro(
      p: {
        userId: string;
        kind: ProKind;
        expiresAt: string | null;
        eventAt: string;
      },
    ) {
      const row = s.pro.get(p.userId) ??
        { tier: "free", expiresAt: null, endedAt: null, lastEventAt: null };
      if (row.lastEventAt !== null && row.lastEventAt > p.eventAt) {
        return Promise.resolve(false);
      }
      s.pro.set(p.userId, {
        tier: p.kind === "access"
          ? "pro"
          : p.kind === "expired"
          ? "free"
          : row.tier,
        expiresAt: p.expiresAt,
        endedAt: p.kind === "expired"
          ? (p.expiresAt ?? p.eventAt)
          : row.endedAt,
        lastEventAt: p.eventAt,
      });
      return Promise.resolve(true);
    },
  };
  return s;
}
