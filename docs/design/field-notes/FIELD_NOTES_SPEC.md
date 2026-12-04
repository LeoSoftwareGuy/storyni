# Field Notes — Storyni memory film

**Template ID:** `field_notes` · **Vibes:** Adventure, Road trip, Wildlife · **Look:** Green (Sun and Frost later) · **Design size:** 1080 × 1920, 9:16, resolution-independent · **Clock:** 96 bpm (beat = 0.625 s)

Field Notes is an explorer's journal come to life. Real outdoor surfaces carry it: a fogged signpost, a notebook on mossy planks, a picnic blanket, a clothesline between pines, a campfire at dusk. The user's photos go onto these surfaces as prints, and their words are written on in pencil and ink. Nothing glows and nothing is neon. The only colours are graphite, fountain-pen blue, a rust ink stamp, kraft paper, and the light of the time of day.

How it differs from the other four films:

| Film | Surface | Motion | Text voice |
|---|---|---|---|
| Sky Story | Soft sky, floating polaroids | Floaty, weightless | Clean sans |
| Golden Vows | Ivory and gold album | Slow, ceremonial | Script and serif |
| Neon Night | Neon party film | Fast cuts, glow | Bold display |
| Last Round | Pub night, chalkboard and receipts | Warm, jaunty | Chalk |
| **Field Notes** | **Real outdoor surfaces (wood, wool, paper, twine)** | **Hand-placed: pinned, taped, pegged, panned; a route draws itself** | **Pencil and ink handwriting, rubber stamps, a field label face** |

The reference implementation is `field-notes-engine.js`. It is one file that plans and renders the film. The prototype and the reference MP4 both run it, so this spec, the prototype and the video always agree. Port it to Flutter (`CustomPainter`) as it is: every call it makes is a plain 2D canvas operation.

---

## 1. Input contract (never more than this)

```text
memory
  name, dateLabel, monthLabel, firstName, lang ('en' | 'ru'; picks fixed labels only)
  days (1–10), places (distinct, from photo locations; 0 = unknown)
  photos[15–60]: id, time, day, orientation (landscape|portrait|square), quality (0–1),
                 caption?, place?, gps?
  notes[]:       text (≤ ~90 chars), day, weight (app's ranking), photoId? (the photo it belongs to)
  chapters[]:    day, title (place, event or moment), place?, gps?
  quests[]:      text, time?, done (may be empty)
  counts:        days, photos, notes, places (0 = hidden)
```

**No AI-written words.** Every word on screen is one of these: a user caption, a note line, a place, a chapter title, the memory name or dates, a count, or a fixed design label. The fixed labels are *The plan* / *План*, *DAY n* / *ДЕНЬ n*, *DAYS a–b* / *ДНИ a–b*, *ROLL 01* / *ПЛЁНКА 01*, the count nouns (pluralised correctly in Russian: *1 день, 4 дня, 10 дней*), the stamp ring *STORYNI · FIELD NOTES*, the signature *Storyni · {firstName} · {month}*, and *N* on the compass.

**Captions over times.** A captioned photo shows its caption and never its clock time. Only uncaptioned photos show a time, set in the label face (`12:25`).

---

## 2. Colour

### Ink and paper tokens

| Token | Hex | Use | Contrast on paper `#f3ead9` |
|---|---|---|---|
| `ink` | `#2a2723` | Pencil: captions, checklist, times | 12.4 : 1 |
| `inkBlue` | `#1f3247` | Fountain pen: titles, the memory name, the note-page line, the balloon marker | 11.0 : 1 |
| `stamp` | `#93392a` | Rust rubber stamp: DAY n, the round Storyni stamp, ticks, route dots | 6.1 : 1 |
| `paper` | `#f3ead9` | Torn slips behind text that sits on busy photos | — |
| `print` | `#fbfaf6` | Photo print borders | inkBlue 12.5 : 1 |
| `film` / `filmText` | `#1d1a17` / `#efe6d2` | Film strip and its labels | 14.0 : 1 |
| `tape` | `rgba(222,205,170,.82)` | Masking tape | — |
| `pin` | `#b8913f` → `#6e5320` | Brass pins | — |

