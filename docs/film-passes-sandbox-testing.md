# Film passes: sandbox testing guide

Issue #600. How to test Film passes and Pro on a real iPhone with Apple's sandbox, end to end: StoreKit → RevenueCat → our webhook and `sync_entitlement` → the database → the app. Do the setup in `docs/film-passes-setup.md` first.

Rules: `docs/pricing-model.md`. Screens: `docs/design/film-passes/FILM_PASSES.md`. What the app does: `docs/functionality.md`, Monetization. Tables and RPCs: `docs/data-model.md`, Film passes.

## Contents

1. Before you start
2. Accounts
3. Checking the server
4. The runs (the issue's acceptance, then the rest of the spec's matrix)
5. What sandbox can't test
6. When something looks wrong
7. Reporting back

---

## 1. Before you start

- **Setup done:** everything in `docs/film-passes-setup.md` §1–§5. The three products are "Ready to Submit" (or approved) in App Store Connect, the `film_passes` offering is Current in RevenueCat, and the webhook and secrets are set.
- **Webhook check:** RevenueCat → Project settings → Integrations → Webhooks → *Send test event* returns 200. A 401 means the Authorization header in RevenueCat doesn't match `REVENUECAT_WEBHOOK_AUTH_HEADER` in Supabase secrets (it must match exactly, including any `Bearer ` prefix).
- **Server deployed:** the #601 migrations are on the project, and `revenuecat_webhook`, `sync_entitlement` and `generate_wrap_up` are deployed from `main`.
- **App build:** a debug build from Xcode, or TestFlight, with `REVENUECAT_IOS_API_KEY` (the public `appl_…` key) in `.env`. A build without it has no purchases: the options sheet shows "Couldn't reach the App Store".
- **StoreKit configuration = None.** Xcode → Product → Scheme → Edit Scheme → Run → Options → StoreKit Configuration must be **None**. With `Storyni.storekit` selected, purchases stay on the phone and never reach RevenueCat or our server, so nothing is credited (setup doc §6).

## 2. Accounts

There are two kinds of account, and both matter:

