# Film passes: implementation spec

Prototype: `Pricing Paywall.dc.html` (one clickable phone at the top, then every state as a static frame).
Where this document and the prototype disagree, **the prototype is correct**.

Replaces `PRICING_PAYWALL.md` (photo limit, 720p/HD) and the subscription model in `design_handoff_memory_journal/M6_MONETIZATION_SPEC.md`. The M6 content gate (a film needs 5 photos + 1 note) and the empty-day nudge stay as they are.

---

## 0. The model

- The **journal is free and unlimited** for everyone: memories, photos, notes. No caps, meters or locks anywhere in it.
- The **film** is what's unlocked.
- The **first film** is free and complete: the first memory whose film the user opens and plays (Leo, #600, see §2).
- Every later film plays as a **preview**: the real film, stopped at the end of its first chapter.
- Unlocking continues the film from that exact frame. An unlocked film stays unlocked forever.

**Copy rules**
- Lead with the film. Never sell photos, storage or export quality.
- One short line per card. No paragraphs.
- Say "memory", never "trip".
- Never name a memory that may not exist. The Profile card names none.
- Say a thing once: a number appears as a badge *or* in a title, not both.

---

## 1. Products

Prices, currency and period come from StoreKit at runtime (`displayPrice`, `subscriptionPeriod`). Never format a currency in the app. Values below are placeholders.

| id (suggested) | Type | Placeholder | Grants |
|---|---|---|---|
| `film_pass_1` | Consumable | €4.99 | +1 Film pass |
| `film_pass_3` | Consumable | €11.99 | +3 Film passes, badge "Save 20%" |
| `pro_yearly` | Auto-renewable | €29.99 / year | every film while active, badge "Best value" |

- A pass never expires. Spending one unlocks one film forever.
- Buying from a preview spends a pass on that film immediately: the 1-pack leaves 0, the 3-pack leaves 2.
- Bought from Profile, passes are stored for later.
- Pro unlocks every film while active. Films watched or unlocked during Pro stay unlocked when it ends (record it per memory, §2).
- The "Save 20%" badge is computed: `round((3 × price(pass_1) − price(pass_3)) / (3 × price(pass_1)) × 100)`. Hide the badge if ≤ 0.

---

## 2. State

```
// user
passes          int
pro             { active: bool, renewsAt?: date, endedAt?: date }
firstFilmUsed   bool        // true once the first free film has been granted
// memory
filmUnlockedBy  null | 'first' | 'pass' | 'pro'
// derived
isFull(m)       = m.filmUnlockedBy != null || pro.active
planCard        = pro.active ? 'pro'
                : pro.endedAt ? 'ended'
                : passes > 0 ? 'passes'
                : !firstFilmUsed ? 'first'
                : 'free'
```

- The first time the user **opens and plays** a memory's film (it meets the film minimum and the Film button is active), set `filmUnlockedBy = 'first'` on that memory and `firstFilmUsed = true`. Creating a memory, or tapping a dimmed Film button, never counts. It is granted once per account, never again, even if that memory is deleted (Leo, #600; this replaces "on creating the first memory").
- While Pro is active, set `filmUnlockedBy = 'pro'` on every memory the user creates or opens. That record keeps them unlocked after Pro ends.
- Keep this server-side on the account, verified from StoreKit transactions, so it survives reinstalls and Restore.
- Film data needs `chapters[]` with durations and the journal day each one covers. The preview stops at `chapters[0].end`.

---

## 3. Tokens

These are the app's existing tokens, plus the ones the preview needs.

```
primary   #F29520    fg   #FBFAF6    fg2  #AEACB7    muted #92909E
label     #8E8C9B    small mono labels, footer, "per year". Passes 4.5:1 on navy; old #6D6D7A does not.
surf      rgba(19,23,54,.7)    bd  rgba(29,34,72,.9)    canvas #0C0F27
sheet     linear-gradient(180deg,#191B45 0%,#12143A 45%,#0E1031 100%)
scrim     rgba(5,6,18,.55)
badge     fill #2A2240, border rgba(242,149,32,.5), text primary, mono 8.5 / .12em
glassCard rgba(14,16,49,.82) + backdrop blur 18, border rgba(174,172,183,.18), radius 26
freeze    filter: blur(14px) brightness(.62) saturate(.9); scale 1.06
```

- **Type:** Fraunces 400 for headlines and prices; Roboto for UI; JetBrains Mono for micro-labels.
- **Tap targets:** at least 44 pt.
- **Motion:** sheets 250 ms `cubic-bezier(.2,.8,.2,1)`.
- **Freeze:** 600 ms ease-out. This is the deliberate exception: it's part of the film, not UI chrome.
- **Reduce Motion:** the frame is shown already blurred, the card appears in place, and nothing slides.

---

## 4. The preview ending (most important)

**While chapter 1 plays**, nothing says "preview": no badge, no watermark. The chapter progress strip at the top (5 segments, 3 pt) looks exactly as it does for a full film.

**At `chapters[0].end`:**

1. Hold the last frame and pause the video.
2. Over 600 ms, animate it to the freeze filter. Over the same 600 ms, fade the music to 0 with an equal-power curve. The sound icon switches to its low state.
3. After 450 ms, the end card rises 60 pt → 0 with opacity 0 → 1 over 250 ms. It sits 14 pt from each side and 34 pt from the bottom (22 on SE).

**End card**, centred, padding 24 20 10, gap 10:

| Element | Style | EN | RU |
|---|---|---|---|
| Headline | Fraunces 27 (24 SE) | Watch the whole film | Смотреть фильм целиком |
| Data line | Roboto 500 13, fg2 | Days 2–6 · 52 more seconds | Дни 2–6 · ещё 52 секунды |
| Data line, single-day memory | same | 52 more seconds | Ещё 52 секунды |
| Primary (has passes) | 54 pt, amber | Use 1 Film pass | Использовать 1 пропуск |
| Primary (no passes) | 54 pt, amber | Unlock your full film | Открыть весь фильм |
| Quiet | 44 pt, text only, fg2 | Not now | Не сейчас |

**Data line rules**
- **Days** are the journal days still to come in the film after the preview stops: from the first day of chapter 2 to the memory's last day, written as a range with an en dash ("Days 2–6" / «Дни 2–6»).
- One remaining day is "Day 2 · 52 more seconds" / «День 2 · ещё 52 секунды».
- A memory that covers a single day has no days part: "52 more seconds" / «Ещё 52 секунды», with the first letter capitalised when it starts the line.
- **Seconds** are the film's remaining running time, rounded to the nearest second.
- From 60 s up: "1 min 12 s more" / «ещё 1 мин 12 с».
- RU plurals for the seconds: 1 секунда / 2–4 секунды / 5+ секунд (21 → «ещё 21 секунда»).
- Days use the memory's day numbers, not calendar dates. That way a birthday, a wedding and a trip all read the same.

**Actions**

- **Unlock your full film** opens the options sheet (§5) over the frozen frame. The card hides while the sheet is up and comes back if the sheet closes without a purchase.
- **Use 1 Film pass** spends a pass immediately: no sheet, no store, no confirmation step. Spending is server-authoritative: there is no offline queue. Offline, the button shows "You're offline. Connect to unlock your film." / «Нет сети. Подключитесь, чтобы открыть фильм.» and nothing is spent (Leo, #602).
- **Not now** closes the player and returns to the journal. Nothing changes; the Film button still reads Preview.
- The close button (top left) behaves like Not now.
- **After unlocking** (§6), the freeze filter animates back to none over 400 ms and the music fades back in over 400 ms. Playback resumes at `chapters[0].end` and chapter 2 begins.
- A status pill "✓ Your full film is unlocked" sits 126 pt from the top. It fades out after 2.2 s.

**Replays.** Replaying a preview always shows the full chapter 1 and the same ending. Scrubbing past `chapters[0].end` is clamped there.

---

## 5. Options sheet

A bottom sheet with auto height (max: screen minus 60). It has a grabber and a 44 pt close button at top 12 / right 14 that is always visible. A scrim tap or a swipe down also closes it.

| Part | Spec | EN | RU |
|---|---|---|---|
| Title | Fraunces 27 (24 SE), right padding 50 | Unlock your film | Откройте свой фильм |
| Title from Profile | same | Unlock your films | Откройте свои фильмы |
| Film line (not from Profile) | 44×30 cover with ▶ + mono 9.5 label | LAPLAND TRIP · 5 CHAPTERS · 1:19 | ЛАПЛАНДИЯ · 5 ГЛАВ · 1:19 |
| Card 1 | | Film pass · One film, forever. · €4.99 | Пропуск на фильм · Один фильм навсегда. · 4,99 € |
| Card 2 | badge above the price | 3 Film passes · Your next three films. · SAVE 20% · €11.99 | 3 пропуска · Три следующих фильма. · ВЫГОДА 20% · 11,99 € |
| Card 3 | badge above, unit below the price | Pro · Every film. · BEST VALUE · €29.99 · per year | Pro · Все фильмы. · ВЫГОДНЕЕ ВСЕГО · 29,99 € · в год |
| Primary | 54 pt, follows the selection | Unlock for {p} / Get 3 passes · {p} / Go Pro · {p}/yr | Открыть за {p} / 3 пропуска · {p} / Pro · {p} в год |
| Under the button, card 2 (not from Profile) | mono 9 label | 1 USED NOW · 2 SAVED | 1 СРАЗУ · 2 НА ПОТОМ |
| Under the button, card 3 | Roboto 11.5 label | Renews yearly. Cancel anytime. | Продлевается каждый год. Отмена в любой момент. |
| Footer | Roboto 500 12 fg2, 3 pt dots, wraps | Restore purchases · Terms · Privacy | Восстановить покупки · Условия · Конфиденциальность |

**Option card** (`OptionCard`):

- Layout: radio 22 · title (Roboto 600 14.5) over a line (12) · right column (badge, then price in Fraunces 20, then unit in 11 label). Padding 13 16 (11 14 on SE), min-height 64, radius 16, gap 10 between cards.
- Selected: fill amber .10, 1.5 pt amber .65 border, filled radio with ✓, price in amber.
- Unselected: surf with a 1.5 pt bd border and a hollow radio.
- The badges never glow or animate, and Pro is never preselected.

**Preselection:** Film pass from the preview; 3 Film passes from Profile.

**Pages that open the sheet:** the preview end card, the Profile card (See options / Buy more), and nothing else. The journal never opens it: tapping Preview plays the film.

---

## 6. Purchase states

| State | What the user sees | Then |
|---|---|---|
| Loading | Spinner + "Opening the App Store…" / «Открываем App Store…» in the button. Other cards at 45 %. Close still works. | StoreKit returns |
| Success | Sheet content becomes: balloon rises (250 ms), "Your full film is unlocked" / «Весь фильм открыт», "Picking up at chapter 2…" / «Продолжаем с главы 2…» | After 1.2 s the sheet drops and the film continues (§4) |
| Success, Pro | "You're Pro" / «У вас Pro», "Every film, unlocked." / «Все фильмы открыты.» | same |
| Success from Profile | "Passes added" / «Пропуски добавлены» (or the Pro text) | the sheet closes and the card updates |
| Cancelled | The sheet as it was, same selection | No message |
| Failed / offline | Wifi tile, "Couldn't reach the App Store" / «Не удалось связаться с App Store», "Nothing was charged." / «Деньги не списаны.», **Try again**, quiet **Not now** | Try again reruns the same product |
| Pending (Ask to Buy) | Same frame: "Waiting for approval" / «Ждём подтверждения», "Your film unlocks once it's approved." / «Фильм откроется после подтверждения.» | Unlock when the transaction arrives |
| Restore, nothing found | Neutral inline row under the footer: "No purchases found for this Apple ID." / «Для этого Apple ID покупок не найдено.» | Cleared on the next tap |
| Restore, found | Success frame | Resume |

---

## 7. Profile · Your plan card

This replaces the Subscription section (the "Storyni Pro" card, its meters, and the PRO pill under the handle).

- **Section label:** YOUR PLAN / ВАШ ПЛАН.
- **Card:** one row, padding 18, radius 20, gap 14. The title is Fraunces 21 and wraps.
- **Fill:** amber .07 with an amber .30 border for First, Passes and Pro; surf with a bd border for Free and Ended.
- **Below the card:** a centred "Restore purchases" link, 44 pt tall.

| State | Leading | Title EN / RU | Action |
|---|---|---|---|
| First (unused, incl. new user) | balloon 26 | Your first film is on us / Первый фильм — в подарок | — |
| Free (used) | — | Unlock films with a Film pass or Pro / Открывайте фильмы с пропуском или Pro | **See options** / Варианты → sheet from Profile |
| Passes | `PassCounter` | {n} Film passes / {n} пропуска на фильм | **Buy more** / Купить ещё → sheet from Profile |
| Pro | — | Pro · renews {date} / Pro · продление {date} | **Manage subscription ↗** / Управлять подпиской ↗ → `AppStore.showManageSubscriptions` |
| Pro ended | — | Your unlocked films stay yours / Открытые фильмы остаются с вами, + 12 pt sub "Pro ended {date}" / «Pro закончился {date}» | **See options** |

- **Secondary buttons** (See options, Buy more): min-height 44, padding 0 18, radius 14, amber .14 fill, amber .45 border, amber text, no wrapping.
- **`PassCounter`:** ticket glyphs at 20 pt, `max(3, passes)` of them. Amber for each pass left, `rgba(174,172,183,.3)` for used ones. Hidden from VoiceOver, since the title already says the count. Above 6 passes, show only the title.

---

## 8. Journal

- **No photo limit, no meters, no lock on Photo or Note.** Remove the 38/40 and 40/40 states.
- **Film button on a preview memory.** Option A (preferred): the label reads **Preview**, with the same amber pill and ▶. Option B: it keeps "Film" and gets a 20 pt lock badge at its top right (`#2A2240` fill, amber .6 border, 11 pt lock). In both, it stays tappable and plays the preview. VoiceOver: "Preview film".
- **Unlocked, first or Pro memory:** "Film", exactly as today.
- **Second memory, once.** The first time the user opens their second memory's journal, show a card under the day header:
  - Styling: amber .08 fill, amber .35 border, radius 18, balloon 28, Fraunces 16.
  - Copy: "Your journal is always free. Next films unlock with a Film pass or Pro." / «Журнал всегда бесплатный. Следующие фильмы открываются с пропуском или Pro.»
  - Button: **Got it** / Понятно.
  - Store `seenSecondMemoryNote`.
- **Keep forever**, at the film's end, applies to unlocked films only. A preview never reaches its end.

---

## 9. Small phones and Russian

**At 375 × 667:**
- End card: headline 24, bottom 22, film title 44.
- Sheet: padding 16 18 and option padding 11 14, so it fits without scrolling. It scrolls if Dynamic Type grows.

**Russian:** nothing truncates. Every title, button and badge wraps.
- Primary buttons allow two lines (padding 6 16, `text-wrap: balance`).
- Badge column and price are `nowrap`; the card line wraps instead.
- The footer wraps to two lines.
- Checked on iPhone SE in frames 6e–6j: the preview ending (also with passes and for a single-day memory), the options sheet with Pro selected (the worst case) and the plan card.
- «Использовать 1 пропуск» fits on one line on SE; the button still grows to fit if needed. Russian says «пропуск» everywhere (end card, options sheet, Profile; Leo, #602).

**Plurals:** use ICU rules for пропуск (1 пропуск / 2–4 пропуска / 5+ пропусков) and глава. Format dates with `Date.FormatStyle` (`12 мар 2027`). Prices come from StoreKit; never write "€" by hand.

---

## 10. Components

| Component | Props |
|---|---|
| `PreviewEnd` | `remainingDays: {from, to} \| null`, `remainingSeconds`, `hasPasses`, `onUnlock`, `onUsePass`, `onNotNow` |
| `FilmOptionsSheet` | `source: preview / profile`, `film?`, `products[]`, `state: idle / loading / success / failed / pending`, `restoreResult?` |
| `OptionCard` | `title`, `line`, `price`, `unit?`, `badge?`, `selected`, `disabled` |
| `PlanCard` | `state: first / free / passes / pro / ended`, `passes`, `renewsAt`, `endedAt` |
| `PassCounter` | `left`, `size` |
| `FilmButton` | `mode: film / preview` (or `lockBadge`) |
| `SecondMemoryNote` | `onDismiss` |

---

## 11. Test matrix

| Case | Expected |
|---|---|
| New user, no memories | Profile: "Your first film is on us" |
| First film played | Film button "Film"; the whole film plays; no end card |
| Second memory, first open | Second-memory card; Film button "Preview" |
| Preview, no passes | Chapter 1 plays, freeze + fade, card "Watch the whole film" · "Days 2–6 · 52 more seconds" · "Unlock your full film" |
| Preview of a single-day memory | Data line is only "52 more seconds" |
| Not now | Back to the journal, nothing changed |
| Unlock → Film pass | Film continues from the end of chapter 1; button now "Film" |
| Unlock → 3 passes | Continues; passes = 2; Profile "2 Film passes" |
| Unlock → Pro | Continues; every film is full; Profile shows Pro |
| Preview with 2 passes | Card button "Use 1 Film pass"; tap → continues; passes = 1 |
| Pro ends | Films unlocked during Pro stay full; new films preview; Profile shows "Your unlocked films stay yours" |
| Store cancel | Sheet unchanged, no message |
| Offline purchase | Failed frame; nothing charged |
| Offline pass spend | "You're offline. Connect to unlock your film."; nothing spent (no offline queue, Leo, #602) |
| Ask to Buy | Pending frame; unlocks on approval while the user is still on the preview, else with Use 1 Film pass next time (Leo, #603) |
| Reinstall + Restore | Passes, unlocked films and Pro come back |
| Scrub past chapter 1 in a preview | Clamped; end card shows |
| RU, SE, Pro selected | No truncation |
| Reduce Motion | Frame shown blurred, card in place, no slides |
| VoiceOver | Close first in focus order; cards announce selected state, price and badge |