### Time-of-day grades

Each scene takes a time of day from the median hour of its photos: dawn before 07:00, morning before 11:00, noon before 16:00, golden before 19:00, campfire before 21:30, night after that. The grade tints **only the background layer**, so prints, paper and text keep their contrast.

| Time of day | Tint | Blend | Strength | Placeholder sky (top → horizon) |
|---|---|---|---|---|
| Dawn (misty blue) | `#8fa8c4` | soft-light | 0.38 | `#5d7593 → #b9c6d4 → #efd9c0` |
| Morning | `#e9dcc0` | soft-light | 0.12 | `#9fc0dc → #d7e3ea → #f3ead6` |
| Noon (bright) | `#fff3d6` | soft-light | 0.10 | `#7fa9d1 → #bcd4e6 → #eef0e6` |
| Golden hour | `#e3a456` | soft-light | 0.34 | `#d98d4c → #f0c27f → #f8e2b8` |
| Campfire orange | `#cf6a33` | soft-light | 0.40 | `#3a3550 → #b0604a → #efa86a` |
| Night blue with stars | `#1a2542` | multiply | 0.52 | `#0d1426 → #1f2d4d → #3d4a6a` |

Each scene multiplies the strength by its own factor, from 0.2 to 0.8, because the Green photographs already carry their own light. The camp day transition (background 14) and the finale's fade to night use the same grades.

---

## 3. Fonts (bundled; every face renders Latin and Cyrillic)

| Role | Family name in the engine | Face | Bundled file | Cyrillic |
|---|---|---|---|---|
| Handwriting (captions, lines, labels on prints) | `FN Hand` | Caveat Medium 500 | `FieldHand-Caveat-500.woff2/.ttf` | Yes, native |
| Handwriting, heavy (names, titles, note-page line) | `FN Hand Bold` | Caveat Bold 700 | `FieldHand-Caveat-700.woff2/.ttf` | Yes, native |
| Pencil print (film strip captions, map place names, note signature) | `FN Pencil` | Neucha 400 | `FieldPencil-Neucha-400.woff2/.ttf` | Yes, native |
| Field label (dates, times, counts, signature) | `FN Label` | IBM Plex Mono Medium 500 | `FieldLabel-PlexMono-500.woff2/.ttf` | Yes, native |
| Stamp (DAY n, ROLL 01, the ring text, N) | `FN Stamp` | Oswald SemiBold 600 | `FieldStamp-Oswald-600.woff2/.ttf` | Yes, native |

Each bundled file merges the Latin, Latin-Ext and Cyrillic subsets into one font, so English, Russian and mixed lines render from a single family, with no fallback switch mid-line. All five are SIL OFL 1.1. Each face covers Cyrillic itself, so none needs a fallback. If a future face lacks Cyrillic, use these pairings: Caveat → *Marck Script* or *Neucha*; Plex Mono → *PT Mono*; Oswald → *PT Sans Narrow Bold*.

**Text never truncates.** `fit()` tries sizes from the maximum down to the minimum within a maximum number of lines. Below the minimum size it keeps the minimum and adds lines; it never adds "…". `fitTitle()` prefers one line, down to 72 % of the maximum size, then balances two lines so no single word is left alone on a line. The type scale is in §6.

---

## 4. Layers (back to front, every frame)

1. **Background photograph** (Green look), cover-fitted. A scene camera (scale and drift) moves it together with everything attached to it.
2. **Time-of-day grade**, applied to the background only.
3. **Attached objects** in background space: photos in the printed slots, prints, pins, tape, pegs, the route on the painted map, stars.
4. **Paper slips** (torn `paper` with a soft shadow) behind any text that sits over a busy photo.
5. **Handwriting and stamps**, written on with a left-to-right reveal or pressed in.
6. **Crossfade** between scenes: 0.45 s, shorter than 0.75 beat. The outgoing scene is held on its last frame.
7. **Film grain** (a seeded 256 px tile, overlay at 7 %, re-seeded 12 times a second) and a **warm vignette**.

