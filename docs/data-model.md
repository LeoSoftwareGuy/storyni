# Storyni — Data Model (MVP, v4)

Derived from `functionality.md` v4. Postgres (Supabase) — migrations only, RLS on
every table, explicit grants (auto-expose disabled). DB keeps `trips` (UI:
"memory"); screenplay lives in `wrap_ups`.

**v3 note:** the redesign handoff changed NO schema. Its sample star values
(per-quest ✦, photo ✦1) were rejected — canonical economy stands: note 1 ·
photo 2 · quest 1 (flat) · bonus per template. Vibes and achievement seeds stay
as below. Compare and the expenses breakdown are fully derived client-side.

## Contents

Read only the section for the table you're changing (search for its heading). The migrations in `supabase/migrations/` are the truth; this file explains them.

- **Design decisions**: no trip_days, derived status, star ledger, owner-only, vibes, achievements, covers.
- **Tables**: `profiles`, `trips` (picked place, edit dates), `quests`, `journal_notes` (many timed notes, logical day), `day_notes` (dropped), `photos` (film pick), `checklist_items`, `expenses`, `bonus_task_templates` / `bonus_task_assignments`, `points_ledger`, achievements.
- **Film passes** (#600): `film_unlocks`, `film_pass_ledger`, `entitlements` (first free film, Pro ended), `revenuecat_events`, the RPCs (`film_access`, `start_film`, `unlock_film`, `film_plan`), the keep gate (TRV07) and `content.preview`.
- **`wrap_ups`**: draft vs kept, the `director` record and `content`, by far the longest section. Bold-led bullets, each tagged with its issue:
  - core: draft / frozen, director, film from the vibes (#433), film length (#434), limits (#432), template routing (#507);
  - per film: `content.sky` (#345, #463), `content.golden_vows` (#346, #458, #460), `content.neon_night` (#363, #444–#473, #564), Field Notes (#495, #500), First Snow (#508, #512, #557), Sunkissed (#551, #557, #559, #562);
  - shared: the real story (#398), chosen lines (#419), times where they happened (#461), wall-clock and photo Edit time (#468, #483), the Journal day is the truth (#468), readable clauses (#469), variety first (#503), words as sentences (#505), films follow the trip (#561), shown and featured (#564), film contract (#561).
- **`photo_analysis`**: the director's cached photo analysis.
- **`storyni_director`** (#672): whether the account lets the AI make its films.
- **`client_events`** (#632): what the app reports about itself (a film's playback hand-over); insert-only, unreadable through the API.
- **Views**, **Storage**, **Seeds**, **Countries** (#487), **Open questions**, **Resolved**.

## Design decisions

1. No `trip_days` table — children carry `day_date`; "Day N" computed.
2. No stored trip status — derived from dates.
3. Points are a ledger (UI: stars); balance = SUM; writes only via RPCs.
4. Owner-only access everywhere (no sharing in MVP).
5. Vibes as `text[]` (fixed 11: Romantic, Adventure, Cultural, Chill, Foodie,
   Road trip, Hiking & camping (#507), Wellness, Wildlife, Nightlife,
   Photography — an app-side list, no database check).
6. Achievements server-awarded, idempotent: `check_achievements_for(user)`,
   run by statement-level triggers after writes to trips, photos,
   journal_notes and points_ledger (#482); `check_achievements()` RPC
   (auth.uid()) stays for the app.
7. Expenses are plain owner rows; totals/compare derived, not stored.
8. **Cover images**: `trips.cover_image_path` holds either a bundled-asset id
   (`asset:<name>` — MVP cover picker) or a storage path (photo "Set as cover").
   App interprets by prefix.

## Tables (unchanged from v2 except where noted)

### `profiles`
`id (=auth.users.id), username?, bio?, avatar_url?, created_at, language?,
dictation_language?` (`language` is `en`/`ru` — no Estonian UI, #245 —
NULL = follow the device, #236; `dictation_language` is `en`/`ru`/`et`, NULL
= not chosen yet, #218).
RLS: select/update own; insert via trigger.

### `trips`
`id uuid PK (client-generated), user_id FK, name, destination?, country_code?
(ISO-3166-1 alpha-2), place_city?, place_lat?, place_lng?, start_date, end_date (required since #270; check >= start), vibes text[]
default {}, cover_image_path?, created_at, updated_at`.
RLS owner-only, all ops. Free-tier 3-memory limit app-side.
**Picked place** (#487): `destination` stays free text; `country_code`,
`place_city` (English name, null for a country) and the city's coordinates
are written only when the user picks a suggestion from the app's offline
place list (`assets/places/places.tsv.gz`, GeoNames cities ≥ 15k + every
country, EN + RU, built by `tool/build_places.dart`) — or types a listed
place exactly ("Tallinn, Estonia"). Free text writes none of them.
**Manage sheet edit dates** (#271): `set_trip_dates` RPC — quests move with the
start date; notes/photos/bonus assignments keep their `day_date`; rows outside
the new range are deleted after a two-step warning. No schema change.

### `quests`
`id, trip_id (cascade), day_date, time?, title, place_text?, position,
completed_at?, created_at`. **No per-quest points column** (flat ✦1 rejected the
mockup's variable values). RLS via parent trip; index (trip_id, day_date).

### `journal_notes` (#397, #400)
`id uuid PK (client-generated), trip_id (cascade), day_date (logical day),
taken_at, edited_at, content (non-blank), dictated bool, photo_id? → photos
(on delete set null; same trip, checked in RLS), legacy bool, created_at`.
Many notes per day, each saved by its own Done and shown at `taken_at`.
`day_date` is decided by the app when the note is saved, with the shared
**logical-day rule** (`lib/core/utils/logical_day.dart`): an item from
00:00 to before 08:00 stays on the previous item's day unless there was a
gap of ≥ 4 h. Stats, achievements and the film just read `day_date`.
An update trigger keeps `trip_id`, `taken_at` and `legacy`, and stamps
`edited_at`. RLS owner-only via the trip; indexes (trip_id, taken_at) and
photo_id. Stars: ✦1 per new note, at most 3 per day (counted in
`points_ledger.day_date`); edits and deletes never change stars.

### `day_notes` — dropped (#406)
The old one-note-per-day table (`unique (trip_id, day_date)`). #400 copied
every non-empty row into `journal_notes` as one `legacy` note **with the
same id** (ledger rows, director plans and kept films keep pointing at it),
`taken_at = edited_at = updated_at`, and made it read-only; #406 dropped it.

### `photos`
`id (client-generated), trip_id (cascade), day_date?, storage_path, caption?,
lat?, lng?, country_code? (#487: the GPS's country — nearest listed city
within 100 km, decided by the app at upload), place_text?, people_tags text[] default {}, taken_at?, created_at`.
Photo detail's tagging edits `place_text` / `people_tags` / `caption` — no new
columns. **In the film** (#294, one boolean since #577):
`use_in_wrap_up bool not null default true` — true = shown in the film (the
film's own pacing decides which shots become main moments), false = never in
the film — plus `use_in_wrap_up_set_at timestamptz?`, stamped by a trigger
when the choice changes; newer than a kept film's `generated_at` means
"Photos changed · Rebuild film". Migration `20261218120000` mapped Leave out
→ false and Auto / Always → true (trigger off for the backfill, so no kept
film turned stale). Before #577 it was nullable: null = Auto, true = Always
(a main moment first; 15+ Always photos were exactly the film's).
**Every "Always pick" mentioned further down this file (film plans, mosaics,
hearts, directors) is history: since #577 no photo has a priority, and no film
reads one.**

### `checklist_items` / `checklist_suggestions`
As v2: category check over `travel_essentials, clothing_shoes, toiletries_health,
gadgets_tech, nice_to_haves`; `is_essential`; suggestions seeded per category.
Items seeded from a suggestion carry its `suggestion_code` (#285) and render in
the current UI language; custom items (code null) keep their `title`.

### `expenses`
As v2: `amount numeric(10,2) > 0`, category check (`food, drinks, transport,
accommodation, activities, shopping, other`), `spent_on`, EUR-only.
**Amounts** (#516): entered as integer cents in the app only and stored in the existing `amount numeric(10,2)` as `cents / 100`. Delete is a real delete; the sheet's Undo re-inserts the row with its original id from memory. No schema change.
`food_drinks` was split into `food` and `drinks` in #486; its rows became
`food` (the app still reads an old `food_drinks` as Food).
Breakdown (per-day avg, biggest category, per-category bars) and Compare are
all client-side derivations; `expense_summary_view` supplies per-trip totals.

### `bonus_task_templates` — RESHAPED (v4; migration amends the M3-3 tables)
`id bigint PK, code text unique, title (the prompt, slot-filled client-side),
detail?, points int (regular 1–3 · starter 1 · stretch 3 · milestone 5 ·
streak_saver 2), phase check (arrival/middle/departure/anytime), kind check
(regular/starter/stretch/milestone/streak_saver)`.
Dropped: `duration_hours`, `trigger`. Seed ~30–35 with **≥ 20 in
anytime+middle** (2/day × 10-day no-repeat window must not run dry).
Select-only for clients.

### `bonus_task_assignments` — RESHAPED (v4)
`id uuid PK, trip_id (cascade), template_id FK, day_date date, completed_at?,
photo_id?, created_at`, **unique (trip_id, template_id, day_date)**.
Dropped: `status`, `expires_at`. Expiry is DERIVED: expired ⇔ `day_date <
today AND completed_at IS NULL` — never stored, never rendered as failure.
Exception: `streak_saver` assignments stay live past their day until
completed. The daily draw is computed deterministically client-side
(hash(trip_id, day_date) over eligible templates, phase-filtered, minus the
10-day repeat set) and inserted idempotently via the unique constraint.
### `points_ledger` — values in `award_points` RPC; `trip_id` cascades, so deleting a memory deletes its stars (#247)
`day_date?` (#400): a note row's day, for the 3-note-stars-a-day cap. A
deleted note's row stays, so deleting and rewriting can't farm stars;
`set_trip_dates` removes note stars by this day.
### `achievement_templates` / `user_achievements` — unchanged (seeded 8:
first_adventure, globetrotter, century, star_collector, shutterbug, storyteller
+ 2 per design; `check_achievements` RPC). Storyteller's `notes` metric (and
`profile_stats_view.notes_count`) counts **days with at least one note**
since #400, not notes.

### `wrap_ups` — draft vs frozen (#187)
`trip_id PK/FK cascade, content jsonb (assembled film), generated_at,
published_at?, ai_fields jsonb? (the classic film's 4 lines),
words_deleted_at?`.
- `published_at IS NULL` = **draft**: `generate_wrap_up` rebuilds `content`
  from current photos/notes on every open. The classic film's lines are
  built from the notes (`code_lines.ts`, #463) and stored in `ai_fields`,
  so a film kept from the draft keeps them; no AI call writes them.
  `ai_input_hash` and `ai_generation_count` (the old 4-call cap) were
  dropped in #395. The row is updated in place, never deleted.
- The classic film's `unlock` badge is the latest one earned **during the
  memory** — from `start_date` to the end of `end_date` (#395); a badge
  from a later memory never shows, and no badge triggers a rebuild or a
  director run.
- `published_at` set = **frozen**: returned as stored, rebuilt only on
  "Rebuild film" (#294) or after a delete (#684, below). The
  client prunes references to since-deleted photos at playback. Clients can
  only set `published_at` (column grant), and never back to NULL. One
  exception on the way out (#484): the memory's current name replaces the
  kept film's title (`keepsake` title lines, `sky.title`,
  `neon_night.title`, `golden_vows.names`; `kept_name.ts`) — not stored, no
  AI call, so renaming a kept memory renames its film. A kept memory's
  vibes and dates can't change in the app.
- **Deleted words** (#684, migration `20261229150000`): deleting rows of
  `journal_notes` or `photos` sets `words_deleted_at` on the memory's film
  and cuts `director` down to `wrap_up_director_without_words` (statement
  triggers): the picks stay by id, every copied text goes, so do titles the
  AI wrote. While marked, a `director` written by a late AI run is cut the
  same way. `generate_wrap_up` rebuilds a marked kept film on any call, by
  code, with new `ai_fields`, and clears the mark only if nothing was
  deleted meanwhile (else it builds again, 3 times at most, then `409
  memory_changed`). A draft's mark is cleared before its data is read. The
  app asks for the rebuild right after the delete, and again when it opens a
  marked film. A new text field in `director` is dropped unless it's added
  to the function's list. `delete_photo` also deletes the photo's notes.
Post-MVP: `video_path`, `video_status`.
- `director jsonb?` (#328, Wrap-Up Film v2): the last director run — the
  `plan_version: 2` film plan or why it fell back, token usage + estimated
  cost. Service-role writes, owner reads (debug Plan inspector). Since
  #380 the plan is two strict Anthropic calls: `emit_film_plan` (classic
  plan, Sky Story, and `special_film`: golden_vows / neon_night / none),
  then — only for golden_vows or neon_night — that film's section alone
  (`section_attempts`; usage `call: "section"`). One tool with every
  film's section compiled to a grammar Anthropic rejected as too large.
  Since #382 code repairs what it can before checking a section instead
  of discarding it: Sky Story Always picks the director left off go into
  free slots, then onto continuation pages (headline null), then in place
  of Auto photos; Neon Night moment photos from another chapter are
  dropped, a moment whose count no longer fits takes a type that does, and
  Always picks join a moment of their chapter. A draft's
  `content` carries `plan_version` + `plan` while that plan still fits.
  Since #345 the record also holds the Sky Story pages (`sky_story`,
  `sky_problems`), every analysed photo's `hero_scores`, and `photo_days` +
  `run_count`: the director re-runs on its own when a memory's photo days
  change, up to 4 runs (replaced by #596, below). It is on for everyone;
  `WRAP_UP_DIRECTOR_USER_IDS=off` switches it off.
- **Refresh rules** (#596, `docs/film-refresh-rules.md`; migration
  `20261219120000`): `director.inputs` holds what the director could
  choose from when it ran (each note's day + a hash of its text, each
  photo's day + a hash of its caption). `directorIsStale` compares it with
  the memory now (a note new, edited, deleted or moved; a photo new, moved
  or with a new caption; another template; an older `director_version`); records without it keep the old photo-day
  rule until their next run. `run_count` is for the inspector only: the
  lifetime cap of 4 is gone. The budget is `director_refreshes` and the
  lock `director_locks` (below), claimed with `claim_director_refresh`;
  caps in `generate_wrap_up/film_refresh_limits.json` (3 a memory, 12 a
  user, a day, on the user's local day from the app's UTC offset). Past a
  cap the open is code-only with the stored picks and logs
  `director_cap_reached`; a failed claim fails closed (code only, logged
  `director_budget_unavailable`; a dev rerun gets 503); at the memory cap
  the response carries
  `refresh_capped: true` (not stored) for the player's hint. A fresh route
  is routed again inside the run, after analysis and before picking
  (`runDirector(…, { reroute })`), so it no longer spends a second run.
- `content.sky` (#345, no schema change): Sky Story's pages on every draft
  with photos — per page its days, photo count, headline (null = the app
  shows the place or "Day N"), hero + up to 4 extra photo ids, the note's id
  and text, and a director's sky line; plus title, first name (signature),
  moment count and up to 60 mosaic photo ids. A page may repeat the
  previous page's days: a continuation page for a day with more Always
  photos than one page shows (#378). The mosaic is Auto photos plus Always
  photos without a page, topped up with Always photos below 12. The
  director's pages while they
  still fit the memory, else built by code. The app plays Sky Story whenever
  it's there. A film kept as a Sky Story keeps it, and "Rebuild film"
  rebuilds its pages too (no AI call); a film kept before Sky Story never
  gains it.
- **Film from the vibes** (#433, no schema change): `film_templates.json`
  (shared with the app's `FilmTemplate`) maps vibes to the played film;
  `content.film_style` names it and `content.film_report`
  (`{source: director|code, repairs[]}`) says how its section was made.
  `director.template`, `<film>_source` and `<film>_repairs` record the
  same for the run; `special_film` is gone from the plan tool (older
  records keep it). One call per memory after the analysis: Sky Story
  memories the plan call, Golden Vows / Neon Night memories their section
  call. A Golden Vows or Neon Night memory always gets its section —
  stored, healed, repaired, else built by code (`codeGoldenVows`,
  `codeNeonNight`) — also with the director off; Sky pages are still built
  for every memory as the app's safety net. Golden Vows gains the
  `romance` occasion. `filmPhotoIds` keeps the film to 60 photos (15+
  Always picks are exactly the film's). `DIRECTOR_VERSION` 3: older
  records re-run once, within the cap.
- **Film length** (#434, no schema change): `content.film_seconds` —
  `filmSeconds(photos)` from `wrap_up_limits.json` (30 s at
  `shortestFilmPhotos` 15 → 75 s at `longestFilmPhotos` 40, shared with
  `WrapUpLimits`) over the film's photos. The content is built to fit it
  (`film_length.ts`: Sky pages capped by length and told to the director
  as `sky_max_pages`; Neon Night chapters, moments, Plan/Note scenes and
  lines; Golden Vows pages by priority, every photo in the heart) and the
  app fits its timelines to it. Written for drafts and rebuilt kept
  films; a kept film without it plays its old pacing.
  `film_lengths.json` holds a 15/25/40-photo memory of each film for the
  app's length test (`write_film_lengths.ts` regenerates it).
- `content.golden_vows` (#346, no schema change): the Golden Vows wedding
  album, only when the director read the memory as a wedding, engagement,
  anniversary or date night and its `golden_vows` section (in `director`,
  with the photos' `orientations`) still fits. It holds the occasion line,
  names (memory title), dates, place, the packing card (up to 5 checked
  checklist items with their `suggestion_code`, else planned quests, else
  none), 2–6 heroes (photo, label, `taken_at`, note = caption or an exact
  excerpt of that day's note), 1–4 chapters of 3 photos with an A/B/C
  layout, a carousel of 6–12 unused photos (or none), up to 200 heart
  photos (#378: those without a hero, chapter or carousel slot, Always
  photos only to top up below 12), the moment count and the end line. Every
  Always photo is a hero, a chapter photo or on the carousel. No section = Sky Story plays.
  A film kept as Golden Vows rebuilds it while the section fits, else plays
  its Sky Story; no kept film gains one. The edge function reads
  `checklist_items` for this (service-role select grant).
- `content.neon_night` (#363, no schema change): the Neon Night party film,
  only when the director read the memory as a party, rave, club night,
  festival, concert or night out and its `neon_night` section (in
  `director`) still fits. It holds the title, start date, place, the plan
  rows (the user's quests with a time: HH:MM, title, done), 1–5 chapters
  (title, photos with `taken_at` — each chapter runs from its first photo
  to the next one's, so new photos join a chapter — the card's typed line as
  an exact excerpt of a note or null, 1–2 moments: split / burst / timeline
  with their photos and a split's place — no peak since #386: an older
  plan's peak plays as a split, burst or timeline, and a timeline is
  filled up to 6 with its chapter's unused photos). Since #390 the content
  merges neighbouring chapters until each has ≥ 8 photos (the first
  one's title, first note line; its first moment plus one timeline of the
  others'), gives each card its own `card_photo_ids` (up to 4, captioned
  first — never a moment's photo), plays a timeline only with ≥ 5 photos
  (else a split or burst), and keeps plan rows only when there are ≥ 3.
  Each chapter photo carries its trimmed `caption` (#387) for the zoom and
  timeline labels, the note scene (an exact
  excerpt, its number among the notes, when written, a background photo) or
  null, the director's headline or null, the first name, the totals and
  `heart_photo_ids` (#378: the Finale's heart, photos without a moment,
  Always photos only to top up below 12; absent in older content = every
  chapter photo). Every Always photo is in a moment or is the note scene's
  photo. Up to 200 photos (more are sampled evenly). The app sends
  `utc_offset_minutes` so the director reads photo times as local times.
  Kept films follow Golden Vows' rules.
- **The real story** (#398, no schema change): notes reach the director
  whole (up to 4000 characters, was 500), and photos and notes carry their
  **logical day** — recomputed from their times on the phone's clock with
  the journal's rule (`logical_day.ts`, a port of the app's), so after
  midnight stays on the evening's day even for rows saved with their
  calendar date. A memory over several days gets **one Neon Night chapter
  per logical day** (neighbouring days grouped past 5) — since #426 one
  per *part* of a day: `nnChapterStarts` also starts a chapter after a
  break of ≥ 2 h within a day when both sides keep ≥ 4 photos (longest
  breaks first, up to 5 chapters); the director sees these as
  `chapter_start` on its photos. Repair rebuilds a plan that folded days
  or parts, keeping the director's titles, moments and lines per part (an
  untitled part: its place, else its first photo's `HH:MM`), and those
  chapters never merge. In content a chapter's card and moments are dealt
  its shown photos in time order (card first), so no scene goes back in
  time; the app plays the excerpts on the moments' photos (#426). Each chapter carries
  `excerpts` (0–4 `{note_id, text, photo_id}` in the plan; in content
  `chapters[].excerpts: [{text, note_id, photo_id, source, score}]`, plus
  `days` and `rejected_excerpts` for the inspector): exact sentences or
  clauses of its notes, scored for detail (numbers, names, food, firsts,
  feelings) over generic summaries ("it was fun", "все устали"), which a
  specific line replaces; code fills up to 2. Each plays over its note's
  photo, else the chapter's photo nearest in time. `note` stays the card's
  line. Strict chronology: moments and their photos in time order, card
  photos are the chapter's earliest free ones. Drug references and
  profanity (EN/RU) never become a title, the headline, the note scene or
  a code-picked line. `director.director_version` (2): an older record
  re-runs once, within the 4-run cap. `journal_notes.legacy` is read so a
  legacy note's edit time never places it.
- **Chosen lines in Sky Story and Golden Vows** (#419, no schema
  change): `content.sky.pages[].excerpts: [{note_id, text}]` — on a page
  with a note, the best lines of its days' notes (`bestLines` in
  `excerpts.ts`: specific only, nothing sensitive, `SKY_LINES_PER_PAGE` ×
  the days' pages, in note order); the app flows them over the days'
  pages instead of the note's leading sentences, and empty means the note
  plays as before. Golden Vows: a hero without a caption or a director's
  excerpt gets its day's best line (`MAX_GV_HERO_LINE_CHARS` 90) in its
  `note`, from a note on that photo first, else its logical day's notes;
  never a line another hero shows. Since #422 a run of Sky pages for the
  same days shares their notes: each line goes on the page whose photos
  are nearest its note in time, best 2 a page, so `excerpts` can be on
  any page of the run. Sky Story groups photos and notes by logical day
  (`onLogicalDays`: a stored day moves at most one day back, onto the
  evening); an untimed photo keeps its stored day; a Neon day chapter
  keeps at most 2 moments (the rest become one timeline).
- **Healing a stored section** (#393, no schema change): when a photo is
  deleted or left out, or a note reworded, after the director ran, the
  `golden_vows` / `neon_night` section is fitted to the memory in code on
  open (no AI call) instead of being discarded — which used to switch the
  film to Sky Story for good, as the director only re-runs when photo days
  change. Neon Night: gone photos leave their moments (which retype), a
  chapter whose first photo is gone starts at its earliest remaining
  moment photo, an emptied chapter folds into the one before, the note
  scene loses a gone photo. Golden Vows: a gone hero is dropped, a gone
  chapter photo is replaced by an unused one that keeps time order, else
  the chapter goes. Lines whose note no longer says those words are
  dropped. Only a section that still breaks the rules falls back.

- **Neon Night dealt by code** (#444, no schema change): `dealChapter`
  fills `card_photo_ids` (4–6, or every photo of a chapter of ≤ 6 with
  `moments: []` — the app plays the card alone) and 1–2 moments typed by
  time spread (`momentFor`); `nnChaptersFor` is gone (length never
  merges chapters). `snapToNote` (excerpts.ts) snaps director lines to the
  note's words; `bringLinePhotos` puts each line's photo in a moment;
  `fallbackNoteMoment` fills the Note scene; a long headline is null.
  `DIRECTOR_VERSION` 4, and `directorIsStale` also when `photo_paths`
  misses a film photo (below the film's photo cap).

- **Neon Night pacing** (#448, no schema change): each moment carries
  `words: [{photo_id, text}]` (at most 3 — the only words it shows; older
  content without it shows every caption) and each chapter `card_zooms`
  (0–2; absent = 2). `note` is the chapter's best line. Timelines hold 6
  (`NN_TIMELINE_ROOM`). `film_lengths.json` gains an ADE-shaped case
  (`ade_fixture.ts`, `case: "ade"`). Since #450 that case plays the
  director's plan as it came back (`adeDirectorPlan`), and the app holds
  every Neon film to 75 s on its own timeline (`NnFit`) whatever the
  content says.

- **Neon Night: code cuts, the director picks** (#454, no schema change;
  replaces #444's director plan and the copy/snap/repair code of
  #382–#452): code builds the film (`neon_slots.ts`, `neon_film.ts`) —
  chapters by logical day and part, every scene's photos, the length
  trims — and lists candidates with stable ids for every slot (`note`,
  `chN.card`, `chN.mK`, `chN.title`, `headline`; up to 8 each, a card
  keeps one line of each note it owns). One `pick_neon_lines` call only
  picks ids; each id is shown with its slot's name (`ch2.card/n:…`) and
  holds only there. `free_title` lets the director write a title (≤ 22)
  or the headline (≤ 18, upbeat), checked for length, language, clock
  times, "Day N", drugs and banned words; it wins over its ids when it
  holds. Anything else takes the slot's top candidate; a title nothing
  fits is "День N" (a later part "День N · вечер"). No words twice in a
  film; the headline may share a name with a title ("Куко Unreal" under
  "На Куко Unreal"), never its whole words, and is never a first name
  alone. `director.neon_night` = `{picks_version: 2, picks}` (older plans
  aren't read) and `director.neon_slots` = per slot its candidates, the
  pick, what plays, `source` (director/code/none) and the reason — the
  Plan inspector shows them. `DIRECTOR_VERSION` 5: older records re-run
  once. `content.neon_night` keeps its shape. Real-data tests:
  `fixtures/ade_amsterdam.json` (exported by
  `tools/export_director_input.ts`) and the director's recorded picks
  (`tools/record_neon_picks.ts`), which also make `film_lengths.json`'s
  `ade` case; `ade_fixture.ts` is gone. Golden Vows follows the same
  pattern later.

- **Neon Night lines on their own photos** (#456, no schema change):
  `buildNeonSlots` gives each note one scene of its chapter (its photo's,
  else the largest share of a scene's photos within 90 min, then the
  nearest photo; the card on a tie or without a time) and lists its lines
  only there — a hard filter, not a score. `MAX_NN_CARD_NOTE_CHARS` 72.
  A moment's words always keep its best caption (`captionRank`: Always,
  then hero score), on top of `maxWords`; for length its line gives way
  to a shorter line of its note, else goes. `NnShape.quietMoments` (the
  last trim step): that many moments, the last chapter's first, show no
  note line. In the app `NnPhoto.captionHidden` keeps a quiet photo's
  caption known, so it never shows its time; NnFit adds steps 8–9 (a
  moment's line to its short clause, then gone) and never drops a
  moment's last caption; extra bars for the target stop at a bar per
  photo. `film_lengths.json` regenerated; the ADE length test loads the
  film's fonts and compares the player's loop with NnFit's measure.

- **Neon Night pacing** (#473, no schema change):
  `content.neon_night.note.after_chapter` (from 0; absent = before the
  Finale) places the Note scene so the film never plays 3 scenes of one
  kind in a row (`neon_variety.ts`: `nnSceneKinds`, `nnNoteAfter` — from
  the note's own chapter on, fewest repeats, the latest on a tie). When
  that's not enough, `nnChapterToVary` picks card-alone chapters of 3–4
  photos for `varyChapter` (neon_slots.ts: a card of the first n − 2 and a
  moment of the last 2); decided on the full shape, kept through the
  length trims. The app maps the index onto the chapters that still play
  and fills each card's time with zooms (`NnCardTiming.fillZooms`;
  `NnChapterCardSpec.zoomTiles`), never making it longer, so the server's
  length estimate is unchanged.

- **Golden Vows: code cuts, the director picks** (#458, no schema
  change; replaces #346's `emit_golden_vows` section and the repair /
  heal / ensure code of #382–#433): `gv_skeleton.ts` cuts the album
  (chapters by logical day and part, never dropped; main pages; prints;
  carousel; the occasion with the word that set it), `gv_slots.ts` lists
  candidates per slot (`occasion`, `mainK.label`, `mainK.note` — fixed to
  a caption —, `chN.title`, `carousel.title`, `finale`), `gv_film.ts`
  builds `content.golden_vows` (same shape) and trims it past 75 s (a
  short album's "for the target" trims were removed in #460).
  Shared with Neon in `film_slots.ts`: ids, lines, names, a note's scene,
  picks, the chooser, day titles. One `pick_golden_vows_lines` call;
  `director.golden_vows = {picks_version: 2, picks}` (older sections
  aren't read), plus `gv_slots`, `gv_trims`, `gv_shown`, `gv_unlisted`
  and `gv_trigger` (the inspector). On open the picks are re-applied by id
  to the album cut from the memory now; a photo summary that set the
  occasion comes back from `gv_trigger`. `DIRECTOR_VERSION` 6. In the app
  `GvFit` holds the album to 75 s on its own timeline (second pages of
  prints since #460, carousel, packing, main pages, then
  `chapterDwellScale`). `tools/record_gv_picks.ts`
  records a real answer for an exported memory.

- **Golden Vows in time order** (#460, no schema change):
  `content.golden_vows.heroes[].order` and `chapters[].pages: [{photo_ids,
  layout, order, note}]` (1–2 pages, up to 6 prints in all; `photo_ids`
  keeps every print, `layout` the first page's; `note` the user's line in
  place of the eyebrow, or null) give every page's place in the play
  order, 0…N-1 after trims; older content has neither and plays main
  pages first. Layout `B2` is a page of 2 prints. `gv_skeleton.ts`: one
  main page per `GV_PHOTOS_PER_MAIN` (7) photos within 2–6, ranked by the
  notes anchored to a photo (`noteAnchors`: its own photo counts 2, a
  photo within 90 min 1); a 2-photo day is its page alone; prints spread
  over the chapter even when it has more Always picks than room; builds
  `sequence`. `gv_slots.ts`: `gvNoteHomes` places each note on one page,
  `{main}` or `{chapter, page}`; slots `chN.pK.note` (kind `note`) list a
  page of prints' own lines, a second page or a chapter's only page also
  the chapter's other lines (`MAX_GV_PAGE_LINE_CHARS` 72); labels from
  captions or that page's note phrases; `gvWordGuard` checks the
  director's free text (names as written, no first name or
  description-only word). `gv_film.ts`: `gvLimitSeconds` = min(75 s, 4 s ×
  film photos); for it only second pages without a line, the carousel,
  the packing card and main pages without a note go; notes are trimmed
  and pages with words dropped only past 75 s (as `GvFit` in the app,
  `GvFit.limitFor`). A page's estimate covers its title and line reading
  time. `DIRECTOR_VERSION` 7. Real-data tests:
  `fixtures/budapest_birthday.json` (`budapest_birthday.ts`,
  `gv_budapest.test.ts`).

- **Limits** (#432, no schema change): `generate_wrap_up/wrap_up_limits.json`
  (minPhotos 15, maxFilmPhotos 60, minNotes 1, maxNoteLines 12, maxVibes 3)
  is shared with the app's `WrapUpLimits` (a Dart test checks they agree).
  An unkept draft below the minimum gets `422 not_eligible` before any AI
  call; kept films are returned as stored. Only photos in the film count
  (`use_in_wrap_up` true, #596); the 422 also returns `hidden`, the
  "Don't show" count.

- **Times where they happened** (#461): `photos.utc_offset_minutes
  smallint?` + `utc_offset_source` (`exif` | `device`) — the offset where
  the photo was taken, from EXIF `OffsetTimeOriginal` (`taken_at` is then
  the real instant), else the phone's for a photo taken within 10 minutes
  of the upload; null = unknown. `journal_notes.utc_offset_minutes
  smallint?` — the phone's when written (kept on edit by the update
  trigger). `trips.time_zone text?` — the memory's IANA zone, resolved by
  `generate_wrap_up` (`time_zones.ts`: GPS majority via
  `@photostructure/tz-lookup`, else `country_code`, else a tz city or
  country name in `destination` — EN/RU, `time_zones.json` from tzdb's
  zone.tab; a country whose zones differ is "unresolved") and written
  once (service-role column grant); also in `trip_card_view`. No backfill:
  on every open each photo takes its own offset, else its GPS zone's,
  else the memory zone's at that instant (Intl, so DST is right), else the
  app's `utc_offset_minutes` (now only the last resort); a note its own,
  else the nearest known photo's within 3 h, else the zone's.
  `content.local_times` = `{zone, zone_source, zone_detail, photos: {id:
  minutes}, notes: {id: minutes}, photo_sources, note_sources}` — the app
  plays a film's times on it (`FilmClock`); a kept film without it keeps
  the phone's clock until rebuilt. `content.neon_night.note.note_id` names
  the Note scene's note. `DIRECTOR_VERSION` 8.

- **Sky Story: code cuts, the director picks** (#463, no schema change;
  replaces #345's director pages, `film_plan.ts`, the classic plan call
  and the 4-AI-lines call): `sky_skeleton.ts` cuts the pages (logical
  days, `groupDaysEvenly` past 5, parts at 2 h breaks, `skyLimitSeconds`
  = min(75 s, 4 s × film photos)), `sky_slots.ts` lists candidates per
  slot (`pK.line1`/`line2` on a single-day page, one line slot per day on
  a grouped page, `pK.sky_line` only on a page without one, `pK.headline`;
  notes placed by `skyNoteHomes`, a note written after the trip on its
  saved `day_date`), `sky_film.ts` builds `content.sky` (same shape;
  `excerpts` are the page's lines) and trims it (box: `SKY_CARD_CHARS` 80,
  `SKY_SKY_CHARS` 90; past 75 s a split day fewer first). Its length
  estimate mirrors `SkyStoryTimeline` (a page stretches for the target,
  never below its reference). Shared helpers moved to `film_slots.ts`
  (`notePhrases`, `wordGuard`, `photoRank`, `noteAnchors`, `spreadPicks`)
  and `banned_phrases.ts`. One `pick_sky_lines` call for a Sky memory;
  `director.sky = {picks_version: 2, picks}` (`sky_story` of older
  records isn't read), plus `sky_slots`, `sky_trims`, `sky_shown`,
  `sky_unlisted`; `plan` is no longer written. `code_lines.ts` writes the
  classic film's `ai_fields` from the notes; `ai_input_hash` and
  `ai_generation_count` are no longer written (dropped in #395). A film kept
  as Sky Story rebuilds with its stored picks. `DIRECTOR_VERSION` 9.
  Real-data tests: ADE and Budapest forced to Sky (`sky_real.test.ts`,
  `film_lengths.json` cases `ade_sky`/`budapest_sky`, played on the real
  fonts by the app); `tools/record_sky_picks.ts` records a real answer.

- **The Journal day is the truth** (#468): `tripLogicalDays` returns each
  photo's and note's `day_date` (computed only when it's missing); times
  only order within a day. `isBackfilled` (film_slots.ts): a non-legacy
  note whose local time is before its day − 24 h or from its day + 48 h —
  its time is ignored and it's placed by content (`contentScene` /
  `contentPhoto` over the photos' `summary` from `photo_analysis`,
  caption and place). `noteAboutDay`: a note written during
  the trip that says "вчера/yesterday" belongs to the day before (as
  #454); a backfilled one never moves. `filmPhotoIds` adds each Journal
  day's best photo when the cap left the day out. Sky homes a note on a
  day without film photos on the nearest page of its day group
  (`nearestDayChapter`); Neon puts such a note's lines first in the Note
  slot. `DIRECTOR_VERSION` 10. Real-data test:
  `fixtures/arabic_retreat.json` (`arabic_retreat.test.ts`);
  `tools/diagnose_days.ts` prints each note's day and page.
- **Readable clauses, matching headlines** (#469, no schema change):
  `runOnPieces` (excerpts.ts) cuts a run-on longer than `RUN_ON_CHARS`
  (72) before a clause word, never inside or after a number
  (`isBareNumber`); `BREAKS` never splits "1/2"; `clausesOf` never cuts
  after a number and keeps a merged label's colon; `sentencesOf` also
  splits at a bullet; `endsOnNumber` and `isNameOnly` keep such pieces off
  every line list. Sky: `photoWords` / `matchesPhotos` (film_slots.ts)
  check a note's headline candidates and the director's free headline
  against the page's photos (`SkySlot.seen`, not sent to the director;
  no check when the photos show no words or another script); a grouped
  page's headline candidates come from its hero's day; a name-alone note
  is a headline candidate (score 35); every note keeps its best line on
  its slot's list. `withoutConnector` strips a leading connector from
  every line; `isMeasurement` (a 1–2-word "Label:", "×", or reference
  units: square meters, sq ft, tons, billion…) puts a line in the generic
  tier; FEELINGS gains impressions (surreal, breathtaking, beautiful…);
  list or firm-like note names score below captions and places. Sky's
  length step tries a line's shorter candidates best first and keeps the
  first that fits 75 s (another note of its slot when its own has none).
  `DIRECTOR_VERSION` 11.
- **Wall-clock photo times** (#468, migration
  `20261125201111_journal_day_truth_wall_clock_note_time`): an older
  gallery photo without an EXIF offset uploads its wall clock as
  `taken_at` (fields in UTC) with `utc_offset_source = 'wall'` — never a
  naive time read in the phone's zone. `generate_wrap_up` resolves its
  zone (GPS, else the memory's place, else the phone's offset) and writes
  back the real instant, the offset and source `gps` / `place` / `phone`
  (service-role column grant). `journal_notes`: the update trigger keeps
  `taken_at` / `utc_offset_minutes` unless `set_journal_note_time(p_note_id,
  p_taken_at, p_utc_offset_minutes)` (security invoker, owner via RLS)
  sets them — only on the note's own day (or before 08:00 the next) — the
  Journal's "Edit time"; then it's a real time for the films.
- **Photo Edit time** (#483, migration `20261203174925_photo_edit_time`):
  `set_photo_time(p_photo_id, p_taken_at, p_utc_offset_minutes)` (security
  invoker, owner via RLS) sets a photo's `taken_at` / `utc_offset_minutes`
  only on its own `day_date` (or before 08:00 the next) and marks
  `utc_offset_source = 'user'` (new allowed value) — a known offset the
  films never re-resolve. Whether a photo is "added later" is derived in
  the app (its local time vs `day_date`), never stored.
- **Template routing: facts over vibes** (#507, no schema change):
  `routeFilm` (film_template.ts) picks the film, first match wins: the
  vibe rules of `film_templates.json` (Romantic → golden_vows, Nightlife
  → neon_night, Hiking & camping → field_notes), then winter → First
  Snow behind `winter.enabled` (on since #508): ≥ `snowShare`
  (0.3) of the described film photos whose `photo_analysis.summary`
  (the director's AI analysis, English) names snow or ice (`snowWords`;
  "ice cream" isn't), or more than half the located photos (`lat`, else
  `trips.place_lat`) in their hemisphere's winter months with most at
  |lat| ≥ 40 **and** ≥ `seasonSnowShare` (0.1) snow photos; snow is read
  only when ≥ `describedShare` (0.5) of the photos have a summary; else
  sky_story. The reason lists the matched words. `content.film_route =
  {version, template, reason, vibes}`: written on every draft, reused by
  `filmRouteFor` while `version` = `routingVersion` (2) and the vibes
  match, so a draft keeps the film it was first built as; no stored v2
  route = routed again once. The director gets the route
  (`runDirector(…, route)`, `director.route`), and a record whose
  `template` isn't the route's runs again (`directorIsStale`, within the
  day's budget, #596). Kept films keep theirs (`keptTemplateOf`: `film_style`, else
  their section; a dev re-run picks for it). `themeTemplate` keeps
  Adventure / Road trip / Wildlife Sky Stories on outdoor lines. The app
  never routes (#628): its "Film style" labels ask `generate_wrap_up`
  with `route_preview: [vibes]` (`WrapUpRepository.previewFilm`), which
  answers `{route_preview: {template, reason}}` by the same rules, writing
  nothing and calling no AI: a kept film's `keptTemplateOf`; a draft's
  stored route while its vibes match (`keptRouteFor`, without loading the
  photos); else `routeFilm` over the memory's data with those vibes. It
  answers under the film minimum too.
- **Field Notes content** (#495, no schema change): a Field Notes memory
  (routed by `routeFilm`: Hiking & camping since #507; Adventure, Road
  trip, Wildlife before) gets
  `content.field_notes` and `content.film_style = "field_notes"`; the app
  plays it since #494 (`content.sky`, built with code's words, stays its
  safety net). `fn_skeleton.ts` cuts the scenes (a port of the design's
  `planFilm`: Journal-day groups, `groupDaysEvenly` past 5; route / camp
  from `place_text`, else the picked place within 50 km of the photos'
  GPS — `gather.ts` now reads `trips.place_lat/lng` — distinct places
  10 km apart; the lake hero from `photo_analysis.summary`),
  `fn_slots.ts` lists candidates per slot (`note`, `chN.line`,
  `cfN.line`, `dK.title`, `chN.title`, on `film_slots.ts`), `fn_film.ts`
  builds the content and trims it. `content.field_notes` = `{fn_version:
  1, source, bpm: 96, title, first_name, language, start_date, end_date,
  variant: route|camp, cover_photo_id, counts {days, photos, notes,
  places}, groups [{first_day, last_day, days, place, lat, lng}], quests
  [{text, time, done, day}], scenes [{type, group, photo_ids, tod, beats,
  title?, line? {text, note_id}, must?}], finale_photo_ids, seconds,
  photo_scores {photo_id: hero_score}}` (`photo_scores` since #494: the
  player's photo quality, (score − 1) / 4 — a photo without one is 3).
  Since #494 `counts.places` is `placesOf` (fn_skeleton.ts): the
  distinct places over every photo — its `place_text`, else its GPS (the
  picked place within `FN_PICKED_PLACE_KM`, else clusters of
  `FN_SAME_PLACE_KM`), the picked place alone when no photo has either;
  the groups' stops stay the route map's. `quests` are timed ones by day
  and time, then untimed in the user's order, each with its `day` number
  (the app orders them the same way, `fnPlanOrder`).
  One `pick_field_notes_lines` call; `director.field_notes =
  {picks_version: 2, picks}`, re-applied by id on every open, plus
  `fn_slots`, `fn_trims`, `fn_shown {scenes, photos}`, `fn_unlisted`,
  `fn_variant {variant, reason}` and `fn_checks [{rule, ok, note?}]` for
  the Plan inspector. A film kept as Field Notes rebuilds with its stored
  picks; no kept film gains one. `DIRECTOR_VERSION` 12.
  `tools/record_field_notes_picks.ts` records a real answer (`--dry`
  prints code's cut without a call).
- **Field Notes coverage** (#500, no schema change): `fn_skeleton.ts`
  plays a clothesline for a day spread over its hours (`isSpread`:
  `FN_SPREAD_PHOTOS` 4 over `FN_SPREAD_HOURS` 2), groups a day's loose
  single photos into strips and boards by day, holds heroes to
  `FN_MAX_SINGLES_IN_A_ROW` 2, and keeps a hero without a caption on a
  day with notes. A hero or lake hero without a caption may carry a line:
  slot `hK.line` (`FN_HERO_LINE_CHARS` 64), and its scene a `line` in
  `content.field_notes.scenes` (the app writes it where a caption goes).
  `fn_film.ts` trims never below `fnMustShow` (every photo under
  `FN_ALL_SHOWN_BELOW` 30, else `FN_MIN_SHOWN` 70 %) — a trimmed scene's
  photos fold into a strip, board or the roll — and never a day's only
  line; repeats move, change kind or split before they merge; neighbours
  never share a photo. New checks: singles in a row, neighbours, coverage,
  a line per day. `DIRECTOR_VERSION` unchanged: stored picks re-apply by
  id, new slots take code's top candidate.
- **Variety first** (#503, no schema change): `scene_variety.ts`
  (`pickVaried`; the app's `SceneVariety`) picks, among the scene types a
  group of photos fits, the one the film has used least (the template's
  preference on a tie, never the one before while another fits). Used by
  `fn_skeleton.ts` (a day of 4–6 lone spread photos: chapter / specimen /
  filmstrip; hours, loose photos, lake / hero), `momentFor` (burst /
  split, `NnVariety`), `gv_skeleton.ts` (`chapterLayoutFits`: A / B / C)
  and `skyLayouts` (sky_film.ts, as `SkyPageLayout.forPages`); Last
  Round's `cardKinds` and `LrVariety` in the app. `director.scene_variety`:
  per scene of the played film, which types fitted and why
  (`fnVariety`, `nnVariety`, `gvVariety`; Plan inspector). Field Notes:
  a hero's line only from a note on its photo or written within
  `SCENE_NEAR_MINUTES` of it (`noteBelongsToPhoto`), and never one naming
  another part of the day (`lineFitsHour`) — the line goes, the hero
  stays: the cut and the trims are decided as before the rule
  (`fnNoteScenes(…, strict = false)`, `heldLine`). Titles in every film pass
  `notAName` (`hasVerb` now knows common irregular pasts outside a
  title-case name; `isInterjection`). `DIRECTOR_VERSION` unchanged: stored
  picks re-apply by id.

- **Words that read as sentences** (#505, no schema change):
  `isCleanClause` (excerpts.ts) — a line opens its sentence
  (`Line.opens`, from `linesOf`), with a capital or its subject
  (`SUBJECT_OPENER`), and ends on neither a connector nor a bare number;
  `fn_slots.ts` and `sky_slots.ts` list only such lines. `sentencesOf`
  also splits "word.Next". Sky: one note's lines in their order, never two
  of one sentence on a page; a free headline must pass `notAName`; a
  rejected free word shows in the slot's reason. `sky_film.ts` trims
  toward `filmSecondsOf` after the box fit (a shorter clause, else a
  second line; undone when it doesn't shorten the film; stops at a line a
  page): trims say "toward the target". Field Notes day titles fall back
  to the group's place, then the memory's name (fresh words first, else
  "again"), noted in the slot's reason ("no usable title: …").
  `DIRECTOR_VERSION` unchanged. Tests: `thorofare_words.test.ts` on
  `thorofareWords()` (made-up words in Thorofare's shape).
- **First Snow content** (#508, no schema change): a memory routed to
  `first_snow` (#507) gets `content.first_snow` and `film_style =
  "first_snow"` while `winter.enabled` is on (on since the player
  shipped; off, `playedOf` plays Sky Story; a film kept as First Snow
  rebuilds as one, no kept film gains one). The app plays it
  (`WrapUpFirstSnow`, `FirstSnowCanvas`) before Sky Story, its
  safety net. `fs_skeleton.ts` cuts the
  film (a port of `engine.js`' `plan`: groupings, moments, candidates,
  reveals, coverage, trims; places from `placesOf` — 2+ = footprints),
  `fs_slots.ts` lists candidates (`note`, `sK.line`, `chN.title`),
  `fs_film.ts` tries each grouping, long and short, scores them and
  stretches a short film; `first_snow.json` holds bpm 92, 75 s, 55.5 s (+ `varietyRescueSeconds` 2.1)
  up to 20 photos, ×1.35. `content.first_snow` = `{fs_version: 1,
  source, bpm, title, first_name, language, start_date, end_date,
  variant: footprints|snowfall, multi_day, counts, chapters [{first_day,
  last_day, part, title}], quests, scenes [{type, chapter, beats,
  photo_ids, line?, places?, tod?, frozen_idx?, counter?, montage?}],
  finale_photo_ids, photo_scores, seconds}`. One
  `pick_first_snow_lines` call; `director.first_snow = {picks_version:
  2, picks}`, plus `fs_slots`, `fs_trims`, `fs_shown`, `fs_unlisted`,
  `fs_variant`, `fs_checks`, `fs_reveals`, `fs_runs`, `scene_variety`
  and `fs_fallback` (`{quests_removed, plan_dropped,
  photos_below_coverage}` when no cut
  fit the limit, else null; the coverage check's note then reads
  "Coverage below rule: N/M, film too long").
  `DIRECTOR_VERSION` 13. Tests: `fs_film.test.ts` on the spec's
  examples (`fs_fixtures.ts`: birthday, ski week, Norway, 15 photos over
  5 days) and 200 random winter memories;
  `tools/record_first_snow_picks.ts` (`--dry`). `fs_examples.ts`
  builds the spec's examples at their own bpm for the app's preview and
  length tests (`write_fs_examples.ts` writes `fs_examples.json` and the
  app's `fs_examples_data.dart`; a Dart test checks they agree).
- **First Snow after Lapland** (#512, no schema change): the `note`
  slot (`buildFsNoteSlot`) lists whole sentences and whole notes only,
  up to `fsNoteRoom` (`FS_NOTE_CHARS` 96, `FS_NOTE_CHARS_CYRILLIC` 82 —
  measured on the bundled hand font). `cutFsFilm` ends with
  `fitFsCaps`: every photo scene within `FS_CAP` (join a neighbour with
  room, re-type, merge with a neighbour single, else split; for 30+
  photos a scene below its minimum may go to the finale while coverage
  holds), choosing what adds the fewest beats. Under
  `FS_ALL_SHOWN_BELOW` photos: types that hold the whole moment first, a
  stranded single rebalances with the reveal before it, and two lone
  evening photos within `FS_EVENING_GAP` (120 min) are one moment that
  the budget never merges (`pairLoneEvenings`); a lone evening photo
  joins its evening neighbour after the merge (`joinLoneEvenings`).
  `notAName` (film_slots.ts) also rejects a phrase ending on a linking
  word (`endsOnLink`, `TRAILING_LINKS`) or, outside a title-case name, a
  present-tense verb (`EN_PRESENT`); `notePhrases` stops at "until",
  "while", "when"…. The app's Sky Story joins a page's chosen lines with
  a line break (`flowSkyNotes`; `wrapWords` starts a new line there).
  `fs_fixtures.ts` gains `lapland()` (the real memory's shape, made-up
  words). `DIRECTOR_VERSION` unchanged: stored picks re-apply by id; a
  stored note pick that was a clause falls back to code's top candidate.

- **Sunkissed content** (#551, no schema change): a memory routed to
  `sunkissed` (`warm` in `film_templates.json`, `routingVersion` 3) gets
  `content.sunkissed` and `film_style = "sunkissed"` while `warm.enabled` is
  on (off: it plays Sky Story). `sk_skeleton.ts` cuts the film, `sk_film.ts`
  words it, with no director call: `content.sunkissed` = `{sk_version: 1,
  source: "code", bpm: 100, title, language, dates, start_date, end_date,
  quests, note {note_id, text}?, scenes [{type, photo_ids, carry_in, beats,
  balloon, balloon_carry, transition_in, day, hours, seconds}], photos {id:
  {caption, place, hour, orientation}}, counts, seconds}`. `director` gains
  `sunkissed_source`, `sunkissed_repairs`, `sk_checks`, `sk_features`,
  `sk_shown`, `sk_seconds`. `DIRECTOR_VERSION` 15. The app parses it
  (`parseWrapUpSunkissed`) and plays it (PR 5, `warm.enabled` on). Tests:
  `sk_film.test.ts`; `sk_examples.json` holds the server's cut of the four
  reference films for the app's tests (`write_sk_examples.ts`).
- **First Snow's adaptive tempo** (#557, no schema change):
  `first_snow.json` gains `tempos` [86, 88, 90, 92] (`bpm` 86, the
  first) and `trackBpm` 92. `firstSnowFilm` cuts the film at each tempo in
  turn and keeps the first whose rule checks all pass with no last resort
  (else 92's, as before); `content.first_snow.bpm` is the tempo chosen,
  which the app plays (`FsBeat(story.bpm)`) with the track at bpm / 92
  (`FilmMusic.speed`). The result's `tempos` (`[{bpm, ok, why}]`) is
  written to `director.fs_tempos` and the film report. Given
  `options.bpm` (the spec's examples), that tempo alone.
  `randomWarmMemory` (sk_fixtures.ts) is Sunkissed's 200-memory test.
- **Sunkissed after the Oman phone test** (#557, no schema change;
  `sk_version` stays 1): `sunkissed.json` bpm 86 (+ `maxNotePages` 2,
  `notePageGap` 3, `lineChars` 56). Each scene in `content.sunkissed.scenes`
  gains `note {note_id, text}?` (a note page's own line; up to two pages)
  and `line {note_id, text}?` (a photo scene's line, `skSceneLines` in
  `sk_film.ts`: a note's clean line of its photos' Journal days); the
  top-level `note` stays the first page's for older builds.
  `content.sunkissed.checks` and `features` carry the cut's rule checks
  for the Plan inspector, so it never reads a stale director record.
  `sk_skeleton.ts`: repeats only add day / route pages
  (`SK_REPEATABLE`), a second note page goes 3+ scenes from the first,
  water and night take at most their range's 4 and 3 photos (they took
  every water / evening photo), and from 30 photos a repeated day page
  takes no carried photo. `tools/sk_report.ts` prints each reference
  film's and Oman's length, coverage and note lines.

- **Sunkissed: chapter openers, the director picks** (#559, no schema
  change; `sk_version` stays 1): `sk_slots.ts` lists candidates per slot —
  `sN.title`, `sN.line1`, `sN.line2` on each day / route page (from the
  notes of its fresh photos' Journal days; titles from
  `headlineCandidates`, lines from `noteLineCandidates`, both now shared
  with `sky_slots.ts`), `sN.capK` per hero / pair photo, `note` / `note2`
  — each only with texts that read within their time on screen
  (`sunkissed.json`: `openerAt`, `transitionSeconds`, `dayLineChars` 44,
  `captionChars` 44). `resolveSkSlots` (note pages, titles, lines, then
  captions; no words twice). One `pick_sunkissed_lines` call, ids only:
  `director.sunkissed = {picks_version: 2, picks}`, re-applied by id on
  every open (`currentSunkissed`), plus `sk_slots` and `sk_note_words`;
  `sunkissed_source` is `director` or `code`. Each scene of
  `content.sunkissed.scenes` gains `days` (its Journal day numbers),
  `title {text, note_id|null}?`, `lines [{note_id, text}]` and `captions
  {photo_id: {text, note_id|null}}`; `content.sunkissed.source` is
  `director` or `code`. Day and route pages no longer take a scene `line`
  (their opener's lines replace it). `DIRECTOR_VERSION` 16. The app parses
  them (`WrapUpSkScene.days/title/lines/captions`, `WrapUpSunkissed.wordsBy`)
  and draws the opener (`skOpener`). Every picked word (title, lines,
  captions, note pages, scene line) carries `by: "director" | "code"`,
  which the app keeps per scene (`WrapUpSkScene.wordsBy`: `title`,
  `line0`, `line1`, `note`, `line`, `cap:<photo id>`) for the inspector. A
  `sN.line1` slot also lists lines of up to 56 characters
  (`soleLineChars`) readable from `soleLineAt` (0.6 s), marked
  `sole_line` for the director; picking one leaves `sN.line2` empty.

- **Sunkissed follows the trip** (#562, no schema change; `sk_version`
  stays 1): `cutSunkissed` splits the photos into chapters as Sky Story
  (`groupDaysEvenly`, `MAX_SKY_PAGES`, parts at `SKY_PART_BREAK_MINUTES`),
  plans each chapter's scenes (`planChapters`: its day page first, water /
  night where their photos are, a feature for every chapter but the last,
  drops by `DROP_ORDER` for 75 s) and keeps the first split whose checks
  pass, else fewer chapters. Its input takes `notePages [{beats, day}]`
  (was `noteReadBeats`), so a note page plays in its note's chapter.
  `content.sunkissed.chapters [{days, part}]` and each scene's `chapter`
  (null for the opening, quest list, finale and ending) are new; the app
  ignores them. New checks: chapters in day order, one day page per
  chapter, every scene (carries too) from its chapter's days; "half the
  cuts carried" leaves out the cuts into a later chapter's day page.
  `opensOnBackReference` (excerpts.ts) keeps lines that open on a
  back-pointing pronoun off Sunkissed's lists (`noteLineCandidates(…,
  standAlone)`). `DIRECTOR_VERSION` 17.
- **Films follow the trip** (#561, no schema change): `film_slots.ts`
  `stretchOf` (before 12 morning, 12–17 afternoon, from 17 or before 05
  evening), `stretchOfPhotos`, `partStretches`; `dayTitleFor` labels
  every part ("Day 1 · morning", ordinals for a repeat; "night" is
  gone). Content: `content.sky.pages[].part`, `content.first_snow.
  chapters[].stretch`, `content.sunkissed.chapters[].stretch` and each
  day / route scene's `part` (`morning` | `afternoon` | `evening` | null);
  the app reads them as `FilmDayPart`. Neon Night: `dealChapter` deals a
  card of ≤ 4 and moments of `momentSizes` (alternating 5–6 / 3–4) up to
  `keep` photos; `MAX_NN_SAME_IN_A_ROW` 1; `nnNoteAfter` is the note's
  own chapter; the length step `merged` goes last (as `NnFit` step 9).
  `repeatsTitle` matches a 3+ word title anywhere in a line. The app's
  `onceACaption` (film_captions.dart) keeps each caption once per scene.
  The contract counts a scene's `shown` photos (≥ 15 % wide, ≥ 1 s) and
  no day-page exemption for variety.
- **Shown and featured, split-alone days, place titles** (#564, no
  schema change): the contract's CScene has `shown` (≥ 5 % wide; the
  coverage rule) and `featured` (≥ 15 % for ≥ 1 s; min(n, 20)); the
  mosaic and heart count as shown through `tilesShow` (122 and 137
  tiles). `content.neon_night.chapters[]` gains `no_card: true` (a
  2-photo chapter played as a split alone; the app's
  `NnChapter.hasCard`, the timeline skips its card, `nnFilmBeats` counts
  0 card beats) and `day_label` (a title that fell back to its place:
  the day label the card shows above it; `placeTitlesFor`, `nameInTitle`
  in film_slots.ts, also used by Golden Vows). `buildNeonSkeleton` takes
  `joined` chapter starts (`nnJoinsToTry`, neon_variety.ts): a 2-photo
  day that can't vary joins a neighbouring day's chapter; each
  skeleton chapter keeps its `start`. The length step `merged` merges one
  pair of moments per step (as `NnFit` step 9). The app plays every
  moment a chapter was dealt (was the first 2).
- **Film contract** (#561, tests only): `film_contract.ts` maps each
  template's content to chapters and scenes and checks the shared rules;
  `film_contract_fixtures.ts` (Oman, named memories, `randomMemories`;
  `randomWinterMemory` moved to `fs_fixtures.ts`), `film_contract.test.ts`
  (per template, with its known failures) and
  `tools/film_contract_report.ts`. `tools/sk_storyboard.ts` prints Oman's
  Sunkissed storyboard.

### `photo_analysis` (#328)
`photo_id PK/FK photos cascade, trip_id FK cascade, storage_path (the file
analysed — a new path means re-analyse), summary (≤12 words, visible only),
setting, people (0/1/2/small_group/crowd — a count, never identities),
energy, quality, orientation, hero_score 1–5, dup_group?, model,
analysed_at`. Cache of the director's vision call; owner select only,
service-role writes.

### `director_refreshes` / `director_locks` (#596)
`director_refreshes`: `id PK, trip_id FK trips cascade, user_id FK
auth.users cascade, day date (the user's local day), created_at,
refunded_at` (#622: set when a failed run gave it back), one row per
claimed AI refresh of a draft; only rows with no `refunded_at` count. Owner select only (`user_id =
auth.uid()`), service-role writes. `director_locks`: `trip_id PK/FK trips
cascade, locked_until`, one row while a director run is under way; no
client access. `claim_director_refresh(trip, user, day, memory_cap,
user_cap, counted, lock_seconds)` takes the lock (or one past its
`locked_until`) and, when counted, checks both caps and records the
refresh: `ok` | `locked` | `memory_cap` | `user_cap`.
`release_director_lock(trip)` frees it. `refund_director_refresh(trip,
user, day, refund_cap)` (#622) marks that memory's newest counted refresh
for that user and day as given back (`director_refreshes.refunded_at`)
when the run failed, unless the memory already had `refund_cap` (3)
refunds that day; it says whether it did. Refunded rows don't count
toward either cap; the lock is untouched. All three execute for the
service role only. Rules: `docs/film-refresh-rules.md`.

### Film passes (#600)
Rules: `docs/pricing-model.md`; screens: `docs/design/film-passes/`.
Migration `20261220120000_film_passes`. The free plan's caps are gone:
no 3-memory (TRV01) or 40-photo (TRV02) trigger; only the 2,000-photo
ceiling (TRV03) stays.

- **`film_unlocks`**: `trip_id PK/FK trips cascade, user_id FK profiles
  cascade, unlocked_by ('first' | 'pass' | 'pro' | 'legacy'), created_at`.
  A row = the memory's film is full, forever (Pro ending never removes
  one). Owner select; no client writes. Every memory that existed at the
  migration is `legacy`. A memory created while Pro is active gets `pro`
  (trigger `trips_record_pro_unlock`).
- **`film_pass_ledger`**: `id, user_id FK profiles cascade, delta (≠ 0),
  reason ('purchase' | 'spend' | 'refund' | 'refund_reversed' | 'grant'),
  product_id, store, trip_id (no FK: history survives a deleted memory),
  source_key unique, created_at`. Balance = `sum(delta)` (may go negative
  after a refund of spent passes; unlocks stay). Append-only: no update or
  delete grant, and an update trigger refuses. `source_key` makes every
  write idempotent: `purchase:<STORE>:<transaction>`, `refund:…`,
  `refund_reversed:…`, `spend:<trip_id>` (one spend per memory, ever).
  Owner select; written only by the functions below.
- **`entitlements`** (Pro, #137) gains `first_film_trip_id` (no FK: stays
  set when that memory is deleted), `first_film_at` (not null = the first
  free film is used), `pro_ended_at` (when Pro last ended; kept as history
  after a resubscribe, and not read by the app since #608), `last_event_at` (the newest
  RevenueCat event applied). Accounts with a memory at the migration have
  their first film used. Grants: owner select (`authenticated`); the
  service role selects, inserts and updates (`sync_entitlement` reads the
  row back; select was missing until #606).
- **`revenuecat_events`**: `id PK (RevenueCat event id), type,
  app_user_id, received_at`: deliveries already handled. Service role only
  (select, insert, and update of `app_user_id`: Delete account sets it to
  null and keeps the row, #656; an event for a deleted account is recorded
  without its id, #683). It has no foreign key to the user, so it
  is the one user table that doesn't cascade.

RPCs (app, `authenticated`; each checks the memory is the caller's, else
42501):
- `film_access(trip)` → `{access: 'full' | 'preview', unlocked_by,
  passes, pro_active}`; full = an unlock row or Pro active.
- `start_film(trip)`: the player calls it when a film starts playing.
  Needs a built film (`wrap_ups.content`), else TRV06, so a dimmed Film
  button never counts. Already unlocked → nothing; Pro → records `pro`;
  first free film unused → grants it to this memory (once per account,
  never again); else the film is a preview.
- `unlock_film(trip)`: atomic, under a per-user advisory lock. Already
  unlocked → returned as is (no second spend); Pro → `pro`; else one pass
  spent and `pass` recorded in the same transaction, or TRV05 (no pass)
  with nothing changed. TRV06 without a film.
- `film_plan()` → `{passes, pro_active, pro_expires_at, pro_ended_at,
  first_film_used}` for the Profile card.

Service role only: `credit_film_passes(user, passes, product, store,
transaction)` and `refund_film_passes(…, reversed)` (the webhook and
`sync_entitlement`; a refund needs its purchase, a reversal its refund),
`apply_pro_event(user, 'access' | 'expired' | 'info', expires_at,
event_at)` (applied only when newer than `last_event_at`),
`film_pass_balance(user)`, `film_access_for(user, trip)`.

Edge functions: `revenuecat_webhook` (JWT verification off in
`supabase/config.toml`; RevenueCat's Authorization header is checked
against `REVENUECAT_WEBHOOK_AUTH_HEADER`, 401 and a log line otherwise;
event ids deduplicated) credits passes on `NON_RENEWING_PURCHASE`,
refunds them on `CANCELLATION`, credits back on `REFUND_REVERSED`, and
applies Pro events; `TRANSFER` is logged only. `sync_entitlement` also
credits every pass purchase RevenueCat's API lists (by
`store_transaction_id`, the webhook's `transaction_id`) and returns
`passes`. Products: `supabase/functions/_shared/film_products.ts`. Tests:
`supabase/tests/database/film_passes.test.sql` (`supabase test db`) and
`supabase/tests/film_passes_concurrency.sh` (local stack).

The film (migration `20261220130000_keep_film_needs_unlock`):
- **Keep forever needs an unlocked film**: trigger
  `wrap_ups_keep_needs_unlock` refuses setting `published_at` (null → a
  time) unless `film_access_for` says full, with TRV07. Test:
  `supabase/tests/database/film_keep.test.sql`.
- **`content.preview`** (no schema change; drafts and kept-film rebuilds
  from `generate_wrap_up`): `{chapters, from_day, last_day}`: the played
  film's chapter count, chapter 2's first day (null with one chapter) and
  the memory's last day (its day count), for the end card's "Days 2–6".
  Read from each film's own chapters (Sky Story pages, Field Notes groups,
  First Snow and Sunkissed chapters, Neon Night's chapter days, Golden
  Vows' skeleton chapters; `film_preview.ts`). Where the preview stops is
  found by the app on the timeline it plays (`FilmPreviewCut`).
- **AI on a preview**: `generate_wrap_up` reads `film_access_for` with the
  service role. A locked memory gets one director run (when it has no
  director record), then code only with the stored picks until it is
  unlocked; a failed read fails closed (no AI, logged
  `film_access_unavailable`). Dev reruns are never gated. The response
  carries `access: 'full' | 'preview'` (not stored; the player confirms
  with `start_film`).

### `storyni_director` (#672)
`user_id PK/FK auth.users cascade, enabled, wording_version (what the user
was told is sent), updated_at`. One row per account that has answered; no
row = never asked, which is off too. Owner select only; written only by
`set_storyni_director(p_enabled, p_wording_version,
p_answered_seconds_ago = 0)` (`authenticated`, the caller's own row): an
answer given offline is sent later with its age, the newest answer wins,
and the stored row is returned.

`generate_wrap_up` reads it before any AI run (`director_consent.ts`). On
= `enabled` and a `wording_version` of at least `wordingVersion` in
`generate_wrap_up/storyni_director.json`; raise that number when what is
sent changes, and everyone is asked again. Off: a memory's first film is
refused with 403 `storyni_director_off`; a film already made is rebuilt by
code with its stored picks; a dev rerun is refused. If the read fails
(logged `director_consent_unavailable`) nothing is sent: a first film
answers 503 `director_consent_unavailable`. Rules:
`docs/storyni-director.md`.

### `client_events` (#632)

What the app reports about itself that the server can't see. One kind
so far, `film_fallback`: a film crashed while playing and handed over to
the next one (a template → Sky Story → the classic film).

| Column | |
|---|---|
| `id` | uuid, default `gen_random_uuid()` |
| `user_id` | default `auth.uid()`, → `auth.users` on delete cascade |
| `kind` | `film_fallback` (check) |
| `trip_id` | → `trips` on delete set null (the event stays without its memory) |
| `from_template`, `to_template` | `sky_story`, `sunkissed`, …, `classic`; ≤ 40 characters |
| `error` | ≤ 1000 characters |
| `stack` | the top 30 lines, ≤ 4000 characters |
| `app_version` | `1.0.0 (12)`: version and build |
| `device_model` | `iPhone18,2` |
| `created_at` | default `now()` |

RLS: `authenticated` may only insert, and only rows with its own
`user_id`; no select, update or delete policy and no grant, so nobody
reads the rows through the API, not even their own. `anon` has nothing.
**Retention (#651):** rows go with their account (`user_id` cascades
from `auth.users`, whichever way the account is deleted), and
`purge_old_client_events()` (security definer, no grant to any API role)
deletes rows older than 90 days every night at 03:17 UTC (pg_cron job
`client-events-retention`).

Read with the service role (the dashboard's SQL editor), e.g.
`select from_template, to_template, error, app_version, device_model, count(*) from client_events where kind = 'film_fallback' group by 1, 2, 3, 4, 5 order by 6 desc`.

## Views — unchanged
`trip_card_view` (+stars, +expense_total as later migrations land),
`profile_stats_view`, `expense_summary_view`. All `security_invoker`.

## Storage — unchanged
`trip-photos` `{user_id}/{trip_id}/{photo_id}.{ext}` owner-only, with a
512 px JPEG beside each photo, `{photo_id}.small.jpg` (#672): the only file
of a photo that Anthropic is given a link to, deleted with it; `avatars`.
Postgres can't delete Storage files, so Delete account's `delete_account`
function removes everything under `{user_id}/` in both before it deletes
the auth user (#656).

## Account deletion (#656)
Every table with a `user_id` or `trip_id` cascades from `auth.users`
(directly, or through `profiles` or `trips`); deleting the auth user
removes all of a user's rows. `delete_account.test.sql` seeds two users,
deletes one and checks nothing of theirs remains in any such table, and
fails when a new table with `user_id` / `trip_id` has no cascade.
`revenuecat_events` has no `user_id` column (its `app_user_id` is text,
cleared by the function).

## Seeds — unchanged
Checklist suggestions (5 categories, essentials flagged); bonus templates;
8 achievement templates.

## Countries (#487)

The Countries stat (`profile_stats_view.countries_count`) and the
`countries` achievement metric ("World Wanderer") are
`user_country_count(user)`: distinct codes over the user's
`trips.country_code` ∪ `photos.country_code`. Free text alone never
counts. Rows saved before #487 are filled once per account by the app
(`CountryBackfillLifecycleController`: photos by GPS, "where" text by an
exact match), which then calls `check_achievements()`; it runs again when
the bundled list's version changes.

## Open questions

1. Cover photo upload at creation (design's "Upload photo" pill) — in MVP or
   bundled-assets-only + "Set as cover" later?
2. EUR-only confirmed acceptable for launch market?

## Resolved (v4 additions first)

- Bonus mechanic v2: daily tray (2/day, day-one 3 + starter), silent expiry,
  opt-in stretch, streak-saver ✦2, milestones ✦5 — tables reshaped.
- Weather template slots: post-MVP. No daily bonus-star cap in MVP.
- Notifications: local-only (flutter_local_notifications), no push in MVP.

## Resolved (earlier)

- Redesign's variable quest stars → REJECTED (flat 1, no column).
- Redesign's photo ✦1 → REJECTED (photo = 2).
- Redesign's alternate vibes + achievement names → REJECTED (v2 lists stand).
- Quests checkable (`completed_at`). Deleting a memory **removes its stars**
  (ledger `trip_id` cascades, #247; was set null). Unlocked achievements stay;
  rows orphaned before #247 stay too.
- Compare + Photo detail: in MVP, no schema impact beyond `use_in_wrap_up`.
