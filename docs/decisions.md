# Decisions

One line per decision, newest first. Format: `YYYY-MM-DD · area · decision (issue/PR)`.
If an issue, spec or design disagrees with a line here, **this file wins**: ask before changing a decision.

## 2026-12

- 2026-12-16 · films · Coverage has two measures (#564, reverses #561's single 15 % rule, too strict for films whose finale is the "every photo" moment). **Shown**: on screen at ≥ 5 % of the frame's width; the coverage rule counts it (every photo under 30, ≥ 70 % above). **Featured**: ≥ 15 % of the width for ≥ 1 s; at least min(n, 20) photos must be featured. Mosaic and heart tiles count as shown, never as featured.
- 2026-12-16 · films · Sky Story's mosaic and Neon Night's heart grow to 54 px tiles (5 % of 1080) so every photo in them is shown (#564). The mosaic keeps the balloon's footprint at a coarser grid: 116 envelope tiles in 11 columns plus a 3 × 2 basket (was 250 of 36 px and 4 × 2); the heart 137 cells on a 58 px grid (was 222 of 40 px). Films show at most 60 photos, so every one still gets a tile.
- 2026-12-16 · films · Neon Night's 2-photo days (#564): one before a chapter that opens on a card plays as a split alone, with no card (the chapter's title is the split's label), in its own chapter. When that would be split · split too (the chapter before ends on a split), the day joins a neighbouring day's chapter by Sky Story's rule (the smaller neighbour first), so the days stay in order and no scene type plays twice in a row: no exception. The 12 random memories that broke it pass.
- 2026-12-16 · films · Neon Night's length trim "two moments become one" merges one pair at a time (the latest pair whose merged type differs from the moments around it), never all of a chapter's moments at once (#564; both on the server and in `NnFit`).
- 2026-12-16 · films · A chapter title nothing else fits (#564): the place (most of the chapter's photos' place, else a name inside a title candidate: "На Куко Unreal" → "Куко Unreal"), with the usual small day label above it ("ДЕНЬ 1 · ВЕЧЕР" in place of Neon Night's "CH 03/05"); "Day N" / "День 1 · вечер" alone only without a place. Neon Night and Golden Vows.
- 2026-12-16 · films · Featured coverage for Sky Story (67 of 222 contract memories) and Golden Vows (75) is post-launch, in its own issue; the contract lists both as known failures (#564).
- 2026-12-15 · films · Neon Night follows the trip (#561): the Note scene plays in its own chapter, after its moments (reverses #473's move to a later chapter). A card holds at most 4 photos (a card of 5–6 drew some in 1-column tiles, 10 % of the frame); the rest play as moments that alternate a timeline (5–6) and a split or burst (3–4), as many as every photo needs under 30, else the chapter's 70 % share. For length, two moments become one last, after the Plan scene, card lines, zooms and moment words (both on the server and in `NnFit`). A card-alone chapter of 3–4 photos followed by a card plays as a card and a moment; a 2-photo day: see #564 above.
- 2026-12-15 · films · Field Notes' last resort, as First Snow's: when every other trim is spent and the film still runs past its limit, the plan scene goes (#561: random warm 43, 12 days and 27 photos, 77.5 s → 73.8 s).
- 2026-12-15 · films · No text twice in a scene (#561): a title or headline is never the same words as its scene's line, nor a phrase of 3+ words of it (`repeatsTitle` anywhere in the line, was only at its start); a name of a word or two inside a line stays ("Szimpla Kert" over "…called Szimpla Kert…").
- 2026-12-15 · films · Sunkissed follows the trip (#562, after Oman played Day 3, Day 3, Day 4, Days 4–6, …, Day 2): its chapters are Sky Story's split (logical days, `groupDaysEvenly` past 5, a day in parts at 2 h breaks), in day order, each opened by exactly one day page (day or route) and followed by its own scenes. Water and night go to the chapter with the most water / evening photos; the other feature scenes are dealt so every chapter but the last has one. A photo is carried only within its chapter, and only into a scene it suits (a water photo into water, an evening photo into night); the opening's cover goes into the first day page only when it is from that chapter. When no split keeps every rule at 75 s, it tries fewer chapters (Sky's merge), down to one. The "half the cuts carried" check no longer counts the cuts into a later chapter's day page, which may never carry. Oman: Days 1–2, Day 3, Day 4, Days 5–6, Days 7–8, 74.7 s, 45 / 62 photos. `DIRECTOR_VERSION` 17 (the slots moved).
- 2026-12-15 · films · Sunkissed's words stand alone (#562): a line never opens on a pronoun or demonstrative that points back ("He basically brought us there.", "That was…", RU "Он…", "Это…"; "It" and "We" are fine); the chapter title comes from its days' notes first (the fullest day of a grouped chapter preferred), and no text shows twice on one page (title, lines, print captions).
- 2026-12-15 · films · Every film is checked against one shared contract (#561, `film_contract.ts`), on Oman, ADE, Budapest, Lapland, every spec's examples and 200 random memories: the chronology rule below, no text twice in a scene, ≤ 75 s, coverage, variety and ≤ 3 reveals. A template's open failures are listed in the test with their follow-up; anything new fails CI.
- 2026-12-15 · films · First Snow's adaptive tempo passes a tempo only when every rule check passes and the planner never needs its last resort; 86 bpm never wins by trimming or dropping the user's quests (their own content; 88–92 bpm is barely noticeable). Of 200 random winter memories, 47 need the last resort at 86 bpm (22 drop the quest list, 13 trim quests, 8 still fall below coverage), so the spread stays 86 bpm 153, 88 bpm 14, 90 bpm 11, 92 bpm 22 (#557, #559).
- 2026-12-15 · films · A Sunkissed chapter opener's lines are 44 characters at most, except a page's only line, which may run to 56 (2 rows within y 0.27–0.37). It starts writing at 0.6 s instead of 0.9 s (the title is written quicker, from 0.2 s), so a 4.2 s day page can still read it. A grouped page keeps its range label, "Days 4–6" (#559).
- 2026-12-15 · films · The Plan inspector marks each Sunkissed word with who picked it, `[director]` or `[code]` (code's fallback, or a word no slot picks), and the storyboard header counts both, so a phone shows whether the director's picks are playing (#559).
- 2026-12-15 · films · The director picks Sunkissed's words by id, as Sky Story's (reverses #551's code-only wording): code lists the candidates per scene (only the user's words, only from that scene's days' notes) and one `pick_sunkissed_lines` call picks ids for each day page's title and up to 2 lines, the hero's and pair's print captions and the note pages; no free text. A pick that doesn't hold, or a failed call, takes code's top candidate. `DIRECTOR_VERSION` 16 (#559).
- 2026-12-15 · films · Sunkissed's day pages (day and route) open a chapter: a small "Day N" / "Days N–M", a title from that day's notes (a name or phrase; else a caption, then the place; with none, the label alone), and up to 2 lines (≤ 44 characters) of those days' notes, each readable before the scene ends. The prints and the envelope's stops sit lower on such a page, so no word covers a print (#559).
- 2026-12-15 · films · Sunkissed's hero and pair captions prefer a line of a note about that photo (its own note, or one written within 90 min on its day), then its caption, then its place (#559).
- 2026-12-15 · films · Sunkissed keeps short dictated lines ("Habibi in da house", the user's voice); only lines under 2 words are skipped, and the director ranks the rest (#559).
- 2026-12-15 · films · Sunkissed plays no second note page when it would drop coverage below 70 %; the extra words come through the day pages (#559).
- 2026-12-14 · films · First Snow slows down with an adaptive tempo, no rule relaxed: the planner picks the beat once per film, 86 bpm by default, else 88, 90, then 92 (the tempo before), the slowest where every rule holds (coverage, 75 s, variety and the rest of the checks). The tempo is the content's `bpm`, so the phone and an MP4 export match. 200 random winter memories: 86 bpm 153, 88 bpm 14, 90 bpm 11, 92 bpm 22 (#557).
- 2026-12-14 · films · First Snow's music stays a 92 bpm track played at film bpm / 92 with its pitch kept (just_audio `setSpeed`): down to ~7 % slower. The licensed track that replaces it must tolerate that change of speed (#557).
- 2026-12-14 · films · Sunkissed keeps a fixed 86 bpm: 200 random warm memories keep every rule at it (coverage, 42–75 s, no repeats), so it needs no adaptive tempo (#557).
- 2026-12-14 · films · Sunkissed is ~15 % slower after the Oman phone test: 86 bpm (~0.7 s a beat, was 100), 1.2 s transitions; the placeholder music is regenerated at 86 bpm (28 bars, 78.1 s). Scene animations timed in seconds keep their speed; scenes are longer (#557).
- 2026-12-14 · films · Sunkissed plays each scene type once, except the day pages (day, route) and up to 2 note pages at least 3 scenes apart. The 70 % coverage rule (30+ photos) comes before a note page: a shorter note line plays, else no note page; from 30 photos a repeated day page starts with fresh photos instead of a carried one. Oman (62 photos): 44 shown (71 %), one note page (#557).
- 2026-12-14 · films · Sunkissed's photo scenes (day, route, hero, pair, water, night, rack) may each write one note line (≤ 56 characters, a note of one of the scene's photos or their Journal days, never another day's); each line once per film (#557).
- 2026-12-14 · films · Free-standing words in Sunkissed stay within x 0.12–0.88 of the screen (smaller or moved in); print captions travel with their print and only shrink to its width. Route stops are labelled with the place, else a caption cut to 22 characters with "…" (#557).
- 2026-12-14 · films · Sunkissed ships (#551, PR 5): `warm.enabled` is on and the app plays `content.sunkissed` before Sky Story (a failure hands over to it). The app's `playsAs` is empty again. The phone's Reduce Motion holds the cameras, freezes ambient time and grain, parks the balloon at the middle of its path, and turns every cut into a half-beat crossfade with no photo or balloon flight.
- 2026-12-14 · films · Sunkissed's particle tier (full or light: the splash ripple once instead of twice, fewer glitter, fireflies and caustics) is picked once when a film starts, from the median time to record a dozen of its heaviest frames (over 7 ms, light; debug builds always full; MP4 export always full). The threshold is a first guess, tuned on a phone (logged as `SunkissedQuality`) (#551).
- 2026-12-14 · films · Sunkissed's music is a placeholder (a plucked bed with a soft pulse on every beat at 100 bpm, 0.6 s, made for the film; `assets/audio/sunkissed_plucked_bed.m4a`). A licensed warm-weather track replaces it before release: a launch blocker, as for every film (#551).
- 2026-12-14 · films · Sunkissed's stillness is tested on whole films, not only scenes: the design's four reference films (5, 12, 18, 30 photos, cuts and carried photos included) pass the #549 meter and the spec meter (68 x 120 at 30 fps, no still stretch over 1.5 s) (#551).
- 2026-12-14 · films · Winter sun (#551): in the warm check, after Winter, a place from 23.5 up to 30 degrees from the equator is warm in any month when 2+ photos show water (the water scene's words): Muscat (23.6) in December with beach photos, Dubai, Tenerife are Sunkissed; with no water photos, Delhi (28.6) and anything past 30 degrees in January stay Sky Story. Up to 23.5 degrees is warm in any month, as before.
- 2026-12-14 · films · Sunkissed's words are all the user's and written by code: the memory's name, the dates, quests, one whole note line, captions or places. No director call picks anything (`sunkissed_source: "code"`), so the director only bumps to version 15 (#551).
- 2026-12-14 · films · Sunkissed's dates are formatted on the server with `Intl` in the film's language (ru/en), never a hard-coded month list; the app lowercases the string it is given (#551).
- 2026-12-14 · films · Warm routing (#551, routing version 3): after winter, a memory is Sunkissed when most of its photo days fall in their hemisphere's summer at under 60 degrees of latitude, or it sits in the tropics (up to 23.5 degrees) in any month. This changes #507's example: an Oman trip in December now plays Sunkissed, not Sky Story, when it is at or below 23.5 degrees N (the example's 23; Nizwa, Salalah). Winter sun covers the rest (see the next line). Behind `warm.enabled`, switched on in PR 5 with the player.
- 2026-12-14 · films · Sunkissed's cut: the scene order of the design's four reference plans per size class; counts grow one photo at a time (montage, rack, day, route, water, night) until fresh photos equal the memory's (under 30) or 5/6 of them; the finale's ring takes unshown photos first. Water needs 2+ water photos, night 2+ evening photos, the note page a line that reads within 12 beats. A 60-photo film shows about 85 %, as 75 s allows (#551).
- 2026-12-14 · films · Sunkissed's stamp date and ink stamp use the bundled Open Sans (the design's DM Sans isn't bundled) (#551).
- 2026-12-14 · films · Sunkissed scenes 8–13 and transitions (#551, PR 3): the note page gets a light glint sweeping down the glass every 2 s so the fogged, low-contrast page passes the #549 stillness check like every other scene (no exemption); the splash ripple renders its slices at 1× on the light particle tier (chosen once at film start) and 2× on the full tier and in MP4 export; the ending shows the trip's dates as stamped, lowercased (the prototype's `replace('jul','July')` was a demo shortcut), month names coming from the locale.
- 2026-12-14 · films · Sunkissed (#551) ships in five PRs (foundation; scenes 1–7; scenes 8–13 + transitions + carry-over; server planner and routing; reduce motion, particle tier, perf, docs). The prototype's engine wins over `SUNKISSED.md` where they disagree; no scenes before the prototype was in `docs/design/sunkissed/`.
- 2026-12-14 · films · Sunkissed's plates ship at 1440 × 2580 WebP (q82, no banding on plates 03 / 12 / 13 with grain on), cut-outs at 2× the export's, built from the 1536 × 2752 originals (`tools/rebuild_plates_hires.py`): each prop's footprint (its alpha + 8 px) is re-inpainted on the original and given matching grain. The mask is not grown by the camera's parallax shift: a moving prop only uncovers its own footprint, and a shift-sized mask leaves a smooth ring visible at rest. Plates 1.9 MB, 2.9 MB with cut-outs and sprites. The PNG originals are never committed (#551).
- 2026-12-14 · films · Sunkissed reuses Field Notes' bundled Caveat (Cyrillic included) instead of the export's Latin-only woff2 (#551).
- 2026-12-14 · films · First Snow v2 part B: the balloon's flights are behind one switch (`FsMotionSwitches.flights`: all / daysAndEnds / off), default `all`; Leo limits them after testing on a phone. Reduce Motion: no flights, ½-beat crossfades (#544).
- 2026-12-14 · films · The frost-creep transition uses the app's existing `frost_full.png` over a haze instead of the design's 2.4 MB `frost_creep_layer.png` and its mask (app size); the radial grow/melt is the engine's (#544).
- 2026-12-14 · films · The particle tier is picked from the median UI-thread time to record a dozen of the film's heaviest frames (over 7 ms → light); the threshold is a first guess to be tuned on a phone (#544).
- 2026-12-14 · films · First Snow, films of up to 20 photos: the limit stays 55.5 s, but may run to 57.6 s (+2.1 s) when that is the only way every photo scene type plays once (Lapland: the v2 3-photo strip is 8 b). Used only when it removes every repeated type; the 75 s rule is untouched (#544).
- 2026-12-14 · process · Locally run only `dart format` and `flutter analyze` (plus the specific test files of the code you changed); never the full suite or golden tests. CI runs the full `flutter test` and Deno tests; check the PR's CI after pushing and fix red before reporting done (#544).
- 2026-12-14 · films · First Snow film strip step is 0.5 b per photo from 5 photos, 0.75 b for 3–4 (the design said 0.75 b up to 8); length 2 + (n + 5) · step. The coverage rule and the random-memory tests are not relaxed (#544).
- 2026-12-14 · films · The dark band under the opening's dates stays (the design review's contrast fix), though the v2 design draws them without it (#544).
- 2026-12-14 · films · The particle tier is picked in PR B after measuring frame times (#544).
- 2026-12-14 · films · First Snow v2 motion (#544) ships in two PRs: A = ambient layer, camera, per-scene motion, the two plate/label bug fixes and the server's strip length; B = balloon flights (behind a single switch), themed transitions, Reduce Motion fallbacks and the performance check (60 fps on a mid-range phone during gusts and transitions).
- 2026-12-14 · films · The particle tier of a film (full or light) is chosen once when it starts, from the device; never adapted per frame, so a frame stays a pure function of film time. MP4 export always uses full quality (#544).
- 2026-12-14 · films · The film strip's length is 2 + (n + 5) · step beats (step 0.5 b from 5 photos, 0.75 b for 3–4); the server's cut and the app's fit use the same formula (#544).
- 2026-12-11 · monetization · Free plan keeps 40 photos per memory; Pro unlimited; revisit with real user data (#543).
- 2026-12-11 · process · The repo is the single source of truth for chat, Claude Design and Claude Code; every behaviour-changing PR updates `docs/` and this file.
- 2026-12-11 · expenses · Add expense v2: only price, name (optional), category and day, plus a small memory switcher in the header. No suggestions, no running total in the header (the total shows in the save toast), no coin flight. Fits a 375×667 screen without scrolling (#516).
- 2026-12-10 · expenses · Delete is a **real delete**. Undo re-inserts the row from memory with its original id. No soft-delete column (#516).
- 2026-12-10 · expenses · 7 categories: food, drinks, transport, accommodation, activities, shopping, other. Old `food_drinks` rows became `food` (#486, migration `20261203164005`).
- 2026-12-10 · expenses · Default day: today if inside the memory; the first day if the memory is ahead; the last day if it's behind (#516).
- 2026-12-10 · expenses · Amounts are integer cents in the app only, saved to `amount numeric(10,2)`. EUR only (#516).
- 2026-12-09 · time picker · One shared sky-dial picker for quest, note and photo times. There is **no Day row, ever**: items belong to the Journal day they were added on (#515).
- 2026-12-09 · time picker · "No time" is for **quests only**. Notes and photos always have a time; unknown photo times use "added later" (#515).
- 2026-12-09 · time picker · Only the three existing entry points (quest sheet, note Edit time, photo Edit time). No footer chip or bulk-fix for now (#515).
- 2026-12-09 · create memory · Create memory is a 5-step balloon journey: Cover, Name, Where, Dates, Vibes. One drag-to-select range calendar replaces Starts/Ends (#514).
- 2026-12-09 · create memory · Edit dates: one Save does everything. The delete warning shows inside the sheet; past memories can't drop days that have content (#514).
- 2026-12-09 · motion · Follow the phone's Reduce Motion setting only; no in-app setting (#514).
- 2026-12-08 · films · First Snow: the planner splits a 1-day memory at the longest break (shared rule), not at designer-picked chapters (#510).
- 2026-12-08 · films · First Snow plays with a placeholder track until a licensed one is in; a licensed track for every film is needed before release (#508).
- 2026-12-07 · routing · Template routing, first match wins:
  1. Romantic → Golden Vows;
  2. Nightlife → Neon Night;
  3. Hiking & camping → Field Notes;
  4. Winter → First Snow;
  5. everything else → Sky Story.

  Adventure, Road trip and Wildlife no longer pick a template (#507).
- 2026-12-07 · routing · Winter means either ≥ 30 % snow/ice photos (from photo descriptions), or winter months in that hemisphere at |lat| ≥ 40° with at least 10 % snow photos. A mild Rome Christmas stays Sky Story (#507).
- 2026-12-07 · routing · Drafts keep their saved route. They re-route only when the vibes change, or once for old drafts. Kept films never change (#507).
- 2026-12-06 · templates · Templates must be generic (true of any trip of that kind), not tied to one landscape. Sun-season Field Notes was dropped (#507).
- 2026-12-06 · templates · Last Round (bar template) is paused: it's not routed to, but its code is kept (#477).

## Wrap-up film rules (standing)

- 2026-12 · films · The director (AI) only picks ids from per-slot candidate lists. Code builds the film's skeleton. Stored picks are re-applied by id. Kept films are frozen, except for name, cover and photo rebuild (#484).
- 2026-12 · films · Text rules:
  - no AI-written sentences, so every word is the user's caption, note line, place or title;
  - captions over times;
  - no repeated text;
  - titles are noun-like: no fragments, no ending on a linking word or a present-tense verb, "Day N" only as a last resort;
  - headlines match the scene's photos;
  - names stay exact;
  - nothing from photo descriptions;
  - no explicit drug words in system-picked lines (coded ones are allowed, and the user's own captions always show as written);
  - profanity allowed;
  - never cut a clause at or after a number.
- 2026-12 · films · Lines belong to their scene's photos: the photo's own note, else a note written within 90 min, else the nearest. A line that doesn't belong is dropped; the scene stays.
- 2026-12 · films · Journal day is the truth:
  - a logical day runs to 08:00, so anything before 08:00 belongs to the day before, unless there's a gap of 4 h or more;
  - backfilled notes are placed by their content;
  - "yesterday" moves a note back only when it was written during the trip.
- 2026-12 · films · Chronology (#561, #562): a film follows the trip. Its chapters are the Journal days in order (neighbouring days grouped, a long day in parts), and day labels never go backwards. Each chapter has exactly one chapter / day page where the template has them. No scene mixes chapters, no carried photo crosses one, and every word comes from its scene's own days (a note of a day without photos plays on the nearest day's, #468).
- 2026-12 · films · A day split into parts is labelled by its photos' time, in every film that splits days: "Day N · morning" (before 12:00), "· afternoon" (12–17), "· evening" (from 17:00, and after midnight, the evening's), by most of the part's photos (#561).
- 2026-12 · films · Coverage (#561, #564): under 30 photos, every photo is **shown**; otherwise at least ~70 %, and all of them in the finale. Shown = on screen at ≥ 5 % of the frame's width (mosaic and heart tiles count). At least min(n, 20) photos are **featured**: ≥ 15 % of the width for ≥ 1 s (Sunkissed's finale rays count, tiles don't).
- 2026-12 · films · Length ≤ 75 s. Reading time is 0.8 s + 1 s per 12 characters. No photo is held over ~3 s unless its line needs it.
- 2026-12 · films · A caption shows once per scene: on the first print; a later print with the same caption shows its place, else no caption, and a print never repeats its scene's title or lines (#561).
- 2026-12 · films · Never the same scene type twice in a row (Neon Night too since #561: its #473 "never 3" is gone). **Variety first**: no type repeats before every type that fits has been used. No scene below or above its photo limits (#503, #513).
- 2026-12 · films · The note page always shows the strongest line in full, never a clause (#513).
- 2026-11 · films · Memories need at least 15 photos for a film; at most 3 vibes.

## Product (standing)

- 2026-10-11 · naming · The app is **Storyni**. Repo, codename and bundle id (`com.leo.storyni`) stay internal.
- 2026-10 · data · Points are ✦ stars: quest = 1, photo = 2. Unfinished bonus tasks vanish silently (no failure state).
- 2026-10 · ui · Dark theme only.
- 2026-10 · languages · UI is EN and RU only (#220, #245). New RU strings are marked `x-review: pending`.