### Recurring props

- **Storyni balloon, ink stamp.** A rust round stamp with a double ring, the text *STORYNI · FIELD NOTES ·* on the ring and a hand-drawn balloon in the centre. It is pressed at 1.25× → 1× in about 0.15 s, with seeded speckle so it reads as rubber. It appears on the Trailhead and on the Closing.
- **Storyni balloon, marker.** The same balloon in `inkBlue` line art with a paper fill. It flies along the route on the map, crosses the open sky in the camp variant, and rises over the mosaic in the finale (there filled rust with a cream line).
- **Prints.** White border at 6 % of the width. The bottom border is 24 % when the print carries a label. Shadow: blur 24, y-offset 10, 30 % warm black.
- **Masking tape, brass pins, wooden pegs, grease-pencil circle, compass N.** All are drawn procedurally, so they follow any background.

---

## 5. Beat grid and timing

- Every duration is in **beats** of the music clock. At the default 96 bpm one beat is 0.625 s and one bar (4 beats) is 2.5 s. A different track only changes `bpm`, and the film rescales.
- **Reading time** for any line on screen is 0.8 s + 1 s per 12 characters, rounded **up** to the next beat.
- **A single photo is held for 3 s at most** (≤ 3 s + one beat of rounding), unless its caption needs more reading time.
- A frame is `renderFrame(ctx, film, T)`, a **pure function of film time T**. Every random choice comes from `rng(seed)`, keyed on memory, scene and photo ids. There is no physics and no state between frames. Scrubbing, export and playback give identical frames.
- Images are decoded and photos prepared (`film.preload()`) before the first frame. Music is a separate track started at `T` and corrected to the film clock on seek.
- Music direction: calm acoustic or folk at 90–110 bpm, fingerpicked guitar, no drums. The reference MP4 uses a synthesized fingerpicked G–D/F♯–Em–C bed at 96 bpm, ending on one strummed G chord under the closing.

### Base durations (beats at 96 bpm)

| Scene | Beats | Rule |
|---|---|---|
| Opening (Trailhead) | 6 (3.75 s) | Fixed |
| The plan | max(6, 3 + quests) | 5 quests → 8 b (5.0 s) |
| Day transition | 5 (3.1 s) | 4 when there are more than 4 day groups, or to fit the 75 s ceiling |
| Clothesline chapter | max(8, read(line) + 0.8 s) | |
| Hero | max(2.4 s, read(caption) + 0.4 s) | ≤ 3 s plus rounding unless the caption needs longer |
| Lake hero | max(2.8 s, read(caption) + 0.4 s) | |
| Picnic blanket board | 4 + ⌈n / 2⌉ | 4–8 prints |
| Film strip | 5 (2–3 frames), 6 (4–6 frames) | |
| Field notes page | max(8, read(line) + 1.0 s) | Once per film |
| Campfire | max(6, read(line) + 1 s) | |
| Film roll | 6 | 12 frames, one every ~0.18 beat |
| Mosaic finale | 8 (5.0 s) | Fixed |
| Closing | 8 (5.0 s) | Fixed; fades to black over the last 8 % |

---

## 6. Backgrounds and positions

All positions are fractions of the background image, so a Sun or Frost image with the same composition swaps in without code changes. The engine maps a fraction to frame pixels through the cover-fit: `x = ox + fx·dw`, `y = oy + fy·dh`. The vertical images are 1536 × 2752 and the clothesline is 2752 × 1536.

