# Journal photo view + "watch your film" entry (#577)

This redesigns two interactions in the journal:
1. the **photo view** (what opens when you tap a photo);
2. a **film entry** that is always reachable from the journal.

It also tidies the journal timeline: no "Your pick" badges, a marker only on photos left out of the film, and no duplicated time labels. The visual language is unchanged.

- Prototype: `Journal Photo View.dc.html` (logic in `journal-photo.jsx`; it reuses the time picker sheet from `time-picker.jsx` as it is). The left panel jumps to states 1–10, "A and B side by side", the iPhone 15 Pro / SE size, the memory state (past not kept / film kept / planned) and reduce motion.
- Sample photos: `journal-photo-art/` (cropped from the app screenshots; low resolution, placeholders only).

---

## Tokens (as in the existing screens)

| Token | Value | Use here |
|---|---|---|
| `bg.deep` | `#07091A` | Photo view and journal background |
| `bg` | `#0C0F27` | Text on primary |
| `surface` | `#131736` | Time row, film choice track, note card, sheets |
| `raised` | `#1A1F45` | Round icon buttons (@ .85), bottom bar (@ .94), toasts |
| `border` | `rgba(29,34,72,.9)` | 1 px borders |
| `line` | `rgba(174,172,183,.16)` | Timeline rule, empty-note dashed border, bar dividers |
| `primary` / `primaryLight` | `#F29520` / `#F2A65A` | Selected "Show in the film", film entry, timeline times, edit affordances |
| `coral` | `#FF6D79` | Delete, error |
| `text` / `text2` / `muted` / `faint` | `#FBFAF6` / `#AEACB7` / `#92909E` / `#6D6D7A` | Copy |
| Fonts | Fraunces (times, titles, notes, italic for notes) · Roboto (UI) · JetBrains Mono 9.5–13 px, .08–.14em (labels, counts, timeline times) | |
| Radius | 20 photo · 16 rows/cards · 12 inner segments · 22–24 sheets · pills 999 | |
| Motion | ≤ 250 ms, `Cubic(.2, .8, .2, 1)` (same as the existing sheets) | |
| Spacing | 16 side margin · 8–10 between rows in the panel · 44 pt minimum targets | |

## 1. Photo view

The view is full screen over the journal (zIndex above the floating bar). Layout from top to bottom on 402 × 874 (SE values in brackets):

| Zone | Spec |
|---|---|
| Top bar | Status bar + 52. A **Close** round button on the left (44, `raised @ .85`, 1 px border, X 19 px). In the centre, a **‹ 1 / 6 ›** cluster: two 44 × 44 chevron buttons around a mono 12 count (`text2`); a chevron is disabled at .4 on the first or last photo. A **Delete** round button (trash) on the right. |
| Photo | It fills the box between the top bar and the details panel: box height = screen − top − panel (262 [236]) − home inset (30 [10]) − 8. Fit is *contain* within (screen − 32) × box: portrait fills the height, landscape fills the width. Radius 20, shadow `0 18 40 rgba(0,0,0,.5)`. **No controls ever overlay the photo**, in any orientation. A photo set to "Don't show" renders at opacity .6, saturate .6. |
| Details panel | 16 px side margins, rows with 10 [8] gaps: **Time row** (52), **Film choice** (52 + 18 helper line), **Note** (the remaining height, at least 64). |

### Components

**Time row** (`PhotoTimeRow`)
- A full-width button, 52 tall, r16, `surface`, 1 px border.
- Left: an 18 px clock icon in `primary`, then the time in Fraunces 20 (`16:15`) and `· Afternoon` in Roboto 13 `muted`.
- Right: mono `FRI 4 DEC` (faint) and a 16 px pencil in `primaryLight`.
- Tap opens the existing **time picker sheet** (see Interactions).
- Label: "Photo time, 16:15, afternoon. Change time".

**Film choice** (`FilmToggle`)
- A two-option segmented control (radio group "Wrap-up film"). The track is r16, `surface`, 4 px inset; the segments are 44 tall and r12.
- **Show in the film**, selected (default): `primary` fill, `bg` text 600 13.5, a ✓ icon.
- **Don't show**, selected: `rgba(251,250,246,.12)` fill, cream text 600, an eye-slash icon. The photo dims, and a helper line (11 px `muted`, centred, 18 tall, always reserved so nothing jumps) reads "This photo stays in your journal, just not in the film."
- Unselected segment: transparent, `muted` 500.
- Change: 180 ms background/colour transition, light haptic.
- No counters, no "Auto / Always", no "main moment".

