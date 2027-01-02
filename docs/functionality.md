# Storyni — MVP Functionality (v5)

> One-liner: the place where your travel life lives — plan your memory, log it as you
> go, and it becomes a beautiful journal you keep forever.

## Contents

Read only the section for the feature you're changing (search for its heading).

- **Product language**: memory / stars / wrap-up wording, the Storyni name, EN + RU UI.
- **Glass controls** (#663): the shared top-bar buttons, the pinned top bar and when they don't blur.
- **1. Guest landing**: pre-auth marketing screen.
- **2. Auth**: sign-up / log-in, forgot password and reset link, Google and Apple sign-in.
- **3. Home**: header, stats, Happening now, Coming up, Kept forever grid, bottom nav balloon.
- **4. Create memory**: the 5-step balloon flow (cover, name, where with place suggestions, dates, vibes).
- **5. Manage memory**: the one edit sheet (rename, where, dates, cover, vibes, delete); draft vs kept rules.
- **6. Plan**: day quests timeline. **6b. Time picker**: the shared sky-dial picker.
- **7. Checklist**: packing categories and progress.
- **8. Journal**: timed notes and photos on one timeline, logical day, photo notes, In the film choice, added later.
- **9. Photo detail + tagging**: place, people, caption.
- **10. Expenses** / **11. Compare**: overview, breakdown, add-expense sheet v2, side-by-side compare.
- **12. Bonus tasks**: the daily tray and local notifications.
- **13. Stars** / **14. Location capture**.
- **15. Wrap-up playback**: the films, by far the longest section. Bold-led bullets, each tagged with its issue:
  - routing and length: "The film comes from facts" (#507), "Film length follows the photos" (#434);
  - Sky Story (#345, #463), Golden Vows (#346, #458, #460), Neon Night (#363, #444–#473), Last Round (#476);
  - Field Notes (#494, #495, #500), First Snow (#508, #512, #544, #557), Sunkissed (#551, #557, #559, #562);
  - shared rules: the real story (#398), variety first (#503), words as sentences (#505), every film follows the trip (#561, #564), the film contract (#561), times where they happened (#461), the Journal day is the truth (#468), readable lines (#469), the user's words (#399), film controls (#479).
- **16. Profile ("You")**: stats, countries, achievements, text size, your plan, Reduce flashing.
- **17. Kept Memory page**: the read-only kept memory with its film and slideshow.
- **Out of scope**, **Design gaps**.
- **Dev and debug tools** (#647): every one, where it shows and how it's kept out of Release and TestFlight.
- **Monetization**: Film passes (#600): the first free film, previews and their end card, the Film button's Preview label, the second-memory card, the options sheet and its purchase states, Restore, Profile's Your plan.

v5: bonus-task mechanic v2 (daily tray). Source of truth for screens: the **redesign handoff** (`docs/design/` — 13-screen
design reference `Wander - Travel Memory Journal.dc.html` + README with tokens,
interactions, motion). Supersedes the "Leo's team library" Figma file. A Figma copy
can be made via `traviato-figma-import.html` (html.to.design).

**Canonical values note:** where the design mockup's sample values conflict with our
data model, the data model wins: quest completion = 1 star flat (no per-quest
values), photo = 2 stars, the existing vibe list (11 since #507), and the existing 8-achievement
set. Mockup copy showing other numbers is adjusted at implementation.

## Product language (ALL UI copy)

- Trip = **memory** · points = **stars ✦** · generated recap = **wrap-up**.
- App name: **Storyni** (decided 2026-10-11, #191; pronounced "sto-REE-nee"). Always
  one word, capital S only. It replaces the working name "Trevy" and the design files'
  "Traviato"/"Wander". `traviato` is the **codename** — repo, Dart package, DB and
  code identifiers keep it. The iOS bundle id and Android application id are
  `com.leo.storyni` (#200, #210). In code, use `AppConstants.appName`.
- UI languages: **English and Russian** (#220), following the phone by default
  with an override in You → Settings. Estonian users read the app in English;
  journal **dictation** also offers Estonian (#218, #245).

## Glass controls (#663)

Design `docs/design/glass-controls/`; code `lib/core/widgets/glass/`, tokens
`lib/core/theme/app_glass.dart`. Journal, Kept memory, Profile, Plan,
Checklist, Compare, Bonus tasks, Stars by memory, Log in / Create account and
Forgot password have the pinned top bar, with Back in the same place on each,
also while the page loads or shows an error. The photo view, the kept photos'
viewer, the film player, the building screen (× on the right) and Create
memory have their own controls at the same height, and the sheets' Cancel,
Save, Done and × are glass capsules and circles too. Left as they are: Save
and Rename beside a field, dialog buttons, the photo view's ‹ ›, a quest
row's ⋯, and the Home / Expenses nav bar.

- **`GlassIconButton`** (44 pt circle: back, ⋯, × or any icon) and
  **`GlassTextButton`** (44 pt capsule; amber-tinted for Edit / Done / Save,
  plain for Cancel; 56 and 36 pt sizes). Pressed, they shrink to 94 % and
  lighten; disabled, they dim. On the note editor's paper they take an ink
  tint instead of glass.
- **`GlassStarsBadge`**: "✦ 47" as a 44 pt capsule; on the Journal it opens
  Bonus tasks, on the Bonus pages it's only a label.
- **`GlassFilmButton`**: the 56 pt solid amber pill, ▶ or ↻; while the film
  is being made, glass with an amber rim and the balloon.
- **The Journal's bottom bar** (`JournalCaptureBar`): Photo · Note · Film in
  one 72 pt glass capsule that hugs its content, 26 pt over the screen's
  edge (16 without a home indicator). If the labels don't fit (Russian with
  large text), Photo and Note show icons only. It and the top bar read the
  page behind them once.
- **`GlassTopBar`**: controls 16 from the edges and 6 under the safe area,
  the title centred on the screen. **`GlassPinnedTopBar`** keeps it over a
  scrolling page, with a dark fade (no blur) growing behind it over the
  first 24 pt.
- **No blur, a solid tint instead**: while iOS's Reduce Transparency or Low
  Power Mode is on (followed live, `GlassSupportStream.swift`), on a phone
  under 6 GB of RAM, and under a `GlassScope(blur: false)`: every sheet, the
  film player and the building screen.

## 1. Guest landing ✅

- Pre-auth marketing screen: star specks, hero image with overhanging polaroids,
  eyebrow + serif headline ("Every memory, *beautifully captured*"), occasion chips
  (Weddings · Trips · Birthdays · Milestones — positioning beyond travel),
  how-it-works cards (third card highlighted), sample memories scroller,
  testimonial, sticky pulsing CTA ("Start capturing your moments") + Log in.
- Static content in MVP.

## 2. Auth ✅ — redesigned

- Single screen, segmented toggle Create account | Log in; mono field labels,
  focus states, password-strength segments. Supabase email/password unchanged.
  The privacy note and the reward-tease card were removed (#485).
- **Forgot password (#485):** "Forgot password?" under Log in's password →
  email (prefilled from Log in) → Supabase reset email → "Check your email",
  worded "if there's an account" and shown for every address (no account
  enumeration). The email's link opens `storyni.app/reset`
  (#612): a computer says to open it on the phone, a phone goes on to the app
  on **Set new password**; the link has signed the user
  in, the router holds them there until it's saved, then Home. An expired or
  used link: a message with "Send a new link". Reset email: English
  or Russian (#612).
- **Sign-in emails (#612, `docs/auth-emails.md`):** from Storyni
  <hello@storyni.app>, in the language the app had at sign-up or the one
  picked in Profile. The confirmation link opens `storyni.app/confirmed`: on
  a phone it goes on to the app, which signs in; on a computer it says the
  email is confirmed and to sign in on the phone.
- Sign-in providers: email/password, Google, and Sign in with Apple (iOS) —
  Apple's rule for apps with third-party sign-in is met.

## 3. Home ✅ — redesigned

- Header: mono date eyebrow, "Hello, {name}"; **stars badge (tappable → Bonus
  tasks)**; avatar → Profile.
- Stats bar: Memories · Places · Days.
- **Happening now** hero card: cover, Day X of Y + vibe chips, title, place/dates,
  thin trip-progress bar; actions Plan · Expenses · **Journal (primary)**; dashed
  full-width **Checklist** row with packed count.
- **Coming up**: cards with countdown badge, planning state ("6 quests planned" /
  "Nothing planned yet"), **whole card taps into Plan** (plan months ahead).
- **Ready to keep** (#573): finished memories whose film isn't kept yet,
  newest first, in the same grid; only shown when there are some. Tap →
  Journal (#101). No badge.
- **Kept forever**: only memories whose film is kept; grid, days + photo
  count, no badge. Tap → the **Kept Memory page** (§17, #279,
  #281).
- **One card size** (#573): every memory card (Coming up included, which
  scrolls sideways) is half the page wide with the grid tile's aspect.
- Bottom nav: Home · **balloon ＋** · Expenses — 28 pt tab icons; the centre is
  the Journal's hot-air balloon in the CTA gradient with a "+" on its
  envelope, rising above the bar; tap creates a memory (#424).
- **Kept forever** grid: two columns that fill Home's side padding (equal
  left/right gaps on every phone), tiles keep their aspect (#424).

## 4. Create memory ✅ — redesigned, + cover picker

- One screen: name, where, start/end dates, **vibe chips** (canonical 11:
  Romantic, Adventure, Cultural, Chill, Foodie, Road trip, Hiking & camping
  (#507), Wellness, Wildlife, Nightlife, Photography), reward-nudge card,
  Create CTA.
  At most **3 vibes** (#432) — a 4th tap shows "Pick up to 3"; memories made
  before keep theirs.
- **Five steps under a sky (#514, #529):** Cover · Name · Where · Dates ·
  Vibes, a balloon climbing a 224 pt sky band as you go. Each step shows
  only its title ("Pick a cover", "What deserves a memory?", "Where is
  it?", "When is it?", "What's the vibe?" — never past tense: a memory can
  be months ahead), no eyebrow, subtitle, field label or step count
  (screen readers still hear "Step N of 5"). Where's placeholder: "Where?".
  ✕ or back brings Home back from its dimmed sink (#527).
- **Cover grid (#529):** an upload tile, then every bundled cover, three a
  row, filling the screen below the title and scrolling; the chosen one has
  a primary border and a check. Skipped, the cover follows the first vibe
  (**auto-suggestion**, mapping in handoff).
- **Dates:** a drag shows its range on the days and in the Dates field
  only — no floating label (#529).
- **Where — place suggestions (#487):** while typing "Where did it
  happen?" up to 6 cities and countries appear from a bundled offline list
  (GeoNames cities ≥ 15k people + every country, English and Russian
  names; ~0.8 MB, no network call): names starting with the text first,
  countries before cities, bigger cities first; "Worcester, eng" keeps
  that country's cities. A pick fills "Tallinn, Estonia" (in the UI
  language) and stores the city, its country and coordinates; typing over
  it drops the pick. Free text still saves ("Home", "Forest by the lake")
  and never counts as a country — unless it names a listed place exactly
  ("Tallinn, Estonia", "Estonia", "Worcester, England").

## 5. Manage memory ✅ — NEW (sheet, from Plan)

- Rename; **Where** with the same place suggestions as Create (#487),
  for every memory, kept ones too (it changes Countries, never the film);
  **edit dates** — the Starts/Ends cards open the date picker; quests
  move with the start date, notes/photos/bonus tasks keep their calendar date,
  and anything left outside the new range is deleted after a two-step warning
  with exact counts (#271; the old ±1-day tap is gone); change cover (same
  thumbnail strip); **two-step delete** (armed state shows consequences:
  photos and notes are removed and **the memory's earned stars are lost**,
  can't be undone — #247; unlocked badges stay).
- **Every memory, one sheet (#484):** from Plan's ⋯, the Journal's ⋯ (a
  past memory whose film isn't kept, #575) and the Kept Memory page's ⋯; Home
  cards have no long-press. It also edits **vibes** (at most
  3; when the change switches the film it says "Film style: Sky Story →
  Neon Night": both films are the server's answer for the saved and the
  picked vibes (#628), asked 300 ms after the last tap; hidden until both
  are in, and offline). The cover is a bundled one or an upload — the "From this
  memory" photo row was removed (#499). From the Journal and the Kept Memory page
  it offers **Add expense** (#486). Every app sheet that grows tall stops
  below the status bar / Dynamic Island plus a 32 pt gap (#499).
  - **Past memory, film not kept:** name, cover, vibes and dates. New dates
    save only when every photo and note stays inside (by its Journal day);
    otherwise the sheet says how many fall out and on which days ("2 photos
    and 1 note would fall outside these dates (22 Aug, 23 Aug)") and
    doesn't save. The draft film rebuilds from the new data on its next
    open.
  - **Film kept forever:** draft = changes freely; kept = the story is
    final, but its title and photos can still change. Name and cover only;
    the kept film plays under the new name (no AI call, nothing rebuilt).
    Vibes and dates are shown locked: "The film style is part of the kept
    film". "Photos changed · Rebuild film" (#294) stays, with no AI call.
- **Keeping is said out loud (#484):** a draft film's controls say "This
  film updates as you add photos and notes. Keep it when it looks right.",
  and Keep forever asks first ("Keeping makes this film final. You can
  still fix its title and remove photos later." → Keep / Not yet).

## 6. Plan (day quests) ✅ — redesigned

- Cover **banner** with dates + Day X of Y pill; summary line ("25 quests planned ·
  5 days total"); day pager with segment dots; **timeline rail** with check
  circles, mono times, quest titles + detail lines; check-off awards ✦1 (flat) via
  RPC + star toast; dashed "+ Add a quest to Day N"; top-right ☑ Checklist and
  ⋯ Manage buttons.

## 6b. Time picker ✅ — the sky dial (#515)

- One shared picker replaces the system time dialog in three places: a
  quest's time (add/edit sheet), a note's **Edit time** and a photo's
  **Edit time** (a note's from the Journal's long-press sheet; a photo's from the photo view's time row, #577).
- A bottom sheet with a big time field (type it, or − / + with hold-to-repeat),
  a 24-hour **sky dial** (sun and moon, drag to set, 5-minute snap, keys and
  screen-reader slider), **quick picks** (Now · Morning · Noon · Evening ·
  Night) and Done / Cancel. 12/24 h follows the phone. Typing uses the
  sheet's own number pad, rising from the bottom of the sheet over the quick
  picks and under the dial, which stays in view (#537): no system keyboard, so the sheet never moves; it goes
  once the minutes are typed (or on ✓), and only Done closes the picker.
- **No time** is for quests only (untimed); notes and photos always keep a
  time. The picker only sets a time — the day is the Journal day being
  viewed. Reduce motion shortens the sheet's fade and still dial. Results are
  announced to screen readers once per change (not per step of a hold or
  drag). The header, big time and quick picks stay inside the screen at the
  largest regular text size in both languages; every control is at least
  44 pt. A manual VoiceOver / TalkBack checklist is in
  `docs/design/time-picker/MANUAL_A11Y_CHECKLIST.md`.
- No schema change: `quests.time`, `set_journal_note_time`, `set_photo_time`.

## 7. Checklist ✅ — redesigned

- Overall gradient progress bar + "X of Y packed"; category tabs with inline
  counts (5 categories: travel_essentials, clothing_shoes, toiletries_health,
  gadgets_tech, nice_to_haves); Essential badges (coral); check-off (toast, no
  stars); dashed custom-add row.

## 8. Journal ✅ — redesigned

- **Edit icon (#575):** for a past memory whose film isn't kept, the header's
  top-right is a ⋯ (as the Kept Memory page's) opening the edit sheet, in
  place of the stars badge; its stars stay on Home's header and the Profile.
  Ongoing and kept memories keep the stars badge.
- Day strip (#576): one horizontal row, each day a balloon cover over its
  date pill, so they scroll together; the selected day is centred (active =
  primary border); day title + sub-line; note
  card (italic serif body, "EDITED · N WORDS" footer, ✦1 via RPC; the whole note is editable in the note page, and
  clearing it + confirming deletes it — #276; since #397 the ✦1 stays);
- **New note screen (#579):** the book turn stays (trip name, polaroid,
  word and photo count), but the "DAY · DATE · NEW NOTE · TIME" line is
  gone, on the cover and on the writing page; the keyboard comes up when the
  book has opened. The note is still timed at Done and placed on the logical
  day as before. Editing an existing note keeps its stamp.
- **Note editors (#663, #662; `docs/design/glass-controls/` §8.2):** the paper
  editor has paper Cancel and Done capsules over the memory's name, the stamp
  (existing notes only) under the buttons, and a **writing card**: the only
  border, dark amber with a soft ring while typing, its rules on the text's
  lines at any text size. The photo's caption editor (navy) has glass Cancel ·
  NOTE · Done and one card border too. In both, Done is disabled only while
  the text is empty and there's no saved note; clearing a saved note and
  tapping Done still deletes it.
- **Many timed notes per day** (#397, Option B, `docs/design/journal-notes/`):
  every Done saves a separate note with its own time; ✦1 per new note, at
  most 3 per day; edits and deletes never change stars. Notes and photos
  after midnight stay on the evening's day (logical-day rule: until 08:00,
  a new day only after a 4-hour break). Storyteller counts days with notes.
  Data landed in #400. Old day notes became one "earlier note" each.
- **Photo notes** (#402, #577): the photo view shows **every** note on the
  photo, stacked and scrollable, each its own card, with a dashed "Add a
  note" card last; tapping a card opens an editor above the
  keyboard (500 characters, Cancel / Done; Done on an empty text deletes the
  note). A photo note keeps its own time on the timeline, with an "On photo"
  chip; the photo gets ✎.
- **One timeline** (#401): the day is one rail of photos and notes by time
  (photos ≤ 20 min apart share a row), an AFTER MIDNIGHT divider, and things
  added after the day was over at the end — no LATER divider since #533,
  each row's rail label says it. **Every photo tile is one size** (#533):
  half the row wide, 150 high — two fill a row, three or more scroll to the
  right (no "+N"). Every rail label — times, LATER, ADDED LATER — is one
  colour, photo or note.
  Notes fold at 4 lines ("more" / "less"); long-press → Edit / Delete (with
  a confirm), or on iOS swipe left → Delete. A saved note's slot opens and
  the card drops in with one orange glow; a deleted one folds away (#407;
  crossfades under reduced motion). A floating glass Photo · Note · Film bar
  (#663; see Glass controls above) is the Journal's only bottom control — no app bottom bar there (#410); an empty
  day shows a notebook page with "Write the first note ✦1". The Journal
  opens on the logical today (after midnight, the evening before).
  photos strip ("TODAY'S PHOTOS · N", **add tile awards ✦2** on successful photo,
  tiles → the photo view (the floating bar's third action, **Film** / **Watch again** once kept / **Preview** while the film plays as a preview (#600) / **Making…** with the balloon while the film builds after its building screen was closed (#618), opens the film for any past memory, #577); no time label or badge on a tile; a photo set to
  "Don't show" is dimmed with an eye-slash mark (#577); long-press a timeline
  photo (450 ms) → a sheet with its preview and Delete photo → "Delete this photo?" confirm, then it folds
  away like a note (#424). The **photo view** (#577,
  `docs/design/journal-photo-view/`) is a full screen with Close, a ‹ n / N ›
  cluster and Delete in the top bar and nothing over the photo; swipe or ‹ ›
  moves through the day's photos. Below it: the time row (opens the sky time
  picker; the re-sorted day keeps the same photo open), the film choice and
  the notes. Delete asks "Keep it / Delete", then shows the next photo
  (previous if last, closes if it was the only one). A deleted photo takes
  its notes with it. Deleting a note or photo of a kept memory also takes it
  out of the kept film (#684): the sheet says so, and the film is rebuilt by
  code in the background, or on its next open. Editing a note never changes
  a kept film;
  "To Do · N left" → Plan; the film opens from the capture bar's **Film**
  action (#577; the old "View wrap-up ▸" button is gone) — it unlocks at
  **15 photos and 1 note** for the whole memory (#432, no per-day rules;
  only photos in the film count, "Don't show" ones don't, #596; until then
  Film stays dimmed and a tap says what's missing, naming hidden photos:
  "Add 3 more photos for the film (5 set to Don't show)."; kept films are
  never locked);
  achievement-nudge card with progress ring.
- **In the film** (#294, #577; `docs/design/photo-pick/` is the old
  three-way design): each photo is either **shown in the film** (the
  default) or **not shown**, one boolean (`photos.use_in_wrap_up`, #577).
  The day's photo viewer has a two-option control, "Show in the film" /
  "Don't show", saved at once; a photo that isn't shown stays in the
  journal and appears nowhere in the film. There is no "Always", no
  "Your pick" badge and no count: the film's own pacing decides which
  shots become main moments, and a film shows at most **60 photos** (the
  best by hero score, spread over the memory). Never an AI call. A kept
  film whose photos changed offers "Photos
  changed · Rebuild film" (film HUD + Kept Memory page) — rebuilt on tap,
  keeping its AI lines. The all-days "Choose photos" screen is #294 part 2.
- **Added later (#468):** a note written more than 24 h away from its day
  shows "added later" instead of a time, at the end of the day (also on
  the photo's notes and the Kept Memory page). Long-press → **Edit time**
  sets when it happened on its day (at the offset of that day's photos);
  then it shows and plays at that time.
- **Taken on another day (#468):** adding gallery photos to a day other
  than the one they were taken on (beyond the logical-day rule) asks
  "This photo was taken on … Add it to … instead?" — Move / Keep here
  (one question for a batch). Camera shots and photos without a capture
  date never ask.
- **Photos added later (#483):** a photo is never blocked for its date.
  When its time (taken, else added) isn't on its Journal day by the
  logical-day rule — Keep here, a friend's photo, a scan — it shows
  "added later" instead of a date or time (timeline row, its sheet, the
  viewer, a note's "On photo" chip), at the end of its day after LATER.
  Its time row in the photo view (#577; no longer a long-press) sets when it happened on its
  day or that night before 08:00, at the offset of that day's photos; then
  it takes its place and the films read it as a real time. Order always
  follows time — no drag-to-reorder. The timeline compares the times it
  shows, so a photo on the phone's clock never sorts against one on its
  place's clock by instant (#482: 10:58 after 18:28).
- Days where `day_date > today` are locked (no note/photo entry, blurred
  balloon thumbnail); `day_date <= today` are open/bright. (Reinstated — see
  issue #118.)

## 9. Photo detail + tagging ✅ — NEW, in MVP

- Full-bleed photo, day/time + place overlay, pager dots.
- Place row (place text + coordinates when geotagged, "Change").
- **WHO WAS THERE**: person chips (free-text people, tag/untag), + Add.
- Caption card (tap to edit).
- Actions: **Set as cover** · **Use in wrap-up** (marks photo for the generator).

## 10. Expenses ✅ — reworked

- Overview: search, sort toggle (**latest-first default** ⇄ biggest spender),
  memory rows with total, meta, **relative spend bar** (÷ max), "Load 3 more"
  pagination (page size 3).
- **Selected-memory breakdown**: TOTAL SPENT + PER DAY AVG cards, BIGGEST
  CATEGORY card, BY CATEGORY bars (÷ largest category; the % label is the
  category's share of the total since #482), ALL EXPENSES list
  (zebra rows, sorted by amount desc). Empty state prompts selection.
- **Add-expense sheet (#516, v2 — `docs/design/add-expense/ADD_EXPENSE_V2_CHANGES.md`):**
  an expense is just **price, name, category and day**; the memory is a small
  switcher in the header (cover, name ▼; Cancel on the left). The price is the
  hero, on the app's own keypad (no system keyboard; hold ⌫ clears; 5 integer
  digits, 2 decimals), shown exactly as typed (`€ 8`, `€ 8.5`). The optional
  name is one quiet line; focusing it swaps the keypad and Save for the phone
  keyboard (Done or a tap on the price brings them back). **All 7 categories
  in one row** of icon buttons (Food, Drinks, Transport, Accommodation,
  Activities, Shopping, Other) — only the selected one shows its name — with
  the **last-used category preselected**; **day chips** in one scrolling row
  that keeps the selected day centred. The day starts on today when inside
  the memory's dates, its **first** day when the memory is ahead, its **last**
  when it is behind. No scrolling: it fits 375 × 667 and covers the nav bar.
  **No running total, no suggestion chips, no coin** (removed from v1).
  Save: medium haptic, the price drops away, the sheet closes and the
  Expenses screen toasts "✓ Added to {memory} · total €126.88" (2.6 s) with
  the new row flashing; **Save & add another** (a small text button) keeps the
  sheet, clears price and name and shows the same toast inside the sheet.
  Tapping an expense row edits it in the same sheet (a coral Delete next to
  Save changes). **Delete is a real delete** (not a soft delete): it asks
  inline, the sheet closes and an Undo snackbar (4 s) re-inserts the row from
  memory. **Food and Drinks** are separate since #486.
- **Add expense is secondary (#486):** a small "+ Expense" pill in the
  Expenses header; the nav's balloon always creates a memory. On a past
  memory's Journal or Kept Memory page, ⋯ → **Add expense** (in its edit
  sheet, §5) opens the sheet with that memory chosen.
- EUR only in MVP.

## 11. Expenses · Compare ✅ — NEW, in MVP

- Pick a pair (A = orange, B = purple; promote/swap rules per handoff).
- FINANCIAL COMPARISON table: per-category amounts side by side (**larger value
  emphasized**), missing = "—", Total + Per-day rows; computed **verdict card**
  ("X cost €N more overall, but Y ran €N/day higher…").
- "Done" (an amber glass capsule in the top bar; "Done comparing" to screen readers) clears. All values derived client-side — no schema impact.

## 12. Bonus tasks ✅ — mechanic v2 (daily tray)

> Principle: a quest is your plan; a bonus task is the app's invitation.
> It must never feel like homework.

- **Daily tray:** 2 tasks per day of an active memory, valid until end of day
  (local time). No countdown clocks — "today" framing. **Day one: 3 tasks**,
  one of them a trivially easy starter ("Snap anything at all").
- **Source:** a seeded pool of ~30–35 task *templates* (shapes with slots
  filled from vibe/destination/day), each tagged with a **phase**
  (arrival / middle / departure / anytime) and a **kind** (regular / starter /
  stretch / milestone / streak_saver). Weather slots: post-MVP.
- **Draw:** deterministic per (memory, day) — reopening the app never
  reshuffles. Phase-filtered (arrival only on day 1, departure only on the
  last day). **No template repeats within 10 days** per memory.
- **Unfinished tasks vanish silently** at day end. No failed state, no red,
  nothing accumulates. This is the load-bearing rule.
- **Both done:** calm earned state ("Both done · ✦N today. New ones
  tomorrow"), no refill; unlocks one **opt-in stretch task** (✦3).
- **Streak-saver:** if nothing logged for 2 straight days, one ✦2 task
  appears and persists until acted on (max one active).
- **Milestones:** days 7 / 14 / 21 of long memories each add one ✦5
  reflective task.
- Completion = photo capture → stars via RPC + award toast.
- **Design deviation from handoff §10 (intentional):** no hard countdowns or
  coral urgency; a 2-slot tray with an earned state instead. Completed
  section keeps "COMPLETED · DAY N" rows.
- **Star economy note:** no daily bonus cap in MVP (stars aren't spendable);
  revisit when redemption exists.

### Notifications (local, no push infrastructure) — reworked (#307)

- **Planned ahead**, not only from app opens: every evaluation (app open/
  close, memory create/edit/delete) schedules the next 14 days of the
  memory that's underway, so a day the app is never opened still gets
  reminders. Today's entries follow what was actually logged.
- **Each day of a memory, at most 2:** ~9:00 "Day N of {name} ✦" (day one
  uses the arrival reminder instead); ~19:00 "Nothing from today yet" — or
  "Still time for a dare" if something was logged but a task is open; none
  if something was logged **and** the tray is done.
- **Last day:** ~9:00 "Last day of {name} ✦" and ~18:00 "Bonus tasks end
  tonight".
- **Day after the end:** one ~10:00 "{name} has ended — keep it forever"
  (opens the Journal; skipped once kept).
- Silence rules: never after 21:00; times already past are skipped. After
  three days without the app being opened, only the evening reminder is
  left (last-day and after-end ones stay) — opening the app resets it. The
  old sticky "mute after 3 ignored" is gone.
- **You → Settings → Memory reminders** on/off (default on); off cancels
  everything, arrival reminders included. The permission rationale is shown
  once, after the first memory is created.

## 13. Stars ✅

- Ledger server-side; values: note 1 (at most 3 a day, #397) · photo 2 · quest 1 · bonus per template.
- **Star award toast** (shared component): "✦ +2 stars · photo logged" etc.,
  auto-dismiss ~1.65s; the only success affordance (no snackbars for awards).
  Unchecking never removes stars.

## 14. Location capture — backend (unchanged)

- Auto geotag on photo upload (permission-gated, never blocks); optional place
  text on quests/photos; feeds wrap-up map + Places/Countries stats.

## 15. Wrap-up playback ✅ — NOW DESIGNED

- One long controlled scroll (user-driven, not autoplay):
  **Hero** (ken-burns cover, staggered title reveal) → **Chapter one · The route**
  (animated route draw, node dots, place labels, KM/stops stats) → **Chapter two ·
  What you saw** (photo beats with ken-burns + second-person AI narrative in
  italic serif) → **Chapter three · By the numbers** (stat cards with animating
  bars) → **Achievement moment** (badge unlocked card) → close line + "Open
  journal" / "Keep forever".
- Generation pipeline unchanged: edge function → Anthropic → screenplay JSONB in
  `wrap_ups.content`; app renders live; MP4 export post-MVP.
- **Building screen (#618, `docs/design/balloon-loading/`):** while the
  film is made, the player opens on a night sky with the app's balloon
  climbing past clouds and catching polaroids, "Making your film" and a
  small line that changes every 4 s (Gathering your photos → Reading your
  notes → Choosing the best moments → Setting the scenes → Adding the
  music), "Taking a little longer than usual" from 45 s, and "Almost ready"
  only once the server has answered and the phone is preparing the film.
  No percentage. The film loads behind it, held on its first frame; once
  its photos are in (and at least 1.2 s after the tap, so it never
  flashes) the balloon lifts off and the film starts from its first frame.
  Under Reduce Motion the balloon breathes in place and the handoff is a
  0.4 s crossfade. **×** closes it without cancelling: the build carries
  on, reopening picks up where it is, and a film that finished while
  closed opens straight into the film (for 15 minutes, or until the memory
  or its photos change). A failed build brings the balloon down onto a
  cloud bank with "We couldn't make your film" and **Try again**; "Check
  your connection and try again." shows only when the phone is offline.
  A film already loaded (Kept Memory's "Play the film") opens with no
  building screen.
- **Refresh rules (#596, `docs/film-refresh-rules.md`, the source of
  truth):** a draft is rebuilt by code on every open (free: new photos,
  deletions, time changes and "Don't show" show at once). The director (AI)
  looks again on an open only when a note is new, edited, deleted or on
  another day, a photo is new, on another day or has a new caption, the
  film's template
  changed or `DIRECTOR_VERSION` was bumped; at most **3 times a memory and
  12 times a person a day**, the same for everyone. Past that the film
  still updates by code and the AI catches up the next day; the draft
  player's hint then reads "Your newest photos and notes will be fully
  worked into your film tomorrow." (only for the memory's cap, only while
  changes wait). No counters, no warnings. If the limits check fails, the
  AI doesn't run (the film plays by code). A lock keeps two opens from
  both calling the AI; dev Plan inspector re-runs are never counted. Kept
  films are frozen and never use the AI.
- **Small copies (#672):** the Director is only ever given links to a 512 px
  JPEG the app stores beside each photo (`SmallPhotoCopies`), made at upload.
  Before a film is built the app makes the ones still missing (photos from
  before the copies, or a failed upload) for the photos the Director hasn't
  described yet: 4 at a time, for 2 minutes at most. A photo without a copy
  still plays in the film but isn't sent; the photo itself never is.
- **Meet the Storyni Director (#672, STORYNI-DIRECTOR.md §1):** a full
  screen between signing in and Home, with **Turn on** and **Not now**,
  shown once per account: only when the server has no answer for it, so
  accounts from before it see it once too. The check holds the app's start
  for 5 s at most; when it fails (offline) Home opens and the next start
  checks again. The phone then remembers that the account was asked
  (`storyni_director_asked_<user id>`).
- **Profile → FILMS (#672, §6):** the Storyni Director switch, under Your
  plan. On opens the Turn on sheet titled "Turn on the Storyni Director"
  (no film starts); off asks "Turn off the Storyni Director?" with **Keep
  it on** and **Turn off**, one size. An answer that can't be read shows
  Retry, never "off".
- **The Turn on sheet (#672, `docs/design/storyni-director/` §5):** the Film
  button never changes. With the Director off, tapping it on a memory that
  has no film yet opens *"Your film needs the Storyni Director"*: the
  Director at work on a sample memory (`DirectorPose`, a 5 s loop that is a
  pure function of time; Reduce Motion shows the finished page), what is
  sent, Claude and Anthropic by name, the link to *"What exactly is sent"*,
  **Turn on** and **Cancel** pinned below. Turn on saves the answer and
  starts the building screen; Cancel, × or a tap outside change nothing. A
  film already made plays with no sheet. Unlocking a preview asks the same
  way first. If the server refuses while the app thought it was on (turned
  off on another phone), the sheet opens over the building screen.
- **Storyni Director permission (#672, `docs/storyni-director.md`):** the AI
  runs only for an account that turned the Director on. Until then a
  memory's first film isn't made (the server refuses it); a film already
  made keeps playing, with new photos added by code. The app
  asks in three places: after sign-up, on the Film button, in Profile.
- **The film comes from facts, not loose vibes (#507; was #433's vibes
  alone):** first match wins — Romantic vibe → Golden Vows; Nightlife →
  Neon Night (Last Round is paused); **Hiking & camping** → Field Notes;
  **winter** → First Snow (#508): ≥ 30 % of
  the photos show snow or ice, or most photos fall in their hemisphere's
  winter months (Dec–Feb north, Jun–Aug south) at |latitude| ≥ 40° (photo
  GPS, else the picked place) **and** at least 10 % show snow — a mild
  Rome Christmas plays Sky Story. Snow is read from the director's photo
  analysis (an AI description in English, ≤ 12 words — no new labelling),
  and only when at least half the photos have one; everything else → Sky Story, the summer / default film.
  Adventure, Road trip and Wildlife stay as vibes but pick no film (an
  Oman trip in December plays Sunkissed since #551 when it is in the
  tropics (up to 23.5° N), or in winter sun (to 30° with 2+ water
  photos: Muscat in December with beach photos yes, without Sky Story)); their Sky Story still ranks
  outdoor lines first. The route is decided when the draft's film is
  first built and kept (`content.film_route`); it's decided again only
  when the vibes change, or once for drafts routed before #507. Kept
  films never change. The Plan inspector's "Route" line says why, with
  the snow words matched ("Hiking & camping vibe", "Winter: 42 % snow
  photos (snow, skiers)"). The Journal's and edit sheet's "Film style"
  ask the server which film it would play (#628: the same routing, no
  build, no AI, nothing saved), so a warm or wintry trip reads Sunkissed
  or First Snow after a vibe edit, as it plays; while it's asked or
  offline the line is hidden, never guessed. Code decides it before
  the director runs, and the director only fills that film's plan — never
  another film. Under the timeline: "Film style: Neon Night". The chosen
  film always plays: what the director gets wrong is repaired (banned
  phrases out of AI lines, lines cut at a word, a day with one photo joins
  the next), and when
  nothing of it can be kept code builds the same film's plan. Golden Vows
  writes wedding words only when photos or notes show a wedding, else
  neutral romantic lines. A film shows up to 60 photos, and at most 12 of the user's lines — feelings
  first, then lines matching the vibe, then details, generic ones last.
  The Plan inspector shows the film, who planned it and every repair.
  **Save video** (#617, iOS only for launch) saves the film to Photos as
  an MP4 (1080 × 1920, 60 fps, 12 Mbps, with its music). It's in the
  player's ⋯ film options sheet (one row; "Saving · 42%" with the small
  balloon while it saves) and on the film's ending (when a pass of the film
  ends and the controls come back). Only unlocked films save: on a preview
  it opens the unlock sheet. The film holds still behind the save sheet
  (BALLOON-LOADING.md §3): the balloon flies along the path as frames are
  encoded and lands on the check once the video is in Photos ("Saved to
  Photos" · **Share** · Done). Share (#617 PR 4) opens the system share
  sheet with the saved MP4 (`UIActivityViewController`; on iPad it points
  at the bottom middle); the save sheet stays on Saved afterwards, and
  Share and Done wait while the share sheet is open. Share is only there:
  the ⋯ options sheet has Save video alone. Before it starts it asks for
  add-only Photos access ("Storyni can't save to Photos" · Open Settings;
  back from Settings with access on, it starts) and needs free space of
  twice the video's size, at least 300 MB ("Not enough space on your
  phone · Free up about N MB"). A failed or stalled export shows
  "Couldn't save the video" · Try again. Going to the background mid-save
  stops it: "Paused at 42%" · Continue starts again from 0. Nothing is
  cached: the MP4 is a temporary file, kept for Share until Done and
  deleted when the sheet closes (or,
  for a save cut short, at the next launch).
  Saving keeps 3 frames on the GPU at once (`FilmExportSpike.inFlight`,
  #633, on every phone; phones under 6 GB kept 2 until First Snow's
  scene window, #644, #642): the next frames are drawn while the oldest is read back, and
  frames reach the encoder one by one, in order, the same frames as one
  at a time. While it saves, the sheet's balloon draws 30 frames a second
  (`FilmSaveClock`), every frame again when it lands, flies back or waits:
  at the phone's 120 Hz it took GPU time from the export. On Leo's iPhone
  17 Pro Max every film saves in under its own length (Neon Night 0.73×,
  the others about 0.5×). Neon Night's contact-sheet frames and finale
  tiles draw their glow from one baked, nine-sliced image
  (`NeonGlow`) in place of a blurred stroke per tile, on screen too.
  The export report gives the frames in flight and the time waited for
  the GPU, text renders, and the slowest film seconds by stage.
  In the same builds (debug and `PLAN_INSPECTOR`), on iOS, the player's
  **Export test** button (#617 spike) exports the playing film to a
  1080 × 1920 H.264 MP4 at Save video's one quality, 60 fps and 12 Mbps
  (`FilmExportQuality`, the only one since #647), one file per film,
  with the film's music
  as AAC (128 kbps, faded as on screen) and reports
  the export time, time per stage, heat, memory, file size and the
  memory's photo sizes, with Copy report and Save to Photos. Every film
  offers its frames for it (`FilmFrameSource`): any frame at film time
  `t`, painted on its own, with the full particle tier and no Reduce
  Motion, plus its track, scaled from the film's own units to the whole
  1080 × 1920 frame, its text rendered once and moved as an image so it
  never jitters against its label (`FilmTextCanvas`; text that wipes
  something, as Sunkissed's note page's finger-written words wipe the
  fog, is painted normally inside a `dstOut` layer, since a paragraph
  rendered alone into an image erases nothing, #635); an export waits up
  to 5 min for every photo
  (the film on screen starts after 5–8 s without late ones). A step that
  goes 30 s without progress stops the export, deletes the partial file
  and names the step in the report ("Stalled: the music reader …"); the
  report also gives the longest encoder wait.
  Kept films keep their film. The notes below describe each film; where
  they say "the director reads the memory as …", the vibes decide since
  #433.
- **Film length follows the photos (#434):** about 30 s at 15 photos,
  growing evenly to 75 s at 40 or more. Sky Story plays 1 page at 30 s up
  to 5 at 75 s (busy days get extra pages); Neon Night merges chapters
  and, in short films, leaves out a chapter's second moment, then the
  Plan and Note scenes, then extra lines; Golden Vows keeps photo pages
  first, then chapters, the packing card and the carousel last — and its
  heart holds every photo, shown ones too. The app then fits the pages'
  time (Neon Night by whole bars). Words keep their reading time, so a
  film with long notes can run a little over. Kept films keep their
  pacing until "Rebuild film".
- **Sky Story is the default film (#345):** a balloon over a dusk-to-night sky,
  one page per day or group of days (up to 5) — headline, a polaroid fan,
  taped grid or fly-out, the day's note or a short line on the sky — then the
  mosaic of moments; 32.5–75 s, with music (speaker button in the controls).
  Every draft with photos plays it, and so does a film kept as one. Films
  kept before Sky Story, a memory without photos, or any failure while it
  plays fall back to the classic film above.
- **Golden Vows (#346):** an ivory-and-gold wedding album for memories the
  director reads as a wedding, engagement, anniversary or date night —
  invitation, a packing card (checked checklist items, else planned
  quests), photo-with-note pages (notes only in the user's own words:
  caption, else an exact excerpt of that day's note), chapter pages, a
  carousel, every photo forming a heart that lifts off as the Storyni
  balloon, then the Storyni ending; 70–83 s, with its own music. It plays
  before Sky Story; any failure hands over to Sky Story, then the classic
  film. A film kept as Golden Vows stays one while its section still fits.
- **A film's hand-over is logged (#632):** when any film crashes while it
  plays and hands over to the next (a template → Sky Story → the classic
  film), the app logs it and inserts a `client_events` row: the memory,
  the film that failed and the one that took over, the error, the top
  of its stack, the app version and the phone's model. Nothing changes
  on screen; the log never holds up the hand-over, and one that can't be
  written (offline, signed out) is only noted in the app's log. No
  third-party service.
- **Neon Night (#363):** a beat-synced party film for memories the director
  reads as a party, rave, club night, festival, concert or night out —
  ignition, the neon balloon sign, "Tonight's plan" (quests with a time;
  only with 3 or more),
  1–5 chapters by time (card with the user's own line, then 1–2 moments:
  split, burst or a timeline of 5–8 photos; no peak since #386; small
  chapters merge into fuller ones, and the card shows its own photos so
  nothing repeats — #390; zooms and timeline labels show the photo's
  caption, the time only without one — #387), the note written out in neon, a heart
  of every photo and the end card with real counts. Music (#388):
  "Melodic Techno 04" (128 bpm) as one continuous track from its
  2:07.625 downbeat, so it never stutters at joins; the film runs on its
  beat (it was Summer Party, cut into pieces to the film's length). Times are the phone's local times. It plays after
  Golden Vows and before Sky Story; any failure hands over to Sky Story,
  then the classic film. **Reduce flashing** plays its softer version.
  Kept films follow Golden Vows' rules.

- **The real story (#398):** the director reads every note whole and
  each photo's logical day. Neon Night gives a memory over several days
  one chapter per day (after midnight belongs to the evening), and each
  chapter up to 4 of the notes' most specific lines — exact words, cut at
  sentence or clause ends, each tied to its photo; generic summaries lose
  to a real detail. Everything plays in time order. Drug references and
  swearing never become a headline, title or the note scene. The plan
  inspector shows each chapter's days, photos, lines (score, director or
  code) and the lines left out. **The film plays them (#416, #426):** a
  chapter card types its first line; the others play inside the moments,
  on their own photo (else the moment photo nearest in time, one without
  a caption first): a timeline's lit photo zooms in with its line under
  it — or its caption — for the reading time; a split or burst shows it
  under the photos. No separate Lines scene, so no photo plays twice; a
  line no photo is left for is left out, and the Note scene is left out
  when its line already played. **A day in parts (#426):** a long day
  breaks into chapters at its long breaks (2 h or more, each part at
  least 4 photos, up to 5 chapters in all; a part the director didn't
  title is titled by its place, else its first photo's time), and inside
  a chapter the card opens with its earliest photos, then each moment
  takes the next stretch — nothing goes back in time. **Sky Story and Golden Vows
  (#419):** a Sky Story note page shows the best lines of its days' notes
  (about two per page, in the notes' order) instead of the note's first
  sentences, continued over the day's pages; with nothing specific the
  note plays as before. A Golden Vows photo page without a caption or a
  director's line gets its day's best line — from a note on that photo
  first — never one another page already shows. **Per page (#422):** a
  day spread over several Sky pages puts each line on the page whose
  photos are nearest it in time (the rave note on the rave photos); each
  page shows its own lines, nothing flows over. Sky Story uses logical
  days too (the night is the evening's), and a page with time to spare
  deals its photos slower — up to 1.2 s apart, over about half the page —
  instead of all at once and a long hold; the note's timing is unchanged.
- **Neon Night deals its own scenes (#444):** one chapter per logical
  day (parts at 2 h breaks while ≤ 5), never fewer for a short film —
  a short film shortens scenes instead (a chapter's two moments become
  one; then the Plan scene goes; the Note scene stays). Code deals each
  chapter in time order, whatever the director said: the card shows the
  first 4–6 photos in a full grid (1–3 side by side, 4 squares, 5–6 a
  mosaic); the rest make one moment, two from 6 left (split at the
  longest gap) — 3–4 photos within 2 min a burst, else a split (4 as a
  2 × 2 grid), 5+ a timeline of up to 8. A day of up to 6 photos is
  its card alone. Every card zooms up to 2 photos — captioned ones
  first, then the best hero score (#446); a zoom holds a caption up to
  ~4 s, and a longer caption is never zoomed: its photo plays in a
  moment, which holds it for its reading time. The time shows only for
  a photo without a caption. When a moment can't hold all its photos (a timeline
  shows 8), the lowest-rated go to the heart — Always picks, then captioned
  photos, then the best hero scores stay, wherever they fall in time (#446). A card's
  time range is its own photos'. Director lines that differ only in
  case, spacing, punctuation or ё/е take the note's exact words; a line
  plays over its own photo (brought into a moment); the Note scene
  falls back to code's best unused line; a headline too long is
  dropped, never cut. The director re-runs when it hasn't seen every
  film photo (since #596: on any new photo, within the day's budget). The
  storyboard shows "N / M photos shown in scenes".
- **Neon Night pacing (#448, after the ADE storyboard):** a chapter of
  up to 4 photos is its card alone; 5–6 photos are a card of 3 and a
  moment, so the film never plays five cards in a row; bigger
  chapters keep cards of 4–6. A long caption sits on its card unzoomed
  and never pulls photos off it. A timeline holds at most 6 photos. A
  moment shows at most 3 captions or lines (a line, Always, captioned,
  then hero score) within ~12 s; its other photos play with no label.
  Every card zooms up to 2 photos (captioned first, else the best hero
  score), each about 2.4 s. A Neon film may run up to 75 s, a hard max,
  whatever its target; only past that it gives up, in turn: words per
  moment (3 → 2), two moments for one, the Plan scene, long card lines,
  then zooms (2 → 1, never none) — never a chapter, the Note scene or a
  chapter's line. A card without zooms (older content) types its line
  from beat 2.
- **75 s as played (#450, after ADE ran 85 s on the phone):** the app
  measures the film on the player's own timeline and holds it to 75 s,
  trimming in the same order (the last chapter first). Past those five
  steps it has two more, so the limit holds: a card's zoom takes its
  quickest photo (no caption first), then a moment's words 2 → 1. Every
  card zooms; a photo whose caption is too long to read zooms with no
  label, never the time. The storyboard shows "max 75 s". A director
  title stays only on the chapter it was written for (most of its photos
  shared), whole — too long means a fallback — in the notes' language
  (≥ 70 % one script) and never the headline; else the place, a line of
  the part's notes, then a caption. Card lines: the most specific first,
  never a generic one while a specific is left ("woke up", "had
  breakfast" are generic), no trailing comma, and only from a note on
  the chapter's photos or written from 30 min before them to 90 min
  after (no landing note over the departure photos). Every chapter with notes shows its best line (a clause of it
  when the line is too long for the card), the Note scene plays a line
  nothing else shows, and no line plays twice. Titles: the director's,
  else the place, a caption, the part's notes, else "Day N" — never a
  clock time, never in another language than the notes. The user's own
  captions and lines show as written, profanity too; the filter stays
  for titles, the headline and the Note scene.
- **Neon Night: code cuts, the director picks (#454):** code makes the
  whole film — chapters by day and by part of a day, every scene's
  photos and its length — and lists the words that could go in each
  place (the Note scene, each card, each moment, each title, the
  headline). The director only chooses from those lists; it may write a
  title of its own (a place, event or key moment, ≤ 22 characters) or
  the headline (upbeat, ≤ 18), in the notes' language. Anything it gets
  wrong takes code's best choice instead — nothing is rewritten. A note
  belongs to its photo's chapter, else to the part of its day nearest to
  when it was written ("вчера…" to the day before); every note without
  drug words can play somewhere. Card lines fit the card's photos.
  Titles name things, never half a sentence; the headline is never a
  complaint or a first name alone, and may name what a title names. No
  words show twice in a film. The Plan inspector lists
  every place's choices, what the director picked and why something
  else plays.
- **Neon Night on the phone (#456, after ADE ran 77.4 s):** the film is
  measured with its own fonts, as the phone lays it out (tests used to
  measure in a test font, where a long line didn't fit and its reading
  time went uncounted). Past every earlier step, a moment's line becomes
  its first short clause, then goes. A line plays only in the scene its
  note belongs to — the scene of its photo, else the one whose photos it
  was written among (most of them within 90 min, then the nearest) — so
  the airport line types on the airport card and the landing line plays
  over the Amsterdam photos; a scene with no line of its own shows none.
  A card's line may be up to 72 characters. A captioned photo never shows
  its time (its caption or nothing); every moment with captioned photos
  shows one (Always first, then the best shot), even when trimmed for
  length — its line is shortened, then dropped, before that caption goes.
  A moment holds longer for the film's length by at most a bar a photo
  (a line still gets its reading time).
- **Neon Night pacing (#473, after ADE on the phone):** a card's time
  is filled with zooms — after its own 1–2, every other photo whose zoom
  (about 2.4 s, longer to read a caption) still ends inside the card, in
  time order — so a long line shows more photos, never a still grid; a
  card is never longer for it. The zoom flies to a 760 × 760 frame above
  the typed line, which it never covers, with its caption in a band
  between the two. Never three scenes of one kind in a row: when three
  cards would follow each other, the Note scene plays between them
  (never before its own chapter); when that's not enough, a card-alone
  chapter of 3–4 photos plays as a card and a split or burst of its last
  2 photos (about 4 s more; the 75 s limit trims as usual). ADE now plays
  card · card · Note · card at the end.
- **Last Round (#476, player only):** a bar / pub night film over a
  bar photo (`docs/design/last-round/`) — a neon balloon and the title,
  "Tonight's specials" (quests with times, ticked when done; only with
  quests), per chapter a chalkboard card ("Round one", a contact sheet,
  a receipt tab "CH 01/03 · place · from–to", the chapter's line typed
  on a strip, zooms with the caption on the print) or, for a middle
  chapter, the wall of shame, then up to 2 moments (a torn split, a
  burst of prints slapped down, a strip along the counter with times
  circled, a doodled peak), the note printed on a check with a phrase
  circled, the prints forming the balloon as two pints clink twice, and
  an ending receipt (places · photos · notes · hours out, a quote, a
  balloon sticker, Storyni, the first name and month). Built to the
  prototype (`last-round.jsx`: colours, fonts, beats, motion, the photo
  grade). Captions over times; never "…"; never 3 scenes of one kind in
  a row; at most 75 s, or 4 s a photo when less (`LrFit`, measured on
  the real fonts). Reduce flashing halves the drift and softens every
  flash. No music yet (silent on a 120 bpm clock). Which memories get
  it, and its content, come with the companion issue; for now it plays
  from the Plan inspector's preview.
- **Field Notes content (#495; the player is #494, below):** a
  hand-kept trail journal (`docs/design/field-notes/`) for Hiking &
  camping memories (Adventure, Road trip and Wildlife until #507). Code cuts it, the director picks its
  words, as the other films. **The cut:** one day group per Journal day
  (past 5 days, pairs of days, at most 5 groups); **route** when the
  memory spans 2 or more places, else **camp**. Places come only from
  the user: a photo's place, else the picked place near its photos; GPS
  alone counts a place but never names one. The day groups' stops are
  for the route map only; the opening's and closing's **places count**
  is the distinct places of the photos (#494) — each photo's typed place,
  else its GPS (the picked place's within 50 km, else one place per
  10 km), as the Countries count reads them (#487). Per group: a day page, a
  clothesline of 3–5 photos (8+ photos, never two groups in a row), the
  hours as scenes — a picnic-blanket board (4+ photos in an hour), a film
  strip (a burst), a campfire (an evening hour) — and strong single
  photos as a hero, or a lake hero when the analysis saw water or
  mountains. Every day group shows at least one moment. One field-notes
  page for the best note, in its own day's group; a film roll at 40+
  photos; a mosaic of every photo; the closing card. **Timing:** 96 bpm,
  words at their reading time (0.8 s + 1 s per 12 characters), between
  46 s (up to 20 photos) and min(75 s, 40 s + 0.9 s a photo); past it
  optional scenes go in the design's order, then day pages and
  clotheslines shorten. The design's rhythm rules are checked on every
  cut. **The words:** day titles (the place in a camp film, else the
  director's own or a phrase of that day's notes, only when the photos
  show it), clothesline titles, the clothesline and campfire lines and the
  note page — each line only in the scene its note belongs to, no words
  twice. The Plan inspector shows the cut, route or camp and why, "N / M
  photos in scenes", the trims, the notes shown nowhere and the rule
  checks.
- **Field Notes plays (#494):** the app plays the server's cut as sent —
  its scenes, beats, words and photos — ported from the design's engine
  (`field-notes-engine.js`; the engine wins over the spec): the opening
  print pinned to the trailhead sign, the plan with pencil ticks, the day
  pages (a route drawn on the painted map with the balloon, or the camp
  in the day's light), clotheslines panning past, the hero and lake
  heroes, the blanket board, film strips, the campfire, the film roll,
  the field-notes page in fountain-pen ink, the mosaic ridge as dusk
  falls and the balloon rises, the closing card. Every position is a
  fraction of its background (Green season; Sun and Frost later), a
  photo's shape is measured after its EXIF rotation, and every frame is
  the same on every render. It plays before Sky Story, which takes over
  if it fails. Its fixed words (DAY 3, The plan, ROLL 01, counts, dates)
  are in the notes' language. The plan lists timed quests by day and
  time, then the untimed ones in the user's order. Held on the player's clock to min(75 s,
  40 s + 0.9 s a photo), and at least 46 s up to 20 photos (`FnFit`).
  Reduce motion (the phone's) holds the camera, sway and drift still.
  Music: "Folk Hip Hop" (vibehorn, 99 bpm) as one continuous cut from
  its first downbeat; the film runs on the track's beat (the server's cut
  plays as sent, every scene ~3 % quicker), speaker button in the
  controls. The Plan inspector copies its
  storyboard and previews the design's example memories.
- **Field Notes after Thorofare (#500):** a 15-photo memory played 7
  photos in scenes, four single photos in a row and one note line. Now a
  film under 30 photos shows every photo in a scene (bigger ones at least
  70 %, the roll taking photos no scene shows), not only in the mosaic. A
  day of 4+ photos spread over 2+ hours plays a clothesline of its
  progression, below 8 photos too (never two days in a row). A day's
  single photos that no hero takes make a film strip of the day, not only
  within 10 minutes; at most 2 heroes in a row. No photo plays in two
  scenes back to back: the field notes page shows its note's photo, and a
  hero of that photo takes another or gives way. Every day with notes
  shows a line besides the note page — on its clothesline, campfire, or
  written under a hero whose photo has no caption — unless every line of
  its notes already plays.
- **Variety first, every film (#503, after Thorofare again):** where a
  group of photos fits several scene types, the film plays the one it has
  used least so far, so it shows each fitting type once before repeating
  one (ties: the film's own preference; never the same type twice in a
  row while another fits; each type's own limits still apply). Field
  Notes: a day of 4–6 lone photos spread over the day is a clothesline, a
  picnic blanket or a film strip alike; an hour of 4+ photos a blanket or
  a strip; the day's loose photos strips or boards; a strong water or
  mountain shot a lake hero or a hero. Neon Night: 3–4 photos within
  2 min a burst or a split. Golden Vows: a page of prints A (wide first),
  C (wide last) or B (tall first). Sky Story: a page between the first
  and the last taped (2+ photos besides its hero) or a fan. Last Round: a
  middle chapter's card the wall of shame (4+ photos) or a chalkboard;
  the moment that breaks a run of cards taped prints or a pile. Thorofare
  now plays a clothesline, a blanket and a strip, 15 / 15 photos.
  **A hero's line belongs to its photo:** its own note, else one written
  within 90 min of it — and a line naming a part of the day ("Sunset that
  evening…") goes only under a photo from that part, else nowhere. The
  rule drops the line, never the scene: the hero still plays, with its
  caption, else its time and place.
  **Titles are names** in every film: no verb fragment ("found a way
  through") and no exclamation ("Wow"). The Plan inspector lists, per
  scene, which types fitted and why this one ("Scene variety"; Sky Story
  per page).
- **Words that read as sentences (#505, after Thorofare on the phone):**
  a line in Field Notes and Sky Story opens its sentence (past a leading
  "and" / "then"), with a capital, or with its subject ("we laughed…" in
  a dictated note) — never mid-sentence on a verb ("found one of the more
  stunning night skies…"), and never stopping on "and" or a bare number.
  "…out.The…" typed without a space is two sentences. A Sky page never
  shows two pieces of one sentence, and one note's lines keep its order.
  A headline the director writes is a name (never "found a way through",
  never "Wow"). A Field Notes day page is never blank: without a usable
  title it shows the day's place, then the memory's name. **Sky Story
  toward its target:** past its target length, a page with two lines
  gives its longest one a shorter clause that still reads as a sentence,
  else its second line — only while that shortens the film, and never
  below a line a page (the target is a goal: 15 photos may land near
  40–55 s). The Plan inspector names each step and fallback.
- **First Snow content (#508; the player is below):** a quiet
  winter film (`docs/design/first-snow/`) for memories the routing reads
  as winter (#507). Code cuts it, the director picks its words, as the other
  films. **The cut** (a port of the design's `engine.js` planner):
  chapters by Journal day (a one-day memory in parts at its 2 h breaks,
  each part 4+ photos, up to 3); a day transition per chapter —
  **footprints** pressing the route when the memory has 2+ places, else
  **snowfall**; the plan when there are quests (up to 8, timed first);
  moments split at 45 min gaps, each a hero, frozen photo, pair, icicle
  line, scattered prints, frosted window, film strip or warm evening
  (evenings), variety first; at most 3 reveals, never two in a row; the
  note page once, on its note's photo; the snowflake finale holds every
  photo. Under 30 photos every photo plays in a scene, else at least
  70 % (montage strips take the rest, each in its own chapter: a day
  transition always opens its chapter, and no scene shows another
  chapter's photos). **Timing:** 92 bpm, at most
  55.5 s up to 20 photos (up to 57.6 s when that is what lets every photo scene type play once, #544), else 75 s; past it lines give way, then photos
  down to the coverage rule; when no cut fits even so, the last resort
  shortens the plan a quest at a time (not-done ones first, the latest
  first, then done ones) and drops it only when one quest still doesn't
  fit, then shows photos below the rule — the inspector says so
  ("Coverage below rule: 26/30, film too long"). A short film stretches
  toward its floor by up to ×1.35. **The words:** the note page (the strongest
  note, whole when it fits), a line per photo scene (only in the scene
  its note belongs to) and chapter titles; no words twice. The Plan
  inspector shows the cut, footprints or snowfall and why, the cuts it
  tried, the trims, the reveals and the rule checks.
- **First Snow plays (#508):** the app plays the server's cut as sent,
  ported from the design's engine (`engine.js`, its plate scenes): the
  memory's name written in the frost (frame 04), the list finger-written
  on a frosted pane and wiped where done, day transitions pressed into
  snow (snowfall) or the trail walked step by step past its places
  (footprints), the hero in an ice frame that cracks and shatters, the
  frozen photo, the pair, prints scattered on snow, the icicle line, the
  film strip, the frosted window, the note page, the warm evening, the
  snowflake of every photo and the ending pressed into clean snow with
  the Storyni signature. Every frame is a pure function of film time
  (seeded like the engine, so an MP4 can render frame by frame); its
  fixed words (Day 3, counts, dates — Russian months and plurals) are in
  the notes' language, on bundled fonts with Cyrillic; words get smaller
  or more lines, never "…". Reduce motion (the phone's) holds pushes,
  drift and turning still, ice only fades and snow falls at half speed.
  Music: "Acoustic Folk" (Pixabay, #592) at its natural speed, on the
  film's own 86–92 bpm clock (cuts aren't tied to its beats), speaker
  button in the
  controls; held to its limit on the player's clock (`FsFit`). It plays before Sky Story, which takes over if it
  fails. The Plan inspector previews the spec's examples and shows a
  First Snow card (footprints or snowfall and why, reveals, photos in
  scenes, trims, the cuts tried, the last resort, rule checks).
- **First Snow v2 motion — layers, camera, per-scene motion (#544, part
  A; the balloon flights, themed transitions and the performance pass are
  part B; design `docs/design/first-snow/v2/`, the v1 folder is marked
  SUPERSEDED):** motion only — scenes, words, rules and the 75 s limit are
  unchanged. Every scene has a camera (`FsCamera`: start → end over the
  scene, a 0.8 % bump on every bar, held inside the plate's edge) and
  every plate, free photo and snow layer moves with its own factor. An
  always-on **ambient layer** (`FsAmbient`): snow in three depths with
  parallax (slate-blue shadow + white core on bright plates, white on dark
  ones), gusts on about 30 % of bars (closed-form wind, so every frame is
  still a pure function of film time), a light sweep every 8 beats, beat
  glints and breath blooms on glass. Per scene: the glass balloon rises
  into the opening, footsteps stamp in on the half beats with a powder
  puff, words pop in, the hero's reveal is shorter (cracks b1, shatter
  b1.5–2.1), prints slide in across the snow and land with a puff and a
  groove (pair, frozen, scattered), icicle prints drop onto their pegs
  and swing, the film strip advances one frame per step, a finger wipes
  each window patch, the note page's line is written in 2 s, warm prints
  fall like snowflakes, the finale's arms spiral in two per beat and the
  ending is pressed word by word. **The film strip is longer:**
  2 + (n + 5) · step beats (step 0.5 b from 5 photos, 0.75 b for 3–4);
  the edge function's cut uses the same length (`fs_skeleton.ts`).
  The label strip under a frozen print is never empty (no label, no
  strip; text 30 → 20 px). **Reduce Motion** keeps every scene's v1
  version. **Particle tier:** the phone's, from its memory
  (`FilmEffectTier`, #634: light under 6 GB of RAM), never per frame; a
  saved video always uses full quality.
- **First Snow v2 motion, part B — balloon, transitions, tier (#544):**
  **Themed transitions** replace the crossfades; the cut is always on the
  new scene's first beat. Into a day transition a **snow gust wipe**
  (feathered edge, fog band, gust streaks, a 900 px/s gust that blows the
  snow); out of a hero, frozen photo or pair an **ice shatter** (cracks, a
  flash, 33 shards of the old frame falling — the outgoing frame is
  recorded once per transition); into a window, the note page, the list or
  the ending a **breath fog**; into a reveal or the finale a **frost
  creep** (frost grows in from the edges, melts out from the centre with
  drips); never the same type twice in a row. **The balloon** flies across
  every scene change (not into the ending), alternating direction; the
  opening's balloon hands over to the first flight and the last flight
  climbs the footprint trail in the ending. **One switch**
  (`FsMotionSwitches.flights`: `all`, `daysAndEnds`, `off`) limits the
  flights to the opening's handoff, the day transitions and the last
  flight, or removes them. **Reduce Motion:** every transition is a
  ½-beat crossfade and there are no flights. **Particle tier:** the
  phone's, from its memory (`FilmEffectTier`, #634; it was timed from a
  dozen of the film's heaviest frames until then), never per frame; a
  saved video always full.
  **Music:** (the placeholder bed of #544 is replaced by #592's
  track.) **The list's calm tail:** once the
  last quest is written, a draught of slate mist bands crosses the glass
  for 1.5 beats (not in Reduce Motion), so no stretch of the film stands
  still for more than 1.5 s.
- **First Snow after Lapland (#512, the first real memory: 17 photos,
  4 days):** the note page writes the strongest line **in full** — a
  whole sentence of a note, or the whole note, up to 3 lines (about 96
  Latin or 82 Cyrillic characters), never a clause — with its reading
  time; other lines give way first. **No scene below its photo
  minimum** (no film strip of 1 photo with 4 empty frames, no frosted
  window of 1): a leftover photo joins a neighbour with room, plays as a
  type it fits, or rebalances with the reveal before it (a pair and one
  photo become an icicle line); a scene past its maximum plays as a type
  that holds it, else splits. In a film of up to 29 photos a scene type
  that holds the whole moment comes first, and two lone evening photos (the
  18:30 sauna, the 19:30 cabin) are one **warm evening** that never
  merges into the day. Titles never end on a linking word ("Lake until")
  or a present-tense verb ("Snow look", from "Trees under the snow look
  like ghosts"), in every film. **Sky Story** puts each chosen line of a
  page on its own row, so two notes never read as one sentence
  ("…first kilometre I cried a little.").
- **Sunkissed (#551):** a warm-weather film (`docs/design/sunkissed/`),
  content from the server (PR 4) and played by the app (PR 5).
  **Routing** (after winter, routing version 3): most photo days in their
  hemisphere's summer at under 60 degrees of latitude, or the tropics (up to
  23.5 degrees) in any month, or winter sun (up to 30 degrees, any month, with
  2+ photos that show water); photo GPS first, else the picked place; no
  position, not warm. On since the player shipped
  (`warm.enabled`; off, a warm memory plays Sky Story). **The cut** (`sk_skeleton.ts`):
  opening, the quest list (with quests), a day page, then the middle scenes of
  the design's reference plans by size (hero, water, rack, pair, note,
  montage, route, night), the finale, the ending; the water scene needs 2+
  photos that show water, the night scene 2+ photos from 19:00, the route
  page 2+ places, the note page a line that reads within 12 beats. A photo
  crosses at most one cut (the last fresh photo of a scene opens the next
  one that takes it), the balloon crosses finale to ending, never the same
  type or transition twice in a row, 3 reveals at most, never adjacent. 100
  bpm, 42 to 75 s; under 30 photos every photo is shown, else the film aims at
  5/6 fresh and the finale's ring takes photos no scene showed first. **Words:**
  all the user's, by code: name, dates (month names from the language's
  locale), quests, one whole note line, captions or places. The Plan
  inspector's checks list every rule.
  **Plays** (`SunkissedCanvas`, the design's `engine.js` ported): the
  server's cut as sent on one 540 x 960 clock at 100 bpm; every frame a
  pure function of film time; no frame before the plates, sprites
  and photos are decoded (at most a few seconds); it plays before Sky
  Story, which takes over if it fails. Music: "Afrobeat" by kiravale
  (Pixabay, #571; was a placeholder plucked bed), 106 bpm at its natural
  speed while the film keeps its 86 bpm clock, so cuts aren't on the
  music's beats; speaker button in the controls. **Particle tier:** full or
  light, the phone's, from its memory (`FilmEffectTier`, #634: light under
  6 GB of RAM; a saved video is always full). **Reduce Motion** (the phone's): cameras held, ambient
  layers and grain still, the balloon parked, every cut a half-beat
  crossfade, no photo flying across it.
- **First Snow, slower (#557):** the planner picks the film's tempo
  once: 86 bpm (~0.7 s a beat, Sunkissed's), else 88, 90, then 92 (the
  tempo before), the slowest where every rule holds — every photo under
  30, 70 % above, 75 s, variety and the rest — so no rule is relaxed. Of
  200 random winter memories, 153 play at 86, 14 at 88, 11 at 90 and 22 at
  92. The app plays the film at its own tempo and the placeholder track
  (92 bpm) at film bpm / 92, its pitch kept; transitions are counted in
  beats, so they slow with it. Sunkissed stays at 86 bpm: all 200 random
  warm memories keep every rule at it.
- **Sunkissed after the Oman phone test (#557):** **slower**: 86 bpm
  (~0.7 s a beat, was 100 / 0.6 s), 1.2 s transitions (were 1.0 s), the
  placeholder music regenerated at 86 bpm; still at most 75 s. **Each scene
  type plays once**, except the day pages (day and route repeat to hold
  more photos) and the note page — up to 2, from different notes, at least
  3 scenes apart, when the second still fits 75 s and the coverage rule.
  From 30 photos, a repeated day page starts with fresh photos (no carried
  one) to keep 70 % shown; the coverage rule comes before a long note
  line (a shorter one plays, else no page). **More of the notes:** the day
  pages, hero, pair, water, night and rack may each write one line of a
  note in Caveat (at most 2 wrapped lines, written on, moving with the
  scene's camera): a clean sentence or clause of up to 56 characters, of a
  note written on one of the scene's photos or on one of their Journal
  days — never another day's — and readable within the scene; each line
  once, spread over the notes, never a piece of a note page's text. Oman
  (Arabic retreat): 1 note line before, 7 after. **A carried photo arrives
  settled:** the scene it lands in draws it from the end of the transition
  window where the flight set it down — no rise, drop, develop or pop
  again (the day page replayed its rise), its caption the place the
  flight wrote; on the note page the print sinks into the drink over
  0.8 s. **Words in the safe area:** free-standing words (titles, stop
  labels, note lines, the quest list, the ending) stay within x 0.12–0.88
  of the screen, smaller or moved in; a print's caption shrinks to its
  print. A route stop is labelled with its place, else a caption of at
  most 22 characters with "…", on the side of the stop away from the
  edge; a photo carried in never repeats the caption the scene before
  showed. **Note page drips** run only under the note's last line. **The
  montage** fires its first flash at 0.3 s. **Plan inspector:** a
  Sunkissed card from the film's own content (scenes with photos, words,
  carried photo, transition and band; checks; why feature scenes are in;
  the device's particle tier), flagging a director record from another
  film as stale.
- **Sunkissed: chapter openers, the director picks (#559, after Oman
  showed fewer notes than its Sky Story):** each day page (day and route)
  opens a chapter: a small "Day 3" / "Days 4–6" (RU "День", "Дни"), a
  large title from that day's notes (else a caption, then the place, else
  the label alone) and up to 2 lines of those days' notes, written on one
  after another with the scene's motion — on the sky plate centred
  (title at y 0.20, lines from 0.27), on the envelope at x 0.14 under the
  label, ending above the first stop (the prints and stops sit lower, the
  envelope's camera pans less, so the words stay in view and never cover a
  print). The hero's and pair's prints may carry a line of a note about
  that photo instead of its caption or place. **The director picks**
  these words and the note pages' by id from code's candidates (only the
  user's words, only that scene's days' notes; ids only, as Sky Story);
  without its picks code takes its top candidates. Short dictated lines
  stay; lines of one word are skipped. Oman (Arabic retreat): 7 note lines
  before, 14 after with code's picks (4 chapter titles from the notes, 5
  opener lines, 4 scene lines, 1 note page). The Plan inspector's
  storyboard shows each opener and marks every word `[director]` or
  `[code]` (with both counts in its header). A page's only line may run
  to 56 characters and starts writing earlier (0.6 s), so a short day page
  still reads it; with two lines each stays within 44.
- **Sunkissed follows the trip (#562, after Oman played Day 3, Day 3,
  Day 4, Days 4–6, …, Day 2):** the film is cut into Sky Story's chapters
  (Journal days in order, neighbouring days grouped past 5, a long day in
  parts at its 2 h breaks), each opened by one day page (day or route) and
  followed only by its own scenes; the opening, finale and ending stay.
  Water and night play in the chapter with the most water / evening
  photos, and every chapter but the last gets a feature scene. A photo is
  carried only within its chapter and only into a scene it suits (a
  water photo into water, an evening one into night); the cover crosses
  into the first day page only when it is from that chapter. When 75 s
  can't hold every chapter's rules, neighbouring chapters merge, as Sky
  Story's. Words stand alone (no line opening on "He…", "That…", "Он…"),
  a chapter's title comes from its days' notes first (the fullest day of a
  grouped chapter), and no text shows twice on a page. Oman: Days 1–2,
  Day 3, Day 4, Days 5–6, Days 7–8 — 74.7 s, 45 / 62 photos.
- **Every film follows the trip (#561, after #563):** a photo counts as
  shown only at ≥ 15 % of the frame's width for ≥ 1 s (Sunkissed's
  finale rays yes; Sky Story's mosaic, Golden Vows' and Neon Night's
  hearts, Field Notes' mosaic and First Snow's snowflake no; the roll
  its first 12). **Neon Night:** the Note scene plays in its own
  chapter; never the same scene type twice in a row (was never 3); a
  card holds at most 4 photos, the rest moments alternating a timeline
  and a split or burst, as many as every photo needs (under 30) or the
  chapter's 70 %; for 75 s, two moments become one last. **A day in
  parts** says when: "Day 1 · morning / afternoon / evening" (by most of
  its photos: before 12, 12–17, from 17) — Sky Story's eyebrow and
  fallback headline, First Snow's day transition, Sunkissed's opener,
  Neon Night's and Golden Vows' fallback titles. **A caption once per
  scene:** a later print with the same caption shows its place, else
  none, and never its scene's title or lines (First Snow, Field Notes,
  Sunkissed; a Neon card's twin zooms quiet). **No title or headline is
  its scene's line again**, nor a phrase of 3+ words of it. **Field
  Notes** drops the plan as its last resort past 75 s.
- **Shown and featured (#564, after #561's 15 % rule):** a photo is
  **shown** at ≥ 5 % of the frame's width (mosaic and heart tiles
  count), and the coverage rule counts shown photos (every one under 30,
  70 % above); at least min(n, 20) photos are **featured**, at ≥ 15 %
  for ≥ 1 s. Sky Story's mosaic and Neon Night's heart now use 54 px
  tiles (the balloon: 116 tiles in 11 columns and a 3 × 2 basket, was
  250 of 36 px; the heart: 137 cells, was 222 of 40 px), so every photo
  in them is shown. **Neon Night's 2-photo days:** before a chapter that
  opens on a card, a split alone with no card, the chapter's title as its
  label; when that would follow another split, the day joins a
  neighbouring day's chapter (the smaller neighbour first, as Sky Story
  groups days), so no scene type plays twice in a row. For length, two
  moments become one a pair at a time. **A title nothing fits** is the
  chapter's place ("Куко Unreal", from its photos' place or a name in a
  title candidate), with the day label small above it (Neon Night's card
  shows "ДЕНЬ 1 · ВЕЧЕР" in place of "CH 03/05"); the day label alone
  only without a place (Neon Night, Golden Vows).
- **The film contract (#561):** one test runs every film's planner (Sky
  Story, Golden Vows, Neon Night, Field Notes, First Snow, Sunkissed) on
  the same memories (Oman, ADE, Budapest, Lapland, the specs' examples,
  200 random) and checks the shared rules: days in order, one day page a
  chapter, nothing from another chapter, no text twice in a scene, 75 s,
  coverage, variety, reveals. Known failures of the other films are listed
  with their follow-up (`tools/film_contract_report.ts` prints them).
- **Sunkissed's day sky, props and better note lines (#569, after the
  Arabic retreat phone test):** **the day page's sky is drawn**, not plate
  03: a smooth vertical gradient per grade (plate 03's colours times the
  grade's SUNKISSED.md gradient and darken), thin cloud wisps drifting as
  before, the sun's disc and a soft glow, all vector, so they stay sharp at
  any zoom; no round blobs. The noon sun sits top right (0.86, 0.06), clear
  of the day label, title and lines; the grain over the sky is 0.05 (0.10
  elsewhere). **Props move with their plate:** the sunglasses, lemon, iced
  coffee, camera and candle have depth 1.0, so they stay on their baked
  shadows and rings; their own motion (glints, the drop, the flicker)
  stays. **Note lines, every film:** no line is a stutter ("It's it's
  really nice."), empty praise ("It's really nice.", "you look nice",
  "Было хорошо.") or under 4 words without a name ("Habibi in da house",
  "Muscat at night" stay); a long sentence also offers its start cut at a
  clause (comma, "and", "where", "because"…, ≤ 56 characters: "My friends
  invited me to their house") and a later clause that opens on its subject
  ("I've never seen anything like that."), the user's exact words; a line
  about a person, a place, an activity or a meal ranks higher (still under
  feelings and the film's vibe). A Sunkissed note page carries in a photo
  of its note's day (the scene before shows one when its chapter has one),
  and an opener's lines prefer the day its prints show. Oman: the Days 5–6
  opener writes "My friends invited me to their house"; the warm-water
  note page shows a Day 5 photo (was Day 6's house). Plate 03 is deleted;
  noon is its own sky, clear blue to cream and gold. An opener's and a
  scene's line prefer words its chapter's photos show and never send the
  trip somewhere none of them shows ("…go visit body shop." under a
  canyon; a name such as "Wadi Shab" stays). Drafts re-ask the director
  once (`DIRECTOR_VERSION` 18).
- **Sunkissed: props baked in, the pair camera, the Storyni mark (#594,
  after the phone showed a doubled iced coffee):** plates 01, 06, 08 and 11
  are the originals **with their props in** (sunglasses and lemon, iced
  coffee, camera, candle): no cut-out layers. Their own motion is drawn over
  them through the plate's camera: a glint across each lens, soft glints on
  the three ice cubes at each clink, the condensation drop running down just
  inside the glass's wall, the camera's film wheel, the candle's flame and
  light pool. **The pair scene's camera** keeps plate 06's top edge at the
  screen's top (the glass runs off the art's top), pushing in 1.06 → 1.12
  while it pans across the table, so the glass, both prints, their
  captions and the note line stay in frame. **The ending** hands off: the
  Sunkissed balloon rises into the dusk and dissolves, the shared Storyni
  balloon mark (`film/marks/balloon_mark.dart`, Golden Vows' end mark, in
  Sunkissed's coral and gold) rises into its place with a soft glow, and
  "made with Storyni" writes on under it.
- **Sunkissed's memory (#634, after 1.2–1.8 GB on Leo's iPhone 17 Pro
  Max):** a film decodes only the scenes around the one playing: the one
  before, this one and the next two, wrapping round for the loop
  (`SkImages.prepare`); the first frame waits for the first four only.
  Save video awaits each frame's scenes before painting it
  (`FilmFrameSource.prepare`) and keeps the paused film's scenes too, so
  the film plays on at once when the sheet closes. Every film's photo
  loader decodes at most 3 images at once. Three drawings that took the
  GPU up 300–900 MB now draw the same pixels without it: the leaf shadows
  (a shade baked per alpha, drawn with modulate in place of multiply), the
  finale's horizon shimmer (sliced from one image of the band in place of
  redrawing the backdrop ~19 times), and the note page's lens (its blurred
  layer covers the lens, not the frame). On the phone a sample film of 30
  photos peaked at 731 MB playing (was 1682) and 874 MB saving (was 1677);
  First Snow at 730. Plan inspector builds log the app's memory, GPU
  included, every 2 s (`FilmMemoryProbe`, `tmp/filmmem.log` in the app's
  container); `tool/film_memory_check` plays or saves a sample film on a
  phone and logs it. **The effects** (Sunkissed's and First Snow's
  particle tier) come from the phone's memory, read once at launch
  (`FilmEffectTier`): under 6 GB of RAM (reported under 5 GiB: iPhone XR,
  11, SE 2, 12, 13) the light effects, else the full ones; unknown memory
  plays the full ones. A saved video always draws the full effects, on
  every phone. The Plan inspector shows the tier and the memory.
- **First Snow's memory (#642):** the same scene window as Sunkissed
  (`FsImages.prepare`): the scene before, this one and the next two,
  photos and plates; the sprites and frost always in. The finale draws
  its own small decode of each photo (`FsImages.finalePhoto`, the
  finale's frame, larger under 12 photos where the snowflake's prints
  grow), so a photo shown big earlier isn't held big for it. A shatter's
  recorded scene is let go when its transition ends, and an ice slab's
  blurred copy with its photo. Every scene draws the same pixels as with
  every photo decoded; the finale is within 0.5/255 mean (a small decode
  in place of a big one drawn small). On Leo's iPhone 17 Pro Max, the
  35-photo sample: playing median 705 → 429 MB (max 956 → 773), saving
  median 956 → 698 MB (max 1226 → 908; over 900 MB for 32.5 s of the
  save → 0.5 s), save time unchanged (~35 s).
- **The other films' memory (#634, Leo's own largest memories on his
  iPhone 17 Pro Max):** Golden Vows peaked at 546 MB, Field Notes at 624,
  Neon Night at 2300 (median 1685, the GPU 1.3–2.3 GB through the whole
  film with only 85 MB of photos), Sky Story not measured yet. Neon
  Night's cost was drawing, not photos, so it got no scene window; three
  drawings now give the same pictures without it: the six sweeping
  lasers (a screen blend over blurred lines, ~1.1 GB on their own) are
  drawn as gradient beams, their screen as modulate by 1 − s then plus
  s; the Peak's fan of 9 blurred beams is drawn once per colour and blur
  into an image and then drawn at the frame's opacity; the Note's
  background photo is blurred once in place of a full-frame blurred
  layer every frame. On the phone the sample film's frames differ from
  the old drawing by 0.6–0.7/255 on average, and it peaked at 931 MB
  (was 2225), median 716 (was ~1750); its last highs, half-second blips
  of 800–930 MB, are on the chapter cards and the finale.
- **Sky Story decodes its photos at the size they're drawn (#637):** each
  page photo just covers the hero's photo window (700 × 695 design px) at
  its largest (the entry pop ×1.12 and the Ken Burns ×1.04), and each
  mosaic photo its 54 px tile, at the larger of the export's 1 pixel a
  design unit and the phone's screen (1.22 on a 1320 px wide screen). The
  size comes from the photo's own shape as it decodes (`FilmCoverImage`),
  never larger than the photo. Before, every photo fitted 1200 px on its
  long side and every tile 96 px wide: a 16:9 photo was 675 px tall for a
  square hero up to 958 px tall on that screen, so it was drawn up to
  1.4× larger than decoded (in the export too), and a portrait's entry
  pop was 6 % over. The page photos come to Sky Story as stored
  (`WrapUpFilmPhoto.sourceFor`). `tool/sky_decode_check` draws two hero
  frames through the export path on a phone, to compare decodes.
- **Every film decodes its photos to cover the frames they're drawn in
  (#639):** Golden Vows, Field Notes, Neon Night, First Snow and Sunkissed
  decode each photo through `FilmCoverImage` as Sky Story does: just
  covering the largest frame its scenes draw it in, with the camera,
  push-ins, drops and flights at their largest, at the larger of the
  export's and the phone's pixels a design unit, from the photo's own
  shape, never larger than the photo (uploads are at most 2048 px). A
  frame is a `FilmCoverBox`: a box, or one per photo shape (wide, square,
  tall), joined over every scene a photo plays in. Golden Vows' page
  photos include the page turn's perspective stretch; its heart tiles,
  Neon Night's heart and contact sheet, and Field Notes' and First Snow's
  finales their tiles. Each film gets the stored photo
  (`WrapUpFilmPhoto.sourceFor`), not the 1200 px decode. Before, Field
  Notes drew 29 of a 60-photo film's photos larger than decoded on a
  1320 px screen (up to ×2.4), Neon Night 35 of 86 (×2.9), First Snow 21
  of 35 (×4.8), Sunkissed 1 of 30 (×1.08); Golden Vows decoded its page
  photos far larger than drawn. `film_draw_size_test.dart` exports each
  template's sample film at 10 frames a second with camera-sized photos
  of every shape, and fails when any photo is drawn larger than decoded
  on that screen; Golden Vows' page turn is checked on its own
  (`gv_photo_sizes_test.dart`).
- **A saved video's text renders are capped at 48 MB (#641):** the
  paragraph images `FilmTextCanvas` draws in an export (`FilmTextRasters`)
  go least recently drawn first past 48 MB or 256 renders, for every
  film; one let go is rendered again if drawn again. Without the byte
  limit they reached ~250 MB in Neon Night's save.
- **Golden Vows: code cuts, the director picks (#458, as Neon's #454):**
  code makes the album — one chapter per day (a long day in parts at its
  2 h breaks), at most 4, never dropped (a day too small for 3 prints
  joins its neighbour); 2–6 main pages (Always, then captioned photos,
  then photos with a note on them, then the best shot; one a chapter);
  3 prints a chapter; the carousel from the photos left; the heart holds
  every photo. The occasion is a wedding, engagement, anniversary or date
  night only when a note, caption or photo says so (the inspector shows
  the word), else romance — wedding words only then. The director only
  picks each place's words from code's lists (the title page, each main
  page's label and note, chapter and carousel titles, the finale) and may
  write a title of its own; anything else takes code's best. A captioned
  main page shows its caption as written, with no time; else a line of a
  note that belongs to that page. Chapter and carousel pages stay
  prints. No words show twice. Length: past 75 s at its quickest the
  album gives way in this order — a note's line to a shorter clause, then
  no note; the carousel; the packing card; main pages down to 2; then
  shorter chapter pages (never below their title's reading time). Never
  a chapter, a note, the title page, the heart or a caption. (A short
  album's "aim at the target" step was removed in #460.) Featured
  coverage (#565): when fewer than min(photos, 20) photos sit on a main,
  chapter or carousel page, the missing ones go on the carousel (Always
  photos first, up to 12), the packing card and then the weakest
  uncaptioned main pages (down to 2) giving way to the 75 s limit; if it
  still can't be reached the film stays as it was. The heart is unchanged.
  The Plan inspector shows every slot, the word that made it a
  wedding, "N / M photos shown", what was trimmed and the notes on no
  page.
- **Golden Vows in time order (#460, after the first real run):** each
  chapter opens with its page of prints, then plays its own main pages —
  and its second page of prints — by time; chapters follow the logical
  days and the parts of a day. A day is never merged into another; no
  photo shows twice. A 2-photo day is a page of 2 prints (a smaller B,
  "B2") alone, the day's best note its line. A chapter holds up to 6
  prints, a second page with the same layouts for 4–6. **Main pages
  scale with the album:** about one per 7 photos (15 → 2, 25 → 4, up to
  6), the photos a note was written on first, then those it was written
  among. A note without a main page plays as its page of prints' line,
  in the user's words in place of the chapter's eyebrow; a second page
  shows another line of its chapter, or none — never the eyebrow again.
  **Labels** are the photo's caption (up to 24 characters, never with a
  time), else a short phrase of a note on that page, else nothing —
  never generic, never the page's note again; a page's note is only a
  note that belongs to it. The chapter's time-of-day word follows most of
  its photos. Titles come from the chapter's own day first. The
  director's own words never change a name ("Elma's" for "Elmas"), never
  name someone the user didn't write, and never use what only the photo
  descriptions say. **Length:** never past 75 s, and a small album about
  4 s a film photo at most (15 photos about 55 s), playing its pages at
  their quicker pace. For that limit only pages without the user's words
  give way — second pages, the carousel, the packing card, main pages
  without a note; notes and captions are shortened or dropped only past
  75 s. Never a chapter. The "aim at the target" step of #458 is gone.
- **Times where they happened (#461):** a film reads every photo and
  note on the clock of where it was taken or written, never the phone's
  zone now — Budapest photos play 21:57 while the phone is in Tallinn.
  A photo's offset: its own (EXIF offset, or the phone's for a fresh
  shot), else the zone of its GPS position, else the memory's zone; a
  note's: the phone's when written, else a nearby photo's, else the
  memory's. The memory's zone comes from its photos' GPS, else its
  country, else a city or country in its destination — a country with
  several zones (USA, Russia…) is never guessed: "unresolved", and the
  phone's offset plays. Daylight saving time is per moment. Logical
  days, chapters and parts, time-of-day words, card and label times and
  the director's input all use these times. Kept films keep the phone's
  clock until "Rebuild film". The Plan inspector shows the zone and
  where each time came from. The Journal, photo viewer and Kept Memory
  page show the same times.
- **Sky Story: code cuts, the director picks (#463, as Neon's #454 and
  Golden Vows' #458):** code makes the pages — one per logical day; past
  5 pages neighbouring days share evenly, never a day dropped; pages to
  spare split a long day at its 2 h breaks — and holds the film to
  75 s and 4 s a film photo at most. The hero is a captioned photo,
  else else one a note was written on, else the best shot.
  A page plays only its own notes' lines (a grouped page one from each
  of its days); a page without one may show a sky line made only of the
  user's captions and places — else no line, never filler. Headlines
  name the page (a place, a caption, a phrase of a note), never the
  memory's name; without one the app shows "Day N". The director only
  picks each place's words from code's lists, and its own words hold only
  when made of the user's (names as written, nothing from the photo
  descriptions). A page shows only what its box holds (a line too long
  goes to a shorter clause of its note, else gives way). Only past 75 s:
  a split day rejoins, then second lines, sky lines, shorter clauses,
  then a page's last line — never a day. The classic film's lines now
  come from the notes by code: no AI call writes them, and the classic
  plan call is gone. The Plan inspector shows every Sky slot, "N / M
  photos on pages", what was trimmed and the notes on no page. Kept
  films keep their words.
- **The Journal day is the truth (#468, after "Arabic retreat", made in
  November for an April trip):** every film puts a photo and a note on
  the Journal day it shows under — never a day recomputed from its time
  (the time still orders things within the day). A note written more
  than 24 h away from its day ("added later") has no time for the films:
  it goes to the page or chapter of its day whose photos it talks about
  (mosque, waterfall, fort — matched against the photos' descriptions,
  captions and places), else the day's first; its "вчера"/"yesterday" is
  about when it was typed, so it stays on its day. A note written during
  the trip that says "вчера" still belongs to the day before (ADE's Kuko
  night). A Journal day with photos always gets one in the film
  (its best, past the 60 cap), so a
  long memory groups its days evenly onto 5 pages and drops none; a note
  on a day without film photos plays on the nearest page of its group,
  else in the Note scene. Lines never start with a bullet, and a
  "Label: value" list never becomes a headline ("Size Measures").
- **Readable lines from dictated notes (#469, after "Arabic retreat"):**
  a long note without punctuation is cut into readable clauses at word
  boundaries — before a word that opens a clause ("and", "then",
  "because", "which"…, else a subject: "we", "I"…), each short enough for
  a card, in the user's exact words. Never inside or right after a number
  ("4 1/2 hours" stays whole), and never a piece that stops on a bare
  number ("…to Oman 4 1"); a sentence the user ended on one is fine. A
  place or name alone ("Nizwa") is a headline, never a line. A shorter
  clause never trades a line down to a weaker one to fit a box. Every
  note keeps a line on its page's list. A clause shown alone never opens
  on a connector ("and", "then", "so", "because", "which", "и", "а",
  "потом", "но": "from Riga to Istanbul"). Feelings and impressions rank
  first ("It's just surreal like really beautiful."); measurements and a
  list's "Label: value" lines last ("Size: Measures approximately…"). A
  company or list name from a note ("Iran Carpet Company ICC") never
  beats the page's caption or place as its headline. For the 75 s limit
  a page takes the best shorter line that fits, from another of its
  notes when its own has none, before it goes without one. **Headlines match their page:**
  words from a note head a page only when its photos show what they
  name — their captions, places or what the photo analysis saw (a check,
  never the source of words); the director's own headline too ("Sky
  scrapper", a comparison in the museum note, never heads the Nizwa fort
  photos). A note that is a name alone heads its page. A grouped page's
  headline comes from the day of its hero photo.
- **The user's words (#399, display only; which words are chosen is #398,
  multi-excerpt note moments #416):** captions and notes are never cut
  with "…". A text that doesn't fit gets smaller type or more lines, then
  only its first whole sentences, else it isn't shown. Each one stays on
  screen for at least 0.8 s + 1 s per 12 characters; scenes grow to make
  room (Neon Night by whole bars, so it stays on the beat). Captions:
  ≥ 40 px, the user's caption on Sky Story's hero (else place · time),
  Neon Night captions on zooms, splits and bursts in turn, and on a
  timeline only the lit photo's caption, large. Sky Story continues a
  long note on the day's next pages, sentence by sentence (#383). No zero
  counts on end cards or stats. Photos in a scene play in time order.
- **Film controls (#479):** close, sound and Keep forever / Open journal
  show when a film starts and fade out after 3 s with the status bar, so
  they never cover the film (an iPhone SE is exactly 9:16, with no spare
  band). A tap shows or hides them; they come back to stay when a pass of
  the film ends. With VoiceOver / TalkBack they always show.

## 16. Profile ("You") ✅ — redesigned

- Avatar with stars pill, name, @handle, bio (no joined date, #574); Edit sits in the top bar on the PROFILE
  eyebrow's line; the edit sheet lifts above the keyboard, and Done, Save or
  a tap outside closes it; stats row (Memories ·
  Countries · Days · Stars); achievements 2-col grid — earned vs locked with
  progress bar + mono progress line ("9 OF 14 DAYS", RU "9 ИЗ 14 ДНЕЙ" —
  localized since #479). Canonical badge set: our seeded 8 (design's sample
  names are placeholders where they differ). Each row of two cards is as
  tall as its taller card; a title shrinks until its longest word fits and
  never splits a word (#479).
- **Countries (#487)** = distinct countries over every memory's picked
  place and its photos' GPS (nearest listed city within 100 km — a photo
  right on a border can count the neighbour); free text alone never
  counts. A memory with photos in two countries counts both. The same
  number drives "World Wanderer". Memories and photos saved before are
  filled once per account after sign-in (photo GPS, "where" text matched
  exactly), then the badges are re-checked.
- **Text size (#479):** the app follows the phone's text size up to the
  largest regular size (iOS XXXL); the accessibility sizes above it are
  held there, as they split words and clipped numbers.
- **Achievements are awarded by the database (#482):** every write that
  can move a metric (a memory, a photo, a note, stars, a picked place)
  checks the user's badges, so "First Adventure" unlocks with the first
  memory; accounts that already qualified were awarded once.
- **Your plan (#600):** see Monetization below. The old Subscription card,
  its meters, the paywall page and the PRO / FREE PLAN pill under the
  handle are gone. Hand-granted Pro with no expiry (e.g. the App Review
  demo account) shows "Pro" with no renewal date.
- **Settings → Reduce flashing** (#363, default off): films with flashes (Neon
  Night) play their softer version. Always on while the phone reduces motion.
- **Settings → Share usage and crash reports** (#670): the one switch for
  analytics and crash reports. Hidden in a build that sends none.
- **"Help improve Storyni"** (#670): asked once per account on each phone,
  right after "Meet the Storyni Director" and before Home, with **Allow** and
  **Not now**, one size. Nothing is sent, and PostHog isn't started, before
  Allow. What is sent, and from which builds: `docs/analytics.md`.
- **Log out (#681)** also empties the photo cache. Signing out, however it
  happens, cancels every reminder, the ones already shown included; they're
  scheduled again for the account that signs in next.
- **Delete account (#656, App Store 5.1.1(v)):** a red "Delete account"
  text button under Log out opens a sheet: what goes (every memory with
  its photos, notes, quests and expenses, and every film; it can't be
  undone), "Unused Film passes are lost.", that Pro is billed by Apple and
  must be cancelled in iPhone Settings (with "Manage subscription ↗", the
  App Store's subscriptions page), a red **Delete forever** and Cancel. No
  typing to confirm. While it deletes the sheet can't be closed; a failure
  shows "Couldn't finish deleting your account. Try again." (offline: the
  usual network line) and Delete forever tries again. An account that
  signs in with Apple shows the Apple sheet first (its token is revoked);
  closing it deletes nothing. Once deleted the app signs out locally,
  forgets the account's per-account flags on the phone and empties the
  photo cache, and the router shows the landing screen.
  Server: the `delete_account` edge function (JWT; deletes only the
  caller), in order, each step safe to retry: revoke the Apple token
  (Apple users only; Apple's `/auth/token` then `/auth/revoke`), the
  account's PostHog data (#670; by the random ids the app sends, needs the
  `POSTHOG_PERSONAL_API_KEY` secret when there are any), every Storage file
  under `<user id>/` in `trip-photos` and `avatars`, the RevenueCat
  customer (an unknown one counts as done), the user's id in
  `revenuecat_events` (set to null, rows kept), then the auth user, from
  which every table cascades. A failed step returns 500 with its name and
  logs `delete_account_failed` (user id, step, error) and keeps the auth
  user, so trying again finishes it. Secrets: `REVENUECAT_SECRET_API_KEY`
  (set), and for Apple `APPLE_TEAM_ID`, `APPLE_SIGN_IN_KEY_ID`,
  `APPLE_SIGN_IN_PRIVATE_KEY` (and `APPLE_BUNDLE_ID`, default
  `com.leo.storyni`); while they're missing an Apple user's deletion fails
  at `apple_revoke` and nothing is deleted.

## 17. Kept Memory page — NEW (#279)

- `/memory/:tripId`, design `docs/design/kept-memory/` (option 1b). Every
  photo and note of a kept memory, day by day, with the film on top.
- Glass top bar (#663): Back and ⋯ straight over the photo, also while the
  page loads or shows an error; the dark fade and the memory's name in the
  bar come only once the hero has scrolled away.
- Hero, 46 % of the screen, taller for a long name (cover, KEPT FOREVER · dates, title, days · photos · notes · ✦),
  **Play the film** (ends on "Back to memory") and **Slideshow**.
- One chapter per day with content: photo strip (bonus-task photos marked
  ✦) and every note in full, in time order with its time on the phone's
  clock (an old one-a-day note says EARLIER NOTE instead, #402). The plan, read-only and collapsed, at the end.
- Full-screen viewer over all photos: swipe / tap zones, pinch, swipe down
  to close, progress split by day, caption + bonus task; × and ▶ / ❚❚
  (Slideshow / Pause to screen readers) as glass circles; slideshow every
  3.2s with crossfade and slow zoom (no zoom under reduced motion).
- Home opens it directly for every kept memory (#281). A kept film opened
  elsewhere (Journal → View wrap-up) offers "Open memory" in its HUD.
  Read-only — no editing from this page.

## Dev and debug tools (#647)

None of these is in a Release build: every gate is a compile-time
constant, so the code is left out, not hidden behind a setting.
`hasPlanInspector` (`lib/core/config/film_debug_flags.dart`) is true in
debug builds and in phone test builds made with
`--dart-define=PLAN_INSPECTOR=true`; `kDebugMode` only in debug builds.
A normal Release build has none of their text in its binary (checked
on #647's archive).

| Tool | Where | Gate |
|---|---|---|
| Plan inspector (storyboard, why each scene and line, Copy storyboard) | film player's top bar, film icon | `hasPlanInspector` (button and route) |
| Re-run director | Plan inspector's top bar | `hasPlanInspector` in the app; on the server only accounts in the `WRAP_UP_DEV_USER_IDS` secret, else 403 `dev_only` (none when unset) |
| Sample film previews (Sky Story, Golden Vows, Neon Night, Field Notes, First Snow, Last Round; "Preview this memory") | Plan inspector's top bar and Sky Story section | `kDebugMode` (buttons and `/debug/…` routes) |
| Export test (export the playing film, timings, heat, memory, per-second report, Copy report, Save to Photos) | film player's top bar, iOS | `hasPlanInspector` |
| Crash test (a Dart error, a native crash; #670) | Profile, under Share usage and crash reports | `ANALYTICS_DEV` (refused in an archive) |
| Memory log (`FilmMemoryProbe`, `tmp/filmmem.log` every 2 s) | none, a file in the app's container | `hasPlanInspector`, iOS |
| Test hooks (`FilmTextCanvas.debugImageDrawn`, `SkText.debugDrawn`, `FilmEffectTier.debugPhysicalBytes`) | none | set by tests only |
| `tool/film_memory_check` (memory and save timings on a phone), `tool/film_export_check` (Simulator export check) | separate entry points, never `lib/main.dart` | built only by hand with `-t tool/…` |

**TestFlight:** an Xcode archive (Product › Archive, or `flutter build
ipa`) builds with the entry point and `--dart-define` values of the last
`flutter build` / `flutter run` (`ios/Flutter/Generated.xcconfig`). The
Runner target's first build phase, `Check Release Flags`
(`ios/scripts/check_release_flags.sh`), fails a Release archive built
with `PLAN_INSPECTOR` or with an entry point other than `lib/main.dart`,
or whose `.env` has no RevenueCat App Store key (`appl_…`; the Test Store's
`test_…` is refused, #695): fix it, run `flutter build ipa`, then archive. Phone test builds (`flutter build
ios`) aren't archives and are unaffected.

## Out of scope for MVP

Social feed, follows/likes/comments, public profiles, shared memories, star
redemption, video export, route planner, multi-currency, web app.

## Design gaps (residual)

1. Wrap-up **edit** mode (reorder/remove blocks) — playback is designed, editing
   UI is not. Decide: design it, or ship publish-only first.
2. Cover **photo upload** (design shows an "Upload photo" pill) — MVP could ship
   bundled covers + "Set as cover" from Photo detail only. Confirm.
3. Quest rows in the mockup show per-quest ✦ values — with our flat ✦1, show a
   uniform ✦1 badge or none. Pick at implementation.

## Monetization (context)

Film passes (#600). Rules: `docs/pricing-model.md` (the source of truth).
Screens: `docs/design/film-passes/FILM_PASSES.md`. Tables and RPCs:
`docs/data-model.md`, Film passes. Store setup: `docs/film-passes-setup.md`.
Testing on a phone: `docs/film-passes-sandbox-testing.md`.

The journal is free and unlimited for everyone: no memory or photo cap (the
old 3-memory and 40-photo limits are gone, in the app and on the server).
The first film played is free and complete; every later film plays a
preview to the end of chapter 1 until unlocked with a Film pass or Pro. An
unlocked film stays unlocked forever, also after Pro ends. The old
subscription paywall, its monthly/annual purchase path and the Profile
Subscription card are gone; old `traviato_pro_*` subscribers keep Pro until
theirs expires, and every memory that existed at the cutover is unlocked.

**Who gets what (server-authoritative).** When a film starts playing the
app calls `start_film`: it grants the first free film (the first memory
whose film is opened and played; once per account, never again, even if
that memory is deleted), records Pro, or answers "preview". A dimmed Film
button never counts. Passes are spent only on the server (`unlock_film`,
one pass per memory, ever); there is no offline queue. Keep forever is
refused on a preview (TRV07). A preview gets one AI run and then code only
until it's unlocked (`docs/film-refresh-rules.md`, Previews).

**The Film button.** In the journal's floating bar, a past memory whose
film plays as a preview reads **Preview** («Предпоказ»; same amber pill and
▶; screen reader "Preview film"): `film_access` says preview **and** the
first free film is used (`film_plan`). Before the first free film is used
the next film played is the free one, so it still reads **Film**. A kept
film reads **Watch again** with a ↻, the same solid amber (#663). The label is read again after a film starts,
is unlocked or bought. While a film builds with its building screen closed
(#618), the pill turns to glass with an amber rim, a 28 pt balloon and
**Making…** («Собираем…»; screen reader "Making your film"), whatever it
read before; a tap reopens the building screen where the build is. When
the build finishes it reads as before and the next tap opens the film
directly; a failed build also puts it back, and the next tap starts over.

**The second-memory card.** On the first journal opened once the user has
2+ memories (and isn't Pro), a card under the day strip: balloon, "Your
journal is always free. Next films unlock with a Film pass or Pro." and
**Got it**. Got it plays memory creation's whoosh and light tap (#611; the
silent switch mutes it) and hides the card for good on that device, per
account; a tap elsewhere on the card does nothing. A
reinstall shows it once more. Existing users with 2+ memories see it once
after the update.

**The preview.** A preview plays chapter 1 exactly like a full film (no
badge, no watermark), then at the start of chapter 2 (found by the app on
the timeline it plays; a film of one chapter stops at its last scene
change at or before 18 s) the picture holds and freezes (blur, darker,
slightly larger, 600 ms) while the music fades out (equal-power, 600 ms).
450 ms later the end card rises in: a glass card (navy .82 over an 18 px
blur, radius 26), 34 pt from the bottom (22 on a small phone, never into
the home indicator), with:
- "Watch the whole film" (Fraunces 27; 24 on a small phone);
- the data line: "Days 2–6 · 52 more seconds", "Day 6 · …", only the time
  for a single-day memory or a one-chapter film, "1 min 12 s more" from
  60 s;
- **Use 1 Film pass** when the user has passes, else **Unlock your full
  film** (the options sheet); the button grows to two lines rather than
  truncating;
- **Not now** (closes the film, as the close button does).

Use 1 Film pass spends a pass at once, with no confirmation; offline it
shows "You're offline. Connect to unlock your film." and nothing is spent.
After an unlock the freeze clears and the music comes back in (400 ms), the
film plays on from the same frame, and "✓ Your full film is unlocked" shows
for 2.2 s. A replay or a resumed clock never gets past the stop while
locked. Reduce Motion: the frame is shown already frozen and the card
appears in place. A preview has no Keep forever.

**The options sheet.** Opened by **Unlock your full film** over the frozen
frame (the card and the player's controls hide under it; the card comes
back if the sheet closes without a purchase), and by Profile's See options /
Buy more. It is a full-width bottom sheet in every state, like every app
sheet (#610). It shows:
- the title "Unlock your film" ("Unlock your films" from Profile);
- the film line ("LAPLAND TRIP · 5 CHAPTERS · 1:19"; not from Profile);
- three cards, each with the store's own price from the RevenueCat offering
  `film_passes`:
  - Film pass · One film, forever;
  - 3 Film passes · Your next three films · SAVE N% (computed from the
    store's prices, hidden at 0 or less);
  - Pro · Every film · BEST VALUE · per year.

From a preview the Film pass is preselected, from Profile 3 Film passes;
Pro never is. The primary button follows the selection ("Unlock for
€4.99", "Get 3 passes · €11.99", "Go Pro · €29.99/yr"). Under it: "1 USED
NOW · 2 SAVED" for 3 passes from a film, "Renews yearly. Cancel anytime."
for Pro. Footer: Restore purchases · Terms · Privacy. Terms comes from
`.env` `TERMS_URL`, else Apple's standard EULA; Privacy shows only once
`PRIVACY_URL` is set.

Buying opens the App Store ("Opening the App Store…", the other cards at
45 %). After the store charges, the app asks the server to credit it
(`sync_entitlement`, which also credits any pass purchase the webhook
hasn't yet) and, from a preview, `unlock_film`, which spends a pass on the
film (the 3-pack leaves 2) or records Pro. It retries for about 8 s while
the credit lands. The outcomes:
- **Success:** a balloon and "Your full film is unlocked · Picking up at
  chapter 2…" ("You're Pro · Every film, unlocked." for Pro; "Passes added"
  from Profile) for 1.2 s, then the sheet drops and the film plays on from
  the frozen frame.
- **Cancelled:** back to the cards, no message.
- **Failed or offline:** "Couldn't reach the App Store · Nothing was
  charged." with Try again and Not now.
- **Ask to Buy:** "Waiting for approval · Your film unlocks once it's
  approved."
- **Charged but not yet credited** after the retries: "Almost there · Your
  purchase is being confirmed."

In those last two cases the webhook credits the purchase later. While the
user is on that preview (sheet open, or closed back to the frozen frame)
the app keeps looking: after 3, 5 and 8 s, then every 15 s, for up to
10 minutes. When the credit lands the pass is spent (or Pro applied) and
the film plays on from chapter 2 with no tap. Leaving the film stops the
looking; the pass then unlocks it next time with Use 1 Film pass.

Restore asks RevenueCat to restore, then `sync_entitlement`. Pro, or passes
the server hadn't counted, show the success frame; otherwise "No purchases
found for this Apple ID." under the footer.

**Profile · Your plan.** The YOUR PLAN section, from `film_plan()`:
- First free film unused (also a new user): balloon, "Your first film is
  on us", no action.
- Free (first film used, no passes): "Unlock films with a Film pass or Pro"
  · **See options**.
- Passes: ticket glyphs (max(3, passes), amber for each pass left; none
  above 6), "{n} Film passes" · **Buy more**.
- Pro: "Pro · renews 12 Mar 2027" · **Manage subscription ↗** (the App
  Store's subscriptions page; RevenueCat's Flutter SDK has no in-app
  sheet). Old `traviato_pro_*` subscribers show here too until theirs
  expires; hand-granted Pro has no date.
- After Pro ends there's no card of its own (#608): passes show when the
  balance is above 0, else the first-film or free card, like any account
  without Pro. The films unlocked during Pro stay full.

A centred "Restore purchases" sits under the card ("Purchases restored" or
"No purchases found for this Apple ID."). A failed plan read shows
"Couldn't load your plan" with Retry; the rest of the page still shows.