| # | Scene | File | Positions used |
|---|---|---|---|
| 01 | Opening | `01_trailhead.jpg` | Photo area `(0.385, 0.578)–(0.614, 0.711)`; pin at **(771, 1577)** px, measured (the coordinates file gives about 750, 1590); title sky `(0.06, 0.04)–(0.94, 0.36)` |
| 02 | The plan | `02_plan.jpg` | Upper page `(0.130, 0.160)–(0.882, 0.496)`; lower page `(0.130, 0.505)–(0.882, 0.836)`; 60 px source margin; fold at 0.500; fern corner from (1000, 2080) |
| 03 | Film strip | `03_setting_off.jpg` | The strip runs across the middle (46 % of the height), tilted −2.3° |
| 04 | Hero | `04_hero_lightleak.jpg` | Free layout: photo centred, caption below |
| 05 | Picnic blanket board | `05_picnic_blanket.jpg` | Scatter area `(0.12, 0.13)–(0.90, 0.80)`, clear of the mug, berries, fern and basket |
| 06 | Clothesline chapter | `06_clothesline_pano.jpg` | Twine polyline (283, 726) … (1330, 950) … (2490, 728), interpolated from the sample points |
| 07 | Field notes page | `07_field_notes.jpg` | Photo area `(0.350, 0.188)–(0.651, 0.362)`; note area `(0.111, 0.505)–(0.905, 0.952)` with a 56 px margin |
| 08 | Film roll | `08_film_roll_paper.jpg` | Full paper |
| 13 | Day transition, route | `13_route_map.jpg` | Paper (88, 462)–(1455, 2375) px, measured; painted map area (130, 505)–(1410, 2330) px = `(0.085, 0.183)–(0.918, 0.847)`. The route fills the upper 56 % of the map area with 70 px insets; the DAY slip sits at 79 % of its height |
| 14 | Day transition, camp | `14_camp_morning.jpg` | Open sky `(0, 0)–(1, 0.46)`: balloon at y 300 px, DAY stamp at 560 px, title from 660 px |
| 09 | Campfire | `09_campfire.jpg` | Sky `(0.16, 0.05)–(0.84, 0.42)` |
| 10 | Lake hero | `10_lake.jpg` | Shoreline at 0.47 of the height; the reflection starts 60 px below it |
| 11 | Mosaic finale | `11_mosaic_mountains.jpg` | Tile ridge sits on y = 1180 px, over the painted mountains |
| 12 | Closing | `12_closing.jpg` | Photo area `(0.372, 0.618)–(0.632, 0.773)`; pin (773, 1685) px; name sky `(0, 0)–(1, 0.45)` |

Both day-transition variants have their own backgrounds (13 and 14). Only the route, dots, place names, balloon, stamp and title are drawn on them.

---

## 7. Scenes

The type scale is in frame pixels at 1080 wide. *Write-on* means a left-to-right handwriting reveal, line by line, at about 12 % of the scene per 10 characters.

### 1 · Opening: Trailhead (`opening`)
- **Layout.** The cover photo (the highest-quality photo) sits in the signpost print's photo area. The memory name is written in `FN Hand Bold` at 150 → 88 px, in `inkBlue` with a mist halo, in the fog at the top. Below it, the dates, day count and place count in `FN Label` at 34 px; places are shown only when there are 2 or more. The round Storyni stamp sits at the right, below the title.
- **Motion.** The camera pushes from 1.08× to 1.0× around the sign. The print slides up 80 px and fades in (12–42 %); the brass pin is pressed on top. The name writes on from 5 to 50 %. The label line fades in (45–65 %) and the stamp presses in (55–68 %).

### 2 · The plan (`plan`), skipped when there are no quests
- **Layout.** *The plan* in `FN Hand Bold` at 96 px, underlined in pen, on the upper page. Up to 4 rows on the upper page and 4 on the lower; past 8 quests, a *+N* label. Each row: a pencil checkbox (44 px), the quest in `FN Hand` at 58 → 40 px over up to 2 lines, and its time in `FN Label` at 26 px, right-aligned. On the lower page the text stays left of the fern.
- **Motion.** Rows write on one after another, about 0.07 of the scene apart. From 50 % on, a rust tick draws itself in each **done** box. Undone quests stay empty boxes, with no cross: the film keeps its tone.

### 3 · Day transition (`daytrans`), one per day or per group of days
Days are grouped in pairs when the memory has more than 5 days, so 10 days make 5 transitions.

