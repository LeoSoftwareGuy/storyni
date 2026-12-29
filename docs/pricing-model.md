# Pricing model (Film passes)

Decided by Leo on 2026-12-19; the first free film and the name Pro on 2026-12-20 (#600). This replaces the subscription plan in `docs/monetization-plan.md` (the old "Trevy" $9.99/month model). If code or another doc disagrees, this file and `docs/decisions.md` win. Prices are a starting point, set in RevenueCat and App Store Connect, so they can change without an app update.

**Status:** built in #600 (PRs #601–#605): the server, the preview, purchases, the UI. What the app does: `docs/functionality.md`, Monetization. Store setup: `docs/film-passes-setup.md`. Testing on a phone: `docs/film-passes-sandbox-testing.md`.

## In one paragraph

**The journal is always free; the film is what you unlock.** Everyone gets unlimited memories, photos, notes, expenses and plans. A user's **first film is free and complete**: the first memory whose film they open and play (see below). Every later film plays as a **preview** (the real AI-made film, stopped at the end of chapter 1) until the user unlocks it with a **Film pass** or **Pro**.

## What each memory gets

| | The first film, or any memory unlocked with a Film pass or Pro | Any later memory without a pass |
|---|---|---|
| Journal: photos, notes, expenses, plans | Unlimited | Unlimited |
| Photos in the film | Up to 60 ("Shown in the film") | Same film, but only the preview plays |
| Film | Full, keep forever, HD export | **Preview to the end of chapter 1**, then "Unlock your full film" |
| AI | 3 refreshes per memory a day, 12 per person a day (`film-refresh-rules.md`) | **One AI run** makes the preview, so it's the real film. No AI refreshes until unlocked |

- **The preview still updates by code.** Photos and notes added after the preview appear on the next open, as with every draft. Only the AI waits until the film is unlocked.
- **The preview stops at a natural break**, the end of chapter 1 (about 15–20 s): the opening, the title, the first day and the user's own words. It never cuts mid-scene.
- **What you see is what you get.** The preview is the same film the user gets after unlocking (same template, same picks), never a cheaper version.

## The first free film

- **Which film:** the first memory whose film the user actually **opens and plays**: it meets the film minimum and the Film button is active. Tapping a dimmed Film button never counts, and neither does creating a memory (Leo, #600).
- **Once per account, ever.** It is never granted again, even if that memory is deleted.
- Memories that existed before Film passes shipped all count as unlocked, and their owners' first free film counts as used.

## Products

| Product | Price (starting point) | What it does | Store type |
|---|---|---|---|
| **Film pass** | €4.99 | Unlocks one memory's film, forever | Consumable (credit kept on our server) |
| **3 Film passes** | €11.99 | Three passes to use any time | Consumable |
| **Pro** | €29.99 / year | Every film unlocked while it's active | Auto-renewing yearly subscription |

- **A pass is used only when the user taps "Unlock"** on a specific film, never automatically and never before they've seen the preview.
- **Unlocks are permanent:** a film unlocked with a pass, or during Pro, stays unlocked forever, even if Pro later ends.
- **Pass balances live on our server** (Supabase), tied to the account. Apple can't restore consumables, so "Restore purchases" restores Pro from Apple and the pass balance from our server.
- No monthly plan and no free trial: the first free film is the trial.
- Apple Small Business Program: 15 % commission.

## Wording rules

- Never put a price in general copy ("Films are €4.99"); the price depends on what they buy. Say **"Film pass"** or **"Unlock your full film"**. Prices appear only in the options sheet, from the store.
- Never suggest content is held hostage: the journal and everything in it stay free and visible. Only the full film needs unlocking.
- Explain it **before** it matters: a one-time, gentle note when the user creates their **second** memory. The final copy is in the spec (`docs/design/film-passes/FILM_PASSES.md` §8): "Your journal is always free. Next films unlock with a Film pass or Pro."

## Costs this protects

- AI runs only for films: one run per preview, plus refreshes only for unlocked films.
- Rough estimate with the 512 px small copies (#672): about €0.10–0.30 per preview. **To verify** with `docs/director-cost-baseline.md` after the first real run.
- Safety net: the daily AI limits, plus a monthly spending limit on the Anthropic API account.

## Decided against

- **A monthly subscription:** people make 3–4 memories a year.
- **A 40-photo cap on free memories + paying for HD** (the first proposal): it gives the film away for free and sells a weak perk.
- **A code-only preview (no AI):** it can come out as a different template and worse words than the paid film, which would feel like bait-and-switch.
- **Shuffle** as a paid perk: not built (`film-refresh-rules.md`).

## Open (to decide later)

- Final prices after real data (RevenueCat experiments).
- Rewards for sharing, for example a free Film pass for sharing your first film.
- Whether Pro gets extras later (for example a printed book discount).