- **A sandbox Apple Account** pays. Create testers in App Store Connect → Users and Access → Sandbox → Test Accounts (any email you own; it can't be a real Apple Account). On the iPhone, sign in under Settings → Developer → Sandbox Apple Account (on older iOS: Settings → App Store → Sandbox Account). You don't sign out of your real Apple Account.
- **A Storyni account** owns the passes and unlocks. The app tells RevenueCat its Supabase user id, so passes follow the Storyni account across reinstalls and devices.

**Use a fresh Storyni account for each run below** (a new email; Apple sign-in with "Hide my email" also works). An account that already exists has its first free film used and its memories unlocked as `legacy`, so it can't show a first film or a preview of an old memory.

**A sandbox year is short.** Pro renews every hour by default; you can change the rate under the sandbox account's settings on the phone (Manage → Subscription Renewal Rate). Apple stops renewing a sandbox subscription after a handful of renewals, which is the easy way to see it expire. Check Apple's current sandbox docs if these numbers have moved.

Memories need **15+ photos** for a film. Two memories per run is enough; give them a few days and a couple of notes so the preview has a chapter 2 ("Days 2–N").

## 3. Checking the server

Read-only checks in the Supabase dashboard (SQL editor, `select` only; never change rows by hand). Find the user id first:

```sql
select id, email from auth.users order by created_at desc limit 5;
```

Then, with `:uid` replaced by that id:

```sql
-- Passes: balance and history (append-only ledger)
select sum(delta) as balance from film_pass_ledger where user_id = ':uid';
select created_at, delta, reason, product_id, source_key
  from film_pass_ledger where user_id = ':uid' order by created_at;

-- Which memories are unlocked, and how ('first' | 'pass' | 'pro' | 'legacy')
select u.created_at, u.unlocked_by, t.name
  from film_unlocks u join trips t on t.id = u.trip_id
  where u.user_id = ':uid' order by u.created_at;

-- Pro and the first free film
select tier, expires_at, pro_ended_at, first_film_at, first_film_trip_id, last_event_at
  from entitlements where user_id = ':uid';

-- Webhook deliveries handled (newest first)
select received_at, type, id from revenuecat_events
  where app_user_id = ':uid' order by received_at desc limit 20;
```

Function logs: Supabase → Edge Functions → `revenuecat_webhook` / `sync_entitlement` → Logs. RevenueCat: Customers → search the Supabase user id → the customer's history and its webhook deliveries.

## 4. The runs

Each run lists the steps, what the app shows, and what the server should hold afterwards.

### Run A · First free film, a preview, buy a pass, keep, restore on reinstall

The issue's first acceptance: buy a pass, unlock, keep, restore on reinstall.

1. New Storyni account. Profile → YOUR PLAN reads **"Your first film is on us"**.
2. Make memory **A** (15+ photos) and open its journal. The Film button reads **Film**. Tap it: the whole film plays, with no end card.
   - Server: `film_unlocks` has A as `first`; `entitlements.first_film_at` is set.
3. Make memory **B** and open its journal. The **second-memory card** shows ("Your journal is always free…"); tap **Got it** and it stays gone on reopen. The Film button reads **Предпоказ** in Russian, **Preview** in English.
4. Play B. Chapter 1 plays like a full film, then the picture freezes and blurs, the music fades, and the card rises: **"Watch the whole film"**, "Days 2–N · NN more seconds", **"Unlock your full film"**, "Not now".
   - Check that **Keep forever** isn't in the controls.
   - Close and replay: the same ending. Scrub past it: it holds there.
5. **Unlock your full film** → the options sheet: "Unlock your film", the film line, **Film pass** preselected, prices from the store, "Save 20%" on 3 passes.
6. **Unlock for €4.99** → the App Store sheet (it says [Environment: Sandbox]) → pay. You should see "Opening the App Store…", then **"Your full film is unlocked · Picking up at chapter 2…"**. After 1.2 s the sheet drops and the film plays on from the frozen frame. The pill "✓ Your full film is unlocked" shows.
   - Server: the ledger has `+1 purchase` (`purchase:APP_STORE:<transaction>`) and `−1 spend` (`spend:<B's id>`), balance 0. `film_unlocks` has B as `pass`. `revenuecat_events` has a `NON_RENEWING_PURCHASE`.
   - If the webhook is slow, "Almost there · Your purchase is being confirmed." may show first. It should finish by itself within a few seconds, without a tap.
7. Let the film end → **Keep forever** → kept. Back in the journal, B reads **Watch again**.
8. Delete the app, reinstall, sign in to the same Storyni account. Profile → **Restore purchases** → "No purchases found for this Apple ID." is correct here (the pass was spent). Then check the things that matter:
   - B is still kept;
   - A plays whole;
   - the plan card reads "Unlock films with a Film pass or Pro".
9. Make memory **C**: it's a preview. Profile → **See options** → **3 Film passes** (preselected from Profile) → buy. The sheet shows **"Passes added"**, and the plan card shows **"3 Film passes"** with three amber tickets.
10. Play C to the end of chapter 1 → **Use 1 Film pass** → it plays on at once. Profile: **"2 Film passes"**, two amber tickets and one faint one.

### Run B · Pro, unlock without passes, let it expire, films stay unlocked

The issue's second acceptance.

1. New Storyni account. Play memory A (the free film). Make memory B (a preview).
2. B's end card → Unlock your full film → **Pro** → "Go Pro · €29.99/yr" with "Renews yearly. Cancel anytime." → subscribe. You should see **"You're Pro · Every film, unlocked."**, and the film plays on.
   - Server: `entitlements.tier = 'pro'` with `expires_at` about an hour ahead (sandbox); `film_unlocks` has B as `pro`; balance 0.
3. Profile: **"Pro · renews {date}"** · **Manage subscription ↗** opens the App Store's subscriptions page.
4. Make memory **C** while Pro: its Film button reads **Film** and it plays whole.
   - Server: C is `pro` in `film_unlocks` (recorded when it was created, or when it first played).
5. Cancel the subscription under Settings → Developer → Sandbox Apple Account → Manage (Apple's subscriptions page, which Manage subscription ↗ opens, lists only the real Apple Account's subscriptions, never sandbox ones), or wait for sandbox to stop renewing, and wait past `expires_at`.
   - Server: an `EXPIRATION` event; `entitlements.tier = 'free'` and `pro_ended_at` set. You can open the app to have `sync_entitlement` repair it if the webhook is late.
6. Profile shows the plan card of an account without Pro (#608): **"Unlock films with a Film pass or Pro"** · See options with no passes, **"N Film passes"** with some.
7. **B and C still play whole** (their `film_unlocks` rows stay). A new memory **D** is a preview, and its Film button reads **Preview**.

### Run C · Store states

1. **Cancel:** open the options sheet → buy → dismiss the App Store sheet. You're back on the cards with no message; the server is unchanged.
2. **Offline purchase:** Airplane Mode → buy. You should see **"Couldn't reach the App Store · Nothing was charged."**; back online → **Try again** works.
3. **Offline pass spend** (an account with passes): Airplane Mode → play a preview → **Use 1 Film pass**. You should see **"You're offline. Connect to unlock your film."**, and nothing is spent (no offline queue, #602).
4. **Restore with Pro:** on a second device or after a reinstall, signed in to the same sandbox Apple Account and a Storyni account without Pro → the options sheet's **Restore purchases** → **"You're Pro"**, and the film plays on.

### Run D · Russian and a small phone

Phone language Russian, ideally an iPhone SE (375 × 667). Check that nothing is truncated:

- the end card («Смотреть фильм целиком», «Использовать 1 пропуск» / «Открыть весь фильм»);
- the options sheet with **Pro** selected (the longest case), «Выгода 20%», the footer on two lines;
- the plan card («2 пропуска на фильм», «Pro · продление …»);
- the Film button «Предпоказ».

## 5. What sandbox can't test

- **Ask to Buy, end to end.** It needs a Family Sharing child account, which sandbox handles poorly. The app's side (the "Waiting for approval" frame, and the film finishing by itself once the credit arrives) is covered by tests. To see the frame, use `Storyni.storekit` in Xcode (Editor → Enable Ask to Buy), knowing that a local purchase never reaches the server.
- **Refunds of passes.** Apple refunds only through reportaproblem.apple.com in production. The server's handling (a refund debits the passes, the balance may go negative, unlocks stay) is covered by the database tests. Still unverified against a real RevenueCat event:
  - exactly how RevenueCat reports a consumable refund (`CANCELLATION` with which `cancel_reason`);
  - whether the REST API's `non_subscriptions` always carries `store_transaction_id`.

  Check both on the first real refund, or with RevenueCat's support.
- **Price changes and other storefronts.** Prices come from StoreKit. To see another currency, change the sandbox account's storefront (App Store Connect → the tester → App Store Country or Region).

## 6. When something looks wrong

| Symptom | Likely cause | Check |
|---|---|---|
| The sheet shows "Couldn't reach the App Store" at once | No `REVENUECAT_IOS_API_KEY`, the offering isn't Current, products aren't ready, or the Paid Apps agreement isn't active | RevenueCat → Offerings; App Store Connect → Agreements |
| Charged, but "Almost there" never finishes | Webhook rejected (401) or not delivered, and `sync_entitlement` can't see the purchase yet | RevenueCat → the customer → webhook deliveries; `revenuecat_webhook` logs; reopen the film (it looks again) |
| A pass bought twice in the ledger | Should be impossible (`source_key` is unique) | Send me the two rows' `source_key` |
| The Film button says Film on a locked memory | The first free film isn't used yet (expected), or the label hasn't refreshed | `entitlements.first_film_at`; reopen the journal |
| Pro bought, Profile still Free | Webhook late | Reopen Profile; `sync_entitlement` repairs it; `entitlements` row |
| Everything works in Xcode but nothing reaches the server | StoreKit Configuration is set in the scheme | Set it to None (§1) |

## 7. Reporting back

Comment on #600 (no keys, user ids or emails in the comment) with, for each run A–D: pass or fail, the step that failed, a screenshot, and the server rows you saw (balance, `unlocked_by`, tier).