- **Route variant, 2 or more distinct places:** background `13_route_map` (a painted watercolour map on paper, with a compass and pencil on mossy planks). Nothing else is drawn on the map.
  - Places are placed by GPS (equirectangular, fitted to the upper 56 % of the map area with 70 px insets); without GPS they get a seeded layout.
  - Earlier legs show as a dashed pencil route (`ink`, 4.5 px, 14/10 dashes) with rust dots and their names in `FN Pencil` at 32 px.
  - Today's leg draws itself from 10 to 62 % (ease in-out), with the **balloon marker** riding at its tip. The new place name lands in `FN Pencil` at 50 px, `inkBlue`.
  - The *DAY n* / *DAYS a–b* stamp (Oswald 84 px, rust, −3°) and the chapter title (`FN Hand Bold`, 96 → 64 px) sit on a paper slip over the lower map, so they stay legible over the painted river.
- **Camp variant, one place or unknown places:** background `14_camp_morning` (misty lake, canvas tent).
  - The time-of-day grade colours it from the group's first photo hour. Dawn and morning use the dawn grade; noon is bright; golden and campfire use the golden or fire grade. Night uses the multiply grade at 1.75 strength, with 110 twinkling stars.
  - The balloon marker crosses the open sky. The *DAY n* stamp (92 px) and the title (`FN Hand Bold`, 110 → 72 px) sit in the sky: `stamp` and `inkBlue` by day, `paper` cream at night. Measured contrast is 7.6 : 1 at golden and 11.7 : 1 at night.

### 4 · Chapter page: Clothesline (`chapter`)
- **Content.** 3–5 prints chosen from a day with many photos: the best of each hour cluster, topped up by quality and shown in time order. The chapter title, plus one handwritten note line from that day.
- **Layout.** The panorama fills the frame height, with the camera panning left to right from 4 % to 96 % of the travel (ease in-out). Prints are spread so each one passes the centre in turn. They hang from two pegs below the twine, sway ±1.4°, and are labelled with their caption (`FN Hand`) or time (`FN Label`). The title is in the sky at the top with a mist halo; the line sits on a paper slip under it.
- **Alternation.** Two day groups in a row never both open with a clothesline. The second one gets moments instead, unless its photo count is at least 1.5 × the average.

### 5 · Hero (`hero`)
- One photo with a caption, or a single very strong photo (quality ≥ 0.8). The print is 940 px wide for landscape and 820 px for portrait, with a thick white border and a −0.7° tilt. Inside the frame the photo pushes in slowly from 1.0× to 1.09×. The caption writes on in pencil underneath (`FN Hand`, 78 → 54 px, up to 3 lines). With no caption, the time and place show in the label face.

### 5b · Lake hero (`lake`)
- For a strong landscape photo of a lake, sea, fishing spot or mountain. The print sits above the shoreline, and its mirrored reflection lies on the water: 70 rows, each offset by `sin(row·0.55 + T·3.2)·5px`, at 42 % opacity. The caption sits on a paper slip at the bottom.

### 6 · Specimen board: Picnic blanket (`specimen`)
- 4–8 photos taken within an hour of each other. Prints are laid out on a grid of 2 or 3 columns with seeded jitter (±7 %) and a tilt of up to ±4.5°. Each drops in from 1.25× with its shadow tightening, one every 0.07 of the scene, then gets a strip of masking tape. Each print's label is its caption, or its time when it has none.

### 7 · Film strip (`filmstrip`)
- 2–6 photos taken within 10 minutes of each other. A dark 35 mm strip with sprocket holes crosses the trail, tilted −2.3°, and slides right to left so every frame passes the centre. Frame numbers (`07A`) are in amber; captions are in `FN Pencil` or times in `FN Label`, in cream.

### 8 · Field notes page (`note`), once per film
- The note with the highest weight is written large on the lower page (`FN Hand Bold`, 112 → 70 px, up to 4 lines, `inkBlue`), and the photo it belongs to goes in the taped slot. It is signed *— {place} · day n* in `FN Pencil`. The camera drifts up toward the line.