**Note area** (`PhotoNote`)
- **Empty**: a transparent card, 1 px dashed `line` border, r16, placeholder "Add a note about this moment…" in Fraunces italic 16, `faint`. The whole card is the target.
- **Filled**: a `surface` card with the note in Fraunces italic 16/1.5 cream, clamped to 3 lines (2 on SE), and an "✎ Edit" link (600 12, `primaryLight`) top-right. The whole card is the target.
- **Editing**: see Interactions. The limit is 500 characters.
- **Error states**:
  - Over the limit: the counter turns coral ("Too long · 512 / 500"), the border turns coral, and Done is disabled.
  - Save failed (offline): keep the draft, show "Couldn't save · Retry" in coral 11 under the card, and keep the editor open.

**Delete confirmation**
- A bottom sheet over a `#07091A @ .7` scrim, 12 px side margins, r24, `surface`.
- Content: a 52 px thumbnail, "Delete this photo?" (Fraunces 20), and the body "It's removed from Day 1 and from the film[, with its note]. You can't undo this." (12.5 `muted`).
- Buttons: **Delete photo** (50 tall, r14, coral fill, `bg` text) and **Keep it** (46, text only).
- Role `alertdialog`; focus starts on Keep it.
- After delete: strong haptic, the view moves to the next photo (or the previous one if it was the last), and the count updates. If it was the only photo, the view closes.

## 2. Interactions

- **Open / close**: tapping a timeline tile opens the view at that photo (220 ms, fade + scale .96 → 1). Close reverses it. Under reduce motion, it fades in 150 ms.
- **Swipe**: horizontal drag on the photo box (`touch-action: pan-y`). The strip follows the finger. Release past **60 pt** or at **0.5 pt/ms** goes to the next or previous photo; otherwise it snaps back. Animation 220 ms. The **‹ ›** buttons do the same, so swiping is never the only way. Each change gives a selection tick and updates the count (live region).
- **Time**: tapping the time row opens the **existing time picker sheet** (`showSkyTimePicker(use: photoTime)`, the same component and look as today: header "PHOTO TIME", Cancel / Done, sky dial, quick picks). It stacks over the photo view with its own scrim. Done writes the time, re-sorts the day's photos by time, keeps the same photo open (so its "n / N" may change), and gives a medium haptic. Cancel changes nothing.
- **Editing a note**:
  - The photo view switches to an **editor layout** (180 ms crossfade):
    - top bar: Cancel · mono `NOTE` · **Done** (primary);
    - a 56 px thumbnail with the time and `DAY 1 · FRI 4 DEC`;
    - the note field (r18, `surface`, primary @ .5 border, Fraunces italic 17/1.55, counter `n / 500` mono 10).
  - The field fills the space between the header and the keyboard, so it always stays above the keyboard (`resizeToAvoidBottomInset: true`; the field is `Expanded`).
  - Done saves, trimming whitespace; an empty note returns to the empty state. Cancel discards the draft.
  - Light haptic on save.
- **Film toggle**: saved immediately, with no Save button. The journal tile updates on close.
- **Hardware / accessibility**:
  - Every control is a real button with a label; the count and helper lines are polite live regions.
  - Swiping has button equivalents.
  - All targets are ≥ 44 pt.

## 3. Journal timeline changes

- **Remove** the "Your pick" badge everywhere.
- **Remove** the time label on photo thumbnails (the timeline already shows the time on the left).
- **Excluded photo marker**, on "Don't show" photos only:
  - the tile drops to opacity .55, saturate .55;
  - a 26 px circle at the top-right, 7 px inset, `#07091A @ .72` fill, with a 14 px eye-slash in `text2`;
  - tile label "…, not in the film".
- Photos in the film have no badge.
- Captions under tiles are the note's first lines, Roboto 13/1.4 `text2`, as today.

## 4. Film entry (choose one)

Visibility:
- **Past memory, film not kept**: "Watch your film".
- **Film kept**: "Watch again".
- **Planned (future) memory**: no entry at all.

