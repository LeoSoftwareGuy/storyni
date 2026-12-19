> **Superseded (2026-12-19): the pricing model is now [`docs/pricing-model.md`](pricing-model.md)** (Film passes,
> a free first film, a chapter-1 preview, Unlimited yearly; #598). This file is history only: where it
> disagrees with `pricing-model.md` or `decisions.md`, they win.

> **Note (2026-12-11): this file is older than [`docs/decisions.md`](decisions.md), and that file wins.**
> This is the Milestone 6 monetization plan (v1), from when the app was called "Trevy". Prices,
> costs and free/Pro rules are as decided then. Where it disagrees with `decisions.md`, follow
> `decisions.md`. Contradictions found so far:
>
> 1. **Wrap-up gate.** This file: "View wrap-up" unlocks at **≥ 5 photos and ≥ 1 note**.
>    `decisions.md`: a memory needs **at least 15 photos** for a film (and 1 note; #432,
>    `wrap_up_limits.json`).
> 2. **Free photo cap vs film size.** This file caps free memories at **40 photos**, and that
>    cap is live (`TRV02`, migration `20260922145629`). Films now show up to **60 photos**
>    (`functionality.md` §8, #432). So a free memory's film tops out at 40 photos, and
>    "unlimited photos" doesn't mean a bigger film than 60 for Pro. **Decided 2026-12-11:**
>    the free plan keeps 40 photos per memory, Pro is unlimited; revisit with real user data
>    (`decisions.md`).
> 3. **What the AI writes.** This file says "only four short text fragments are
>    model-generated". `decisions.md`: **no AI-written sentences**. The director only picks ids
>    from code's candidate lists, and the classic film's lines come from the notes by code
>    (#463).
> 4. **Regeneration "not built".** Kept films can now be rebuilt when their photos change
>    ("Photos changed · Rebuild film", no AI call). `decisions.md`: kept films are frozen,
>    except for name, cover and a photo rebuild (#484).
> 5. **Name.** The title says "Trevy". The app is **Storyni** (2026-10-11).
>
> Not checked against `decisions.md`, because it has no lines on them: prices, vendor costs and
> the per-wrap-up Anthropic cost. The cost estimate assumes one call per memory, but the director
> now runs per memory with a photo analysis and up to 4 runs. For measured costs per memory, use
> [`docs/director-cost-baseline.md`](director-cost-baseline.md), not this file's estimate.

# Trevy — Monetization Plan (v1)

Pricing, cost projections, and free/Pro rules decided for Milestone 6.
Numbers are a starting budget based on published Sept 2026 vendor pricing and
stated assumptions — revisit after real user data exists.

## Price

- **$9.99/month**, standalone
- **$44.99/year** (pushed default — "~63% off" framing), matches market norm
  (competitors: Day One $34.99/yr, Polarsteps Plus €29.99/yr, FindPenguins
  ~$30/yr — all steer to annual at $2.50–3/mo effective)
- 7-day free trial on both plans (App Store/Play Store norm)
- Apple Small Business Program: enroll for the 15% cut (vs. 30% standard) —
  available under $1M annual revenue, no reason not to opt in

## Payment handling

Apple/Google require subscriptions to go through their own purchase systems
(App Store Connect / Play Billing) — this cannot be built as a direct
Stripe-style integration. **RevenueCat** is the recommended layer: configure
subscription products in both stores' consoles, RevenueCat's SDK handles the
purchase flow + receipt validation for both platforms, and its webhook
updates a Supabase entitlement table on every status change (purchase,
renewal, cancellation, refund, billing-issue). The app/backend never talks
to Apple/Google receipts directly.

## Recurring expenses

| Item | Cost |
|---|---|
| Supabase Pro | $25/month base (+ usage overage — storage $0.125/GB beyond 100GB, bandwidth $0.09/GB beyond 250GB) |
| Apple Developer Program | $99/year (~$8.25/month) |
| Google Play Developer | $25 one-time (not recurring) |
| Apple/Google revenue cut | 15% (Small Business Program) of gross subscription revenue |
| Anthropic API (wrap-up generation) | Claude Sonnet 5, $3/$15 per million input/output tokens → **~$0.03–0.05 per wrap-up generated** (once per memory; cached after) |
| RevenueCat | Free up to $2.5k MTR (monthly tracked revenue); paid tiers beyond — confirm current threshold at signup |

## Cost projection by user count

Assumptions: 5 memories/user/year, ~100 photos/memory, ~0.6MB/photo after
compression, storage is cumulative (1-year mark), bandwidth ≈ 2× new photo
volume/month (first view + re-fetch across devices), 5 wrap-ups/user/year.

| Users | Storage (1yr) | Storage overage | Bandwidth/mo | Bandwidth overage | Anthropic/mo | Supabase | + Apple | **Monthly infra total** |
|---|---|---|---|---|---|---|---|---|
| 100 | 30 GB | $0 | 5 GB | $0 | $1.67 | $25 | $8.25 | **~$35** |
| 1,000 | 300 GB | $25 | 50 GB | $0 | $16.67 | $50 | $8.25 | **~$75** |
| 10,000 | 3,000 GB | $362.50 | 500 GB | $22.50 | $166.70 | $410 | $8.25 | **~$585** |
| 10,000,000 | — | — | — | — | — | — | — | **not linear — migrate photo storage to R2/S3 + CDN well before this scale; Supabase's raw per-GB rate is not meant to carry this volume** |

## Breakeven

- Net revenue per monthly subscriber (after 15% cut): $9.99 × 0.85 = **$8.49/mo**
- Net revenue per annual subscriber: $44.99 × 0.85 = **$38.24/yr ≈ $3.19/mo**
- Infra cost per total user at 1,000-user scale: ~$0.075/mo
- **Breakeven conversion rate: well under 1%** at any realistic scale —
  infrastructure is not the constraining factor; acquisition/retention is.
  This justifies a generous free tier: a better free experience drives more
  conversions than it costs in infra.

## Free vs. Pro rules

| Rule | Free | Pro |
|---|---|---|
| Memories | 3, total, ever (lifetime cap, not monthly) | Unlimited |
| Photos per memory | 40 | Unlimited (soft technical cap **2,000**/memory — invisible, abuse/performance guard only, never shown in UI or paywall copy) |
| Photos per day | No separate cap (redundant with per-memory cap; two overlapping limits confuse users for no added protection) | No cap |
| Wrap-up generation gate | Requires **≥5 photos AND ≥1 note** (total across the memory, not per day) before "View wrap-up" unlocks | Same gate — applies to everyone, not a paywall mechanic |
| Per-day content nudge | Non-blocking prompt in Journal on an empty day ("Nothing from Day 3 yet — even one photo helps your wrap-up") — never blocks generation, just surfaces the existing fallback behavior the film already handles gracefully | Same |
| Wrap-up regeneration | **Not built** — cut from MVP entirely (see rationale below) | Not built |

### Why no per-day minimum, and why regeneration was cut

A strict per-day floor (e.g. 5 photos/day) was considered and rejected: it
can mathematically exceed the free 40-photo cap on trips of 8+ days (an
8-day trip would need the ENTIRE free allowance just to unlock generation),
and it punishes normal uneven travel (transit days, sick days, lazy days)
even when the trip overall is well documented. The non-blocking nudge
achieves the same "richer logging → better wrap-up" goal without the trap.

Regeneration was considered as a Pro feature but rejected: the wrap-up
screenplay's photo selection, ordering, and stats are deterministic (plain
queries), not AI — only four short text fragments are model-generated.
Regenerating with identical input photos/notes would produce a nearly
identical film with marginally reworded captions — not a compelling premium
feature. (A future, narrower feature — regenerate after adding NEW content
post-generation — remains a legitimate idea, not built in MVP.)

## What Pro actually unlocks (for paywall/profile copy)

- Unlimited memories (vs. 3 lifetime)
- Unlimited photos per memory (vs. 40)
- (Future, once built) HD video export of the wrap-up film
- Priority wrap-up generation (soft — no hard SLA promise needed at this cost profile)