### 9 · Campfire at dusk (`campfire`)
- 2–4 photos after 19:00. Prints rise from the fire into the sky, swaying ±18 px, while stars appear. The note line for that day sits on a paper slip at the top.

### 10 · Film roll (`roll`), for memories with 40 or more photos
- A contact sheet of 12 frames on plain paper, labelled *ROLL 01* / *ПЛЁНКА 01*. Frames pop in quickly. A red grease-pencil circle then draws itself around the strongest frame (72–90 %). Its photos are the ones not shown elsewhere, padded with the weakest shown ones.

### 11 · Mosaic finale (`finale`)
- **Every photo** flies in from below the frame and settles as a square tile with a white border. Together the tiles form a two-peaked ridge silhouette above the painted mountains. The grid is cut by a ridge profile, and the tile size is the largest that gives at least max(photo count, 80) cells; photos repeat to fill. From 55 % the scene fades to night with stars, and the **balloon** (rust fill) rises from the ridge to the top third.

### 12 · Closing (`closing`)
- The cover photo is pinned to the mossy post. The memory name is in the sky (`FN Hand Bold`, 140 → 88 px). Below it, the dates (label face) and the **non-zero counts only** (`FN Hand` 56 px: *4 days · 35 photos · 8 notes · 4 places*). The round Storyni stamp presses in, and the signature *Storyni · Lena · July 2026* sits on a paper slip at the bottom. The film fades to black over the last 8 %.

### Reduce-motion version (`{ reduce: true }`)
The camera does not drift, push in or pan; the clothesline holds at its centre. Photos do not push in, prints do not sway, and the reflection does not ripple. The film strip steps from frame to frame instead of sliding, and the film roll fills a row at a time. The finale fades tiles in at their places instead of flying them in. Writing-on, stamps and crossfades stay, because they carry the content.

---

## 8. Choosing scenes from content

1. **Sort** photos by time and group them by day. When there are more than 5 days, group days in pairs.
2. **Opening** with the best photo. Add **The plan** if there are quests.
3. For each day group:
   1. Add a **day transition**: the route variant when there are 2 or more places, otherwise the camp variant.
   2. Add a **chapter** (clothesline) when the group has 8 or more photos, following the alternation rule in §7.4.
   3. **Blanket guarantee.** Before choosing chapters, look for any hour that holds 4 or more photos. If one exists, the largest such hour is **reserved** for one picnic blanket board; ties go to higher mean quality, and daytime hours win over evening ones. Chapters never take reserved photos. The board is marked *must*: the trimming step cannot drop it, and a duplicate-type fix removes its neighbour instead.
   4. Split the remaining photos into **hour clusters** (gap over 60 min), then **bursts** (gap over 10 min):
      - 4–8 photos within an hour → **specimen board** (or **campfire** if after 19:00 and 4 photos or fewer)
      - 2–3 photos within minutes → **film strip** (or **campfire** after 19:00)
      - 1 photo with a caption, or with quality ≥ 0.8 → **hero**, or **lake hero** if it is a strong landscape of water or mountains (quality ≥ 0.72)
      - Other single photos are not given a scene of their own; they still appear in the finale mosaic.
   5. The **strongest note line** becomes the **field notes page**, placed after the first one or two moments of its day. Other note lines go, one each, to the chapter of their day (any length) and to a campfire (up to 70 characters).
4. Add a **film roll** for memories with 40 or more photos, just before a day transition in the second half.
5. End with the **mosaic finale** and the **closing**.

---

## 9. Rhythm rules and fitting

Enforced in this order, then checked; the prototype shows the checks for every film:

1. **Never the same scene type twice in a row.** The planner first swaps with a later scene of the same day group. Otherwise it merges two strips or two boards into one, turns the second of two heroes into a lake hero, or drops the duplicate.
2. **Length ceiling: `min(75 s, 40 s + 0.9 s × photos)`.** Short memories make short films: 15 photos come in at about 53 s and 35 photos at about 71 s. Scenes are dropped until the film fits:
   - Weakest priority first: roll 6.5 (kept for big films), chapter 9, note 8, hero/lake 6 + quality (4 + quality when uncaptioned), campfire 5.5, specimen 5 + n/10, film strip 4 + n/10.
   - A type the film already shows often counts as weaker: −1.5 for each extra copy.
   - A day group never loses its last moment, and the note page is never dropped.
   - When nothing optional is left, day transitions and then chapters lose a beat each.
3. **Floor for small films.** With 20 photos or fewer, holds lengthen one beat at a time until the film reaches 46 s. Only multi-photo scenes, the opening and the closing stretch, never single-photo heroes, so the 3 s rule holds.
4. **Picnic blanket at least once** whenever any hour holds 4 or more photos (see §8, step 3.3).
5. **Never three of the same scene type in the last 30 %** of the film, not counting the finale and closing.
6. **One day transition per day, or per pair of days.**

### How the film stretches and shrinks

These were measured by running the planner on each case; every case passes every rule.

| Photos · days · places | Length | Scenes | Mix, besides opening, finale and closing |
|---|---|---|---|
| 15 · 1 day · 1 place | 46.3 s | 10 | Day transition, chapter, specimen, note, hero, film strip, lake |
| 15 · 4 days · 4 places | 51.3 s | 13 | Plan, day transition ×4, hero ×2, lake, note, film strip |
| 15 · 10 days · 8 places | 53.1 s | 15 | Day transition ×5, hero ×3, film strip, note, lake ×2 |
| **18 · 2 days · 1 place** (example) | **51.9 s** | 12 | Day transition ×2, chapter, specimen, film strip ×2, hero, note, lake |
| 30 · 1 day | 65.6 s | 15 | Plan, day transition, chapter, film strip ×2, note, hero ×3, campfire, specimen, lake |
| 30 · 4 days | 66.9 s | 16 | Plan, day transition ×4, hero ×2, campfire, chapter, specimen, note, lake, film strip |
| **35 · 4 days · 4 places** (example) | **70.0 s** | 16 | Plan, day transition ×4, chapter ×2, campfire, hero ×2, specimen, note, lake |
| 30 · 10 days | 66.9 s | 19 | Day transition ×5, film strip ×2, note, lake ×4, hero ×3, campfire (no hour holds 4+ photos, so no blanket) |
| 60 · 4 days | 71.9 s | 17 | Day transition ×4, chapter ×2, hero ×2, lake, roll, specimen, note, campfire, film strip |
| **60 · 10 days · 8 places** (example) | **75.0 s** | 18 | Day transition ×5, chapter ×3, hero, note, roll, specimen ×2, campfire, film strip |

The pattern:

- **1 day**: one camp transition, then moments.
- **4 days**: a route that grows by one leg per day.
- **10 days**: day pairs, a 4-beat transition, a film roll.
- **15 photos**: mostly singles and strips.
- **60 photos**: chapters, boards and the roll carry the volume, and the mosaic shows all 60.

**No empty frames.** Every scene lays out from its actual count. The board grid adapts (2 or 3 columns, last row centred), the strip length follows its frames, clothesline spacing follows the pan, and mosaic tiles grow or shrink to fill the ridge.

---

## 10. The three example films

**A · Weekend at Lake Kuremaa** (18 photos · 3 notes · 1 place · no quests) · 51.9 s
Trailhead → Day 1 (camp morning) → Clothesline *Saturday on the water* → Blanket (5, *Our spot for the weekend*) → Day 2 (camp, dawn grade) → Film strip (dawn, 3) → Hero *Dad and the thermos* → Field notes *Mist so thick we fished by sound…* → Film strip (2) → Lake *Packing up, already planning next year* → Mosaic → Closing