### Option A: third action in the floating bar
- The bar grows from 220 to 316 [300] wide, 64 tall, r32, `raised @ .94`, 1 px border, blur 12, shadow `0 16 34 rgba(0,0,0,.5)`.
- Items: **Photo** · **Note** (24 px orange icons over 600 11 labels, as today), separated by 1 × 30 `line` dividers, then **Film**.
- Film is a 52-tall pill (r26, flex 1.15) with a **primary fill**, `bg` play icon 18 and label "Film".
- Kept: the pill becomes `primary @ .14` with primary text and the label "Watch again".
- The width animates over 200 ms when the entry appears or disappears.
- Pros: always visible, never covers content beyond today's bar. Cons: a third primary action competes with adding content.

### Option B: card under the day title, collapsing on scroll
- **Expanded** (in the flow, 14 px under the subtitle): a full-width card.
  - r18, 10/14 padding, gradient `rgba(242,149,32,.22) → rgba(255,109,121,.12)` at 110°, primary @ .5 border.
  - Left: a 44 px primary play circle with a glow.
  - Middle: "Watch your film" (Fraunces 17) over mono 9.5 `LAPLAND TRIP · 1:12 · READY TO KEEP` (`primaryLight`).
  - Right: a chevron.
  - Kept: a `surface` card, "Watch again", `KEPT FOREVER · 1:12` (faint).
- **Collapsed**: once the title has scrolled past (offset > 230), a 52 px sticky header fades and slides in (200 ms). It is `#07091A @ .88` + blur 12 with a bottom border. Left: "Day 1 — Lapland Trip" (Fraunces 16). Right: a **pill** (36 tall, primary @ .16 fill, primary @ .55 border, a 26 px play circle, "Your film" / "Watch again" in 600 12.5).
- The card itself scrolls away with the content, so nothing is ever covered while reading.
- Pros: explains itself (duration, ready to keep), and leaves the bar for adding content. Cons: off-screen in the expanded form until the header collapses.

Both options open the existing wrap-up film player (medium haptic). The prototype shows a toast in its place.

## 5. States in the prototype

| # | State | Where |
|---|---|---|
| 1 | Default: in the film, no note | Photo view, photo 1 |
| 2 | "Don't show" selected (dimmed photo, helper line) | Photo view, photo 1 |
| 3 | With a note | Photo view, photo 3 |
| 4 | Editing a note, keyboard open | Note editor |
| 5 | Landscape photo (no overlays) | Photo view, photo 4 |
| 6 | Delete confirmation | Photo view + sheet |
| 7 | Time picker opened from the time row | Photo view + existing time sheet |
| 8 | Day timeline, no badges, one excluded photo | Journal |
| 9 | Film entry A | Journal |
| 10 | Film entry B (and 10b collapsed after scrolling) | Journal |
| — | A and B side by side | Two phones |
| 11 | iPhone SE (375 × 667) for 1, 4 and 9 | Size switch |

## 6. Flutter notes

- `PhotoViewerScreen`:
  - `PageView.builder` for the photos, with `PageController(viewportFraction: 1)`;
  - a `Column` of `[TopBar, Expanded(PhotoPage), PhotoTimeRow, FilmToggle, PhotoNote]`;
  - no `Stack` overlays on the image.
- `FilmToggle` = `SegmentedButton<bool>` styled to the tokens, or two `ChoiceChip`s in a `Row`, with semantics `inMutuallyExclusiveGroup`.
- Note editor: `Scaffold(resizeToAvoidBottomInset: true)` with `Expanded(TextField(maxLines: null, expands: true, maxLength: 500))`. Replace the counter with the mono style.
- Data: the three-way film setting (Auto / Always / Leave out) becomes one boolean, for example `in_film`, defaulting to true. Migrate Leave out → false and Auto/Always → true. The film's own pacing decides which shots become main moments. Use whatever the field is actually called in your schema.
- Film entry: option A extends `JournalBottomBar`. For option B, use `SliverPersistentHeader(pinned: true)` with a `shrinkOffset`-driven crossfade between the card and the compact pill. Hide both when `memory.end > today`.
- Remove the long-press-to-change-time gesture on journal tiles. Time is now only in the photo view.
