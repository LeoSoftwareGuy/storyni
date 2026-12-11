> **Note (2026-12-11): this file is older than [`docs/decisions.md`](decisions.md), and that file wins.**
> Below is the v6 backlog as kept in the chat project (status as of 2026-10-26). Read it
> as history and context. Where it disagrees with `decisions.md`, follow `decisions.md`.
> Contradictions found so far:
>
> 1. **Bundle id and URL scheme.** This file says `com.leo.travy` (naming section, #157's
>    `com.leo.travy://` scheme). `decisions.md`: `com.leo.storyni` (#200, #210); the deep-link
>    scheme is `com.leo.storyni://`.
> 2. **Who picks the film's look.** Milestone 7 has the user pick a *theme* before generating
>    (theme picker, `theme_id` on `wrap_ups`, free vs Pro themes, switch afterwards).
>    `decisions.md`: the template is **routed automatically**, first match wins
>    (Romantic → Golden Vows, Nightlife → Neon Night, Hiking & camping → Field Notes,
>    winter → First Snow, else Sky Story; #507). There's no theme picker, and nothing about
>    templates is decided as a free/Pro split.
> 3. **AI-written lines.** This file has the AI write the film's lines: #293 "AI-written lines
>    … + regenerate / edit", "regenerate just the 4 AI lines in the new theme's voice", and an
>    "AI voice" per theme. `decisions.md`: **no AI-written sentences**. Every word is the user's
>    caption, note line, place or title, and the director only picks ids from code's candidate
>    lists (#484).
> 4. **Default film.** This file says today's film is "Quiet Keepsake" (free).
>    `decisions.md`: the default is **Sky Story**.
> 5. **Kept films.** This file has themes switched and re-rendered after generation.
>    `decisions.md`: kept films are frozen, except for name, cover and a photo rebuild.
>    Drafts keep their saved route and re-route only when the vibes change (#507).
>
> Not a contradiction, just out of date: the "Open" table (#157, #162) and the issue counts
> are as of 2026-10-26. GitHub is the live status.

# Storyni (formerly Trevy) — Issue Backlog (MVP, v6)

**Status (2026-10-26): MVP feature-complete; real-trip test done (Amsterdam, 3 days) — app worked well; wrap-up film judged "boring" → improvements below.**
(Status 2026-10-06: in manual QA on a physical iPhone.)
Synced against GitHub (`LeoSoftwareGuy/traviato`): 90 issues closed, 2 open.
QA workflow: run the build on device via Claude Code (terminal, USB) → each bug
or change found becomes a GitHub issue → fixed via PR.

---

## 🏷️ Naming decision (2026-10-11): **Storyni** (sto-REE-nee)
Title "Storyni: Memory Films", subtitle "Trips, weddings & birthdays".
(Balloon Days, decided 2026-10-08, was rejected. Full research: `naming.md`.)
Repo `traviato` and bundle ID `com.leo.travy` stay as-is (internal).
To do before release:
- [ ] GitHub issue: rename all user-facing "Trevy"/"Traviato"/"Wander" → Storyni
      (UI copy, iOS display name, Android app label, guest landing, auth, paywall,
      notifications, Wrap-Up Film keepsake mark, AI prompt text if it names the app)
- [ ] Register storyni.com + storyni.app (Leo)
- [ ] Grab @storyni on Instagram / TikTok
- [ ] Manual EU check on TMview (classes 9, 41, 42)
- [ ] Professional trademark check before store submission
- [ ] Reserve name in App Store Connect + Play Console

## 🟡 Open — remaining before release

| # | Title | Notes |
|---|---|---|
| #157 | Email confirmation deep linking | `com.leo.travy://` scheme, Supabase redirect URL, cold/warm start, expired-link errors. **Do first.** |
| #162 | No feedback after signup while email confirmation pending | Largely superseded by #157 — re-scope to the "check your email" waiting state (+ optional throttled resend) once #157 lands. |

---

## ✅ Done — milestones

### Milestone 1 — Foundation (#1–#5)
Scaffold + CI (#1), Supabase wiring (#2), theme from Figma tokens (#3),
profiles migration + signup trigger (#4), auth feature (#5).

### Milestone 2 — Trips & planning (#11–#15, #21–#22)
trips + trip_card_view (#11), Home (#12), Create memory (#13), quests (#14),
Plan timeline (#15), checklist tables + seed (#21), Checklist UI (#22).

### Milestone R — Redesign alignment (#37–#42)
R-1 theme + shared components (#37), R-2 guest landing + auth (#38),
R-3 Home (#39), R-4 cover picker (#40), R-5 Plan banner + manage sheet (#41),
R-6 Checklist (#42).

### Milestone 3 — During the trip
- M3-1 day_notes + photos + bucket (#25)
- M3-2 Journal (#26; follow-ups #59, #113, #118)
- M3-3 points_ledger + bonus + achievements + RPCs (#27)
- M3-4 expenses + expense_summary_view (#28)
- M3-5 Expenses feature (#29; reworked per handoff §8 in #54)
- M3-6 Photo capture & upload (#30; multi-select #116)
- M3-7a bonus tables reshape + seed (#31)
- M3-7b Bonus tasks daily tray (#64)
- M3-7c Bonus notifications (#65; fixes #71, #73, #79)
- M3-8 Photo detail (#117 swipeable viewer, #149 snap strip + full-screen swiper)
- M3-9 Expenses Compare — built within #54 (verified on device)

### Milestone 4 — Wrap-up & profile (#93–#96)
- M4-1 wrap_ups + `generate_wrap_up` edge function (#93; grants #109, #129; logging #166)
- M4-2 Wrap-up playback (#94) → evolved into the **Wrap-Up Film** player
  (#125 data contract, #126 player, #134, #151 collage v2, #178, #187)
- M4-3 Wrap-up publish (#95) — block editing UI: not built (post-MVP)
- M4-4 Profile & achievements (#96; back nav #176)
- Entry gating: trip end + minimum content (#103, #107, #101)

### Milestone 6 — Monetization (#137–#142) — shipped in MVP
M6-1 entitlements table + server-side limit checks (#137), M6-2 RevenueCat
integration + purchase flow (#138), M6-3 server-side limits for memories &
photos (#139), M6-4 wrap-up content gate + Journal nudge (#140),
M6-5 Paywall (#141), M6-6 Profile subscription section (#142).
Related fixes: #153 (plan-limit snackbar), #156 (crash without RevenueCat key).

### Additional scope shipped
- Social sign-in: Apple + Google (#84)
- Custom cover upload (#81) — closes the old "cover upload pill" gap
- Trip editing via long-press on Home (#115)
- Photo deletion (#165, #175) + orphaned storage cleanup on memory delete (#170)
- App icon on all platforms (#167)
- Home query performance: index + N+1 fix (#131)

### QA fixes closed so far (Sep–Oct)
#155, #158 auth/signup · #163 calendar picker + last journal day ·
#164 no planning for past memories · #177 card button styling ·
#179 journal photo caching · #185 toast underline ·
#186 single-day memory labelling · plus earlier polish (#50, #52, #77, #82,
#83, #105, #111, #122).

---

## Post-MVP / open decisions
- Wrap-up **edit mode** (block editing) — not in handoff, not built.
- MP4 export of the Wrap-Up Film (possible higher paid tier).
- Confirm final pricing (tiers, monthly vs annual) in RevenueCat before store submission.

---

## 🎬 Wrap-Up Film improvements (from the Amsterdam real-trip test, 2026-10-26)

| # | Title | Type |
|---|---|---|
| #291 | Journal day photos are in reverse order (newest first) | Bug |
| #292 | Wrap-Up Film shows content out of chronological order | Bug |
| #293 | Make the AI-written lines specific and personal (+ regenerate / edit) | Improvement |
| #294 | Let the user choose which photos become the main moments | Feature |

Suggested order: #291 + #292 (bugs) → #293 (cheap, quick win) → #294 → Milestone 7 themes + music.
Decided against: a Reels/CapCut-style timeline editor (trim, speed per part) — too big for a solo dev and
turns "automatic film" into "edit a video yourself". Length options: not now.

---

## Milestone 7 — Wrap-Up themes (post-MVP, not yet issues)

Goal: user picks a theme before generating the Wrap-Up Film. Pro perk and a
clear differentiator vs. Apple/Google Photos Memories. Real-trip test (2026-10-26)
confirmed the need: the single fixed style feels boring. Plan after #291–#294.

### Build steps (Phase A)
1. **Refactor:** film renderer reads all styling from a `theme` object
   (no visible change; today's film = theme "Quiet Keepsake").
2. **Ship 2–3 themes**, each with one bundled music track.
3. **Theme picker** before generation + switch afterwards (re-render only;
   regenerate just the 4 AI lines in the new theme's voice).
4. Free: 1–2 themes; Pro: the rest.

### What a theme controls (per the 18-scene film)
| Part | Examples |
|---|---|
| Look | colour grade, grain, light leaks |
| Typography | title / bridge / keepsake fonts |
| Single moments | card flip · polaroid drop · slide projector |
| Flurries | prints on a table · film strip · postcards on a fridge |
| Pace | slow & calm ↔ quick & bouncy |
| Music | one matching bundled track |
| AI voice | wistful · playful · cinematic (prompt preset) |

Candidate themes: Quiet Keepsake (current, free), Old Money 70s, Party Night
(birthdays), Postcard (travel), Super 8 Home Movie.

### Music (decided 2026-10-26)
- **Not possible:** Spotify / SoundCloud / Apple Music — their terms forbid
  syncing their music to other apps' video/slideshows.
- **Start:** bundled library of ~10–20 instrumental tracks (1–2 per theme),
  bought/licensed with a licence that explicitly covers **in-app
  distribution** (many "free music" licences don't).
- **Later (with MP4 export/sharing):** a music API for apps, e.g. Epidemic
  Sound (free prototyping tier, custom pricing; covers end users, can cut
  tracks to length) or Soundstripe.
- AI-generated music: not now (legal uncertainty).

### Phase A — Style themes (no AI photo editing) — build first
Theme = everything *around* the photos; photos stay real.
- Look: color grade (LUT/shader), grain, light leaks, vignette — on-device.
- Type & layout: fonts, title cards, frames (polaroid / slide / torn paper).
- Motion & sound: transition style, pacing, music track (licensed/royalty-free).
- Voice: AI bridge + closing lines written in the theme's tone (prompt per theme).
- Theme picker before generation; theme stored on `wrap_ups` (e.g. `theme_id`).
- Entitlements: 1–2 free themes, 6–8 Pro (server-side check, reuse M6 entitlements).
- Cost: ~zero per film; works offline; no privacy change.
- Example themes (generic genres only): Old Money 70s, Super 8 Home Movie,
  Noir, Postcard 1950s, Pastel Symmetry, Space Opera.

### Phase B — AI photo restyling — later experiment
- Open-source image models via GPU hosting; restyle **only cover/keepsake
  card**, opt-in, not every photo.
- Risks to resolve first: per-image cost and generation time; face
  distortion on real people; sending private photos to a third party
  (privacy policy + EU/GDPR); model licenses (several popular models are
  non-commercial).

### Rules
- **No copyrighted/trademarked franchises** (e.g. Star Wars) in theme names,
  visuals, fonts or music — generic genres only. App Store + legal risk.

### Open decisions
1. Number of free vs Pro themes.
2. ~~Music sourcing/licensing~~ → bundled licensed tracks first (see Music).
3. ~~Theme change after generation~~ → yes: re-render + regenerate only the 4 lines.
4. Which 2–3 themes ship first, and their tracks.

## Notes
- Design source: `docs/design/` handoff (13 screens).
- Issue numbers above are real GitHub numbers.