**B · Kungsleden, four days** (35 photos · 8 notes · 4 places · 5 quests) · 70.0 s · **reference MP4**
Trailhead → The plan (4 of 5 ticked) → Day 1 route map, Abisko → Clothesline *Into the birch forest* → Day 2 route → Campfire *Олени вышли прямо к палатке — никто не дышал.* → Hero *Glacier water, actually swam* → Day 3 route → Clothesline *The long valley* → **Blanket** (5, *The valley opens up*) → Field notes *Day three. Legs gone, heart full…* → Day 4 route to Tjäktja → Lake *At the top of the pass* → Hero *Tjäktja hut. We made it.* → Mosaic → Closing

**C · Грузия на машине** (60 photos · 15 notes · 8 places, Russian with English lines) · 75.0 s
Trailhead → Days 1–2 → Clothesline *Тбилиси, первые шаги* → Days 3–4 → Hero *Военно-Грузинская дорога* → Field notes *Церковь над облаками…* → Film roll (12) → Days 5–6 → Clothesline → Blanket → Days 7–8 *Kutaisi & the canyons* → Blanket → Days 9–10 → Clothesline → Campfire *Last glass of Saperavi…* → Film strip → Mosaic → Closing

---

## 11. Technical notes for the Flutter build

- **Determinism.** Seeds are `hash(memory.id + scene/photo id)`, and the grain is re-seeded with `floor(T·12)`. Export renders `renderFrame(T = i / fps)` for every frame (the reference used 30 fps, H.264, CRF 21).
- **Mapping to Flutter.** `CustomPainter` for each layer:
  - `drawImageRect` with cover-fit
  - `saveLayer` + `BlendMode.softLight` / `multiply` for grades
  - `MaskFilter.blur` for shadows
  - `TextPainter` for the fonts above
  - a clip rect for the write-on effect
  
  Stamps draw into a `PictureRecorder` layer and then erase speckles with `BlendMode.dstOut`.
- **Preload.** Decode all backgrounds and photos (downscaled to at most 1080 px on the long side) before T = 0. Nothing loads mid-film.
- **Contrast (at least 4.5 : 1 for all text).** Measured on the Green backgrounds:
  - On paper and pages: 10–12.6 : 1.
  - Over sky and fog (opening, clothesline, closing): 9–10.6 : 1 on the mean background, plus a cream mist halo (`shadowBlur = 0.35 × size`). The halo protects the darkest 5 % where a trunk crosses behind a letter.
  - Text over busy photos (campfire, lake, chapter line, signature) always sits on a paper slip.
  - When Sun or Frost backgrounds arrive, re-measure the same zones. Wherever the darkest 5 % falls below 4.5 : 1, use a slip.
- **Season swap.** Keep the `BG` table keyed by scene and add `sun/` and `frost/` folders with the same file names and their own fraction tables. Grades stay per time of day; the season only swaps photographs (and may lower grade strength).
- **No third-party logos** appear in any background or prop. The map is fictional line art, with no tiles and no streets.

---

## 12. Files

| Path | What |
|---|---|
| `FIELD_NOTES_SPEC.md` | This document |
| `prototype/Field-Notes-prototype.html` | Self-contained clickable prototype: all three films, reduce motion, music, scene list, rule checks |
| `prototype/index.html` + `prototype/src/*` | The same prototype as separate files: `app.jsx`, `field-notes-engine.js`, `field-notes-examples.js`, `prototype.css` |
| `reference/Field-Notes-reference-4-day-hike.mp4` | 1080 × 1920, 30 fps, H.264 + AAC, 70.0 s |
| `backgrounds/green/*.jpg` | The 14 Green backgrounds (12 scene backgrounds plus `13_route_map` and `14_camp_morning`), full size, named by scene; a lighter copy is in `prototype/backgrounds/green/` |
| `fonts/*.woff2`, `fonts/*.ttf` | The five merged Latin + Cyrillic faces, with `OFL.txt` |
| `audio/field-notes-loop-96bpm.mp3` | 8-bar placeholder music loop used by the prototype |
| `tools/` | Node renderer (`render-mp4.js`, `stills.js`), music synthesizer, font merger |

Tape, pins, pegs, stamps, the route and the grain are procedural layers; the map and camp scenes are bundled photographs.
