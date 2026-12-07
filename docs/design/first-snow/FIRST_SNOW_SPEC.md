# First Snow — memory film template spec

Storyni memory film template for any memory that happened **in winter**. It is built only from snow, ice, frost, condensation and winter light, never from landscapes: the user's photos carry the place, and the template carries the season. The look follows the 10 reference frames (`01`–`10`). They show the light, palette, materials and composition. Everything in them that is a person, a photo or a word is a placeholder.

**How it differs from the other Storyni films.** Sky Story has soft sky and polaroids in daylight. Golden Vows is ivory and gold. Neon Night is saturated colour. Field Notes is paper and ink. First Snow is cold white, ice blue and blue hour, and its only warm colour is amber light. Its signature motion is **ice that cracks and shatters on the beat**, and its signature finale is **a six-armed snowflake made of the film's own prints**.

Files that come with this spec:

| File | What it is |
|---|---|
| `engine.js` | Reference engine. `FirstSnow.plan(memory)` → film, `FirstSnow.renderFrame(ctx, T, film, {reduce})` draws any moment. This is the source of truth for every number in this document. |
| `first-snow-prototype/` | Clickable HTML + JSX prototype that plays the three example films (open `index.html`) |
| `first-snow-ski-week.mp4` | Reference render of the 5-day ski week, 1080×1920, 30 fps, with a placeholder track on the beat grid |
| `first-snow-plates.json` | Background plates to generate: size, files, empty areas |
| `plates/` | The reference frames as clean plates (photos and text removed, transparent photo holes) and `slots.json` with every slot's position |
| `textures/` | Procedural textures as files: frost (border and full), snow surfaces, grain tiles, flake sprite |
| Design canvas | Player, one board per scene, look/type/layers, reference frames, plates |

---

## 1. Colour

| Token | Hex | Use |
|---|---|---|
| snow | `#F6F9FC` | snow highlights, print paper `#F8F8F5` |
| snowShade | `#DCE6F1` | snow in shade |
| ice | `#BFD8EA` | ice tint, frame glass |
| iceDeep | `#7FA6C6` | ice edges, crack shadows |
| silver | `#C9D3DE` | secondary text on dark |
| blueHour | `#2C4570` | blue-hour fields, snow at dusk |
| navy | `#14213D` | darkest sky, UI ground |
| ink | `#22385F` | **all text on snow** (≥ 4.5:1 on `#F6F9FC`) |
| dusk | `#D9A0AE` | pink sky band only |
| gold | `#EFC58C` | low gold sky band only |
| amber | `#FFB45E` / deep `#E6852F` | **the only warm accent**: candle, balloon flame, lamp, mug glow, string lights, done-ticks |
| cream | `#FBEAD0` | serif titles on dark |

Sky bands for the snowfall day transition (top → bottom):
- **dawn:** `#1E3159 → #4E6EA3 → #A9C1E2 → #C9D8EE → #8FA7CC`
- **noon:** `#9FB7D3 → #D3E1EE → #F3F7FB → #D2DEEB`
- **dusk** (frame 04): `#16233F → #30466F → #B78C9F (pink) → #E4B99A → #E9C590 (gold) → #55688F → #22355A`
- **night:** `#070E1F → #13234A → #1F3563 → #162749`

The time of day comes from the first photo of the chapter: before 10:00 is dawn, before 15:00 noon, before 18:00 dusk, and later is night.

## 2. Type (bundled, every face renders Latin and Cyrillic)

| Role | Face | Where | Size @1080 |
|---|---|---|---|
| Finger in frost | **Pangolin** 400 (fallback for missing glyphs: Neucha) | opening name, Day N, list, note line, words in condensation | 92–210 px |
| Pressed into snow | Pangolin, drawn as an imprint: highlight +3.5 % offset, shadow −2 %, ink `rgba(26,48,90,.95)` | footprints place names, Day N corner, ending name and dates | 56–140 px |
| Captions on prints | **Caveat** 600 (fallback: Marck Script) | print borders, warm evening, film strip | 36–60 px |
| Titles | **Cormorant Garamond** Italic 500 | chapter titles, dates, lines on bands | 52–76 px |
| Hero title | **Cormorant SC** 500, tracking 14 % | hero caption | 44–64 px |
| Label strips, counts | **PT Mono** 400 | times on paper strips, ending counts, hero counter | 24–34 px |
| App UI (outside the film) | Manrope 600 | – | – |

Text rules:
- **Never cut with "…".** Every text block uses `fit(text, maxWidth, maxLines, size, minSize)`. It shrinks in 2 px steps down to the minimum size, then wraps to up to 3 lines. If a line still doesn't fit, the planner gives it to a scene with more room (the note page or a band).
- **Contrast.** Text on snow is `ink` and either sits on a soft band (`lineBand`: snow at 82 % or navy at 55 %, feathered) or carries a white or navy shadow. Finger writing over a bright sky is navy at 62–72 %, and over a night sky it is cream at 88 % with a dark shadow.
- Words are only the user's own captions, note lines, places or titles, or fixed design labels: `Day N` / `Days a–b` (RU `День N` / `Дни a–b`), the count labels, month names, `Storyni`, and the hero counter `03 / 05` (chapter number / chapter count).
- A **captioned photo shows its caption, never its time**. A time (`HH:MM`, mono or marker) appears only on uncaptioned photos, and only in scenes that label every print (scattered, icicle line, pair or frozen strips).

## 3. Layers (every scene)

1. **Background plate:** photographic (see §8) or procedural (snow surface, sky gradient, blue-hour window).
2. **Plate overlay** with alpha: the reference frame with transparent holes where photos go (frost on glass, icicle row, film strip, ice frame).
3. **Photo slots:** positions are fractions of the frame, so plates can be swapped.
4. **Snow, ice and frost effects** (procedural): snowfall, frost growth, cracks, shards, powder bursts, sparkle, melting flakes, drips, steam.
5. **Text.**
6. **Fine grain:** a 256 px noise tile in overlay blend at 7 %, 4 tiles cycling at 24 fps.

Finger writing and wipes are made by **cutting the frost layer** (`destination-out` with a 12 % soft edge), then tinting the letters. This is why the frost plates are delivered as separate alpha PNGs.

## 4. Clock and beat grid

- The film is a pure function of film time `T` (seconds). `renderFrame(ctx, T, film)` has no state between frames. Every random value is `hash(seed, index)`.
- Every duration and event is in **beats** of the music clock: `beat = 60 / bpm`, and the track is 80–100 bpm (calm piano, soft bells or ambient). Scene lengths are whole or half beats, and accents fall on beats: crack, shatter, print landing, wipe, footstep pairs. A different track rescales the whole film.
- Scenes are back to back. The last **½ beat** of each scene crossfades into the next (sine ease). The film fades up from navy over 0.6 beat and down over the last 0.8 beat.
- Flutter mapping: one `CustomPainter` per layer group, driven by a single `AnimationController` whose value is `T`. Photos are decoded (`precacheImage`) before their scene starts. Music is a separate `AudioPlayer` that acts as the master clock (`T = position`).

## 5. Scenes

Coordinates are in the 1080×1920 design frame, and `b` is the beat. "Line" is the note line chosen for the scene. It appears at the given beat and stays for at least **0.8 s + 1 s per 12 characters**, and the scene lengthens if it needs to.

### 5.1 Opening — on plate `p04` (frame 04) · 8 b
Frame 04 is the background, with its "Day 3" and "Market night" removed. Its frost border, dusk band, falling flakes and frost-glass balloon stay. The candle in the balloon flickers (a procedural amber glow at 540,955), light snow falls over it, and the plate pushes in by 3 %. The **memory name is finger-written** where "Day 3" was (Pangolin 200 → 96 px, up to 3 lines, centred at y ≈ 1420) over b1.5–4.5. The dates in Cormorant Italic 66, cream, take the place of "Market night" over b4.5–5.5.
*Reduce motion:* no push-in, snowfall at half speed.

### 5.2 The list (quests) — on plate `p09_frost` · 3 + 1.5 b per quest · skipped when there are none
Frame 09's glass with every patch frosted over. The frost-mark balloon sits at the top. Each quest is finger-written into the condensation over 1 b, starting 1.5 b after the one before. A **done** quest then gets a wiped streak and an amber tick (≈0.6 b), and a skipped quest keeps its empty ring.

### 5.3 Day transition — on frame 05, one per chapter (a day or a group of days)
Both variants use frame 05 (top-down blue-hour snow, footprint trail, pressed balloon) with its "DAY 4", "Alta" and "Bergen" removed. `Day N` / `Days a–b` is **pressed into the snow** where "DAY 4" was (124 px).
**Footprints variant, used only when the memory has 2+ distinct places · 5 b (4 b short).** It starts from `p05_clean` (the trail removed). The real trail from `p05_trail` is revealed **step by step along its path** (a 120 px mask following the trail polyline in `slots.json`) from b0.3 to the end − 1.2 b, with a slow push-in of 2.5 %. The previous place is pressed where "Bergen" was, places in the middle are pressed beside the trail as the steps reach them, and the new place is pressed where "Alta" was, next to the balloon. The chapter title is in serif under the day label.
**One-place variant, for single-place or unknown-place memories · 4 b (3 b short).** The full trail from `p05_trail`, the day label pressed over b0.2–1.2, and the chapter title pressed where "Alta" was over b1–1.9. For a 1-day memory the chapter title itself is pressed large and there is no Day N.

### 5.4 Hero (1 photo) — on plate `p02` (frame 02) · 7 b
Frame 02 with a transparent hole where its photo was, so the ice frame, the snow clumps and the large soft flakes are the reference's own. The photo sits in the hole (`slots.hero`) **under a frosted ice slab**. Cracks spread over b0.6–2, the ice **shatters on b2** with a **powder-snow burst** around the frame, and a slow push-in of +6 % runs to the end. The caption is in **spaced small caps** where "HOT CHOCOLATE RESCUE" was (y 1512), with the counter `NN / NN` (chapter / chapters) under it.
*Reduce motion:* the ice fades out (no cracks, no shards, no burst), no push-in.

### 5.5 Frozen photo (1 photo) — on plate `p03_single` (frame 03, prints removed) · 6 b
The sunlit snow of frame 03 with both prints, the label strips and the shards removed. A centred print with a white border, 840 wide (landscape) or 640 (portrait). Frost **creeps in from the edges** over b0–2.2, cracks run over b2.2–3, and **the ice shatters on b3**. Shards land and sparkle under the print, then a slow push-in of +4 %. The paper label strip (PT Mono; caption, or time when uncaptioned; up to 2 lines) appears with the reveal.

### 5.6 Pair / frozen reveal (2 photos) — on plate `p03_pair` (frame 03) · 7 b
Frame 03 with holes where its two prints are (`slots.pair`). Its paper label strips are kept and their text removed. Each print is drawn as paper plus the photo with a 14 px border. The photo with the **higher quality score** is frozen in an ice block: cracks over b1.5–3.5, **shatter on b3.5**, shards left on the snow below. The caption or time is set in mono on the reference's own strips (`slots.pairStrips`). This counts as a reveal.

### 5.7 Scattered on snow (4–6 prints) — ref 07 · 3 + n b
Instant prints at slight angles (±0.06 rad) in a 2-column layout (layouts for 4, 5 and 6 are in `engine.js` `SCAT`). **One print lands per beat**: it drops from scale 1.18 with a puff of powder. Snowflakes settle on the prints and **melt into droplets** over ~1.2 s. Each print has a marker caption, or its time, on its bottom border. Line on a snow band at the bottom after the last print lands.

### 5.8 Icicle line (3–5 photos) — on plates `p08_3` / `p08_4` / `p08_5` (frame 08) · 2.5 + 1.25 n b
Frame 08 with holes in its photo slots (`slots.icicle`) and the captions removed from the paper. The icicles, pegs, twine, polaroid paper and bokeh are the reference's own. The plate has variants for **3 slots** (middle prints; both edge prints and pegs removed, twine redrawn), **4 slots** (left edge kept) and **5 slots**. The photos **develop like instant prints**, one every 0.9 b, from grey to full colour. Captions or times are written on the paper in Caveat. **Drops fall from the 11 real icicle tips** on their own periods, and the camera pushes in by 3.5 %. There is no pan, because the plate is a single fixed frame.

### 5.9 Film strip and montage (3–15 photos) — on plate `p01` (frame 01) · 1 + 3.5 b per set of 5
Frame 01 with holes in its 5 frames (`slots.strip`, rotated 15°, about 330 px). The frosted strip, sprockets, frost crystals and light-leak arc are the reference's own. Photos fill the frames in order middle → down → up (3, 4, 2, 5, 1), each fading in from frost over 0.7 b. **The strip is also the montage:** with more than 5 photos, the set changes every 3.5 b with a frost flash, so up to 3 sets (15 photos) fit in one scene. A frame without a photo stays frozen over (ice and fern frost), so no photo is ever repeated. A caption from the set is written in marker at the bottom right, and the camera drifts slightly along the strip.
*Reduce motion:* no drift.

### 5.10 Frosted window, multi (2–6 photos) — on plates `p09` + `p09_frost` (frame 09) · 2.5 + 1.25 n b
`p09_frost` is frame 09 with every patch frosted over, and `p09` is frame 09 with holes in its 6 wiped patches (`slots.window`, ellipses), so the dark wiped rims and drips are the reference's own. Patches are used in this order: 2 → TL+MR, 3 → TL+MR+BL, 4 → top four, 5 → all but BR, 6 → all. **One patch is wiped clear per 1.25 b**: a left-to-right wipe over 0.7 b reveals the photo behind the glass plus the patch's rim and drips. Captions are finger-written in the condensation under their patch, where "us" and "so cold" were, and the line goes on a navy band at the bottom. Frost at the top, melting at the bottom, as in the reference.

### 5.11 Note page — on plate `p09_frost` · 7 b, lengthened for reading · **once per film**
Frame 09's frosted glass with **one large wiped patch** (800×660 at 540,660, drawn with a dark soft rim and 4 drips). It shows the photo the line belongs to. **The trip's strongest line is finger-written large** in the condensation below (Pangolin 108 → 64 px, up to 3 lines, about 22 characters per second). It is never placed directly after a frosted-window scene.

### 5.12 Warm evening (2–4 photos) — on plate `p10` (frame 10) · 3 + 1.4 n b
Frame 10 with its photos removed. The blue-hour window, amber lamp with bokeh, mug and steam are the reference's own, and steam keeps rising over the mug procedurally. Prints (thin border, warm rim light) take the reference's positions and tilts (`WARM_SLOTS`). They enter from above one per 1.1 b, then **drift slowly downward like falling snow** (18 px/s) while swaying. Captions are in cream marker under the prints, and the line is in cream serif at the top.

*(The snow-globe montage has been removed. Its job — showing many photos quickly — is done by the film-strip montage, 5.9.)*

### 5.14 Finale — on plate `p06` (frame 06, flake and prints removed) · 9 b
The snowy, blurred background of frame 06. All of the film's photos fly in from seeded positions off screen (staggered over 3 b, 1.1 b each) and **assemble into a six-armed snowflake of instant prints**. A glowing hexagon sits at the centre with the frost-glass balloon in it. Per arm there are ⌊N/6⌋ prints, filled in this order: spine 1, 2, 3, then side branches at node 2.75, spine 4, branches at 3.85, spine 5, inner branches at 1.95, spine 6. The print size is set so the flake fills a 515 px radius, capped at 250 px. **15 photos:** 2 per arm, big prints, 3 strays. **60 photos:** 10 per arm, small prints, long branched arms. The N mod 6 leftover photos are **stray prints drifting** in the foreground. The flake turns slowly and snow thickens from b5.
*Reduce motion:* no turning or drifting.

### 5.15 Ending — on plate `p05_trail` (frame 05) · 7 b
Frame 05 (trail and pressed balloon). The **memory name is pressed into the snow** letter by letter (b0.4–2.4, Pangolin 132 → 80 px, centred at x 640). Then the dates (b2.2–3), then the **non-zero counts** in mono (`5 days · 35 photos · 8 notes · 7 places`; places only when there are 2 or more; wraps to 2 lines rather than cut). The signature band (b4–5) holds the frost-mark balloon, `Storyni` and `{first name} · {Month YYYY}`. The last snowflakes thin out, and the film fades to navy.

### Snowfall (shared)
There are 3 depth layers: far (110 × 2–4 px, 55–80 px/s, sharp), mid (55 × 5–9 px, 95–140 px/s) and near (10 × 26–46 px, 190–260 px/s, blurred bokeh), plus optional large crystal sprites. Each flake's position is `(seed + speed·T) mod height`, with a sine sway and wind. Particle cap: **≤ 180 particles on screen** at density 1 (the finale peaks at density 1.4 ≈ 250). Flakes are drawn from 2 pre-rendered sprites, so a mid-range phone keeps 60 fps.

### Ice cracks (shared)
Cracks are **pre-defined** for each scene seed: 11 radial polylines (15 points each) from the impact point, plus 2 ring polylines. Shards are the quads between neighbouring rays and rings, 33 in all. The crack reveal is the drawn prefix length of each polyline, and the shatter moves each shard along `outward · e + gravity · e²` with rotation and fade. Every seed's pattern can be exported once as vector paths, so the phone and the MP4 export match exactly.

## 6. Scene choice and rhythm

**Steps** (`plan()` in `engine.js`):
1. **Chapters.** One per day, or one per group of 2–4 days when the budget is tight. 1-day memories use the chapter titles' time ranges. A day transition opens each chapter: footprints if the memory has 2+ places, otherwise snowfall. A 1-day memory with one chapter has no transition.
2. **Moments.** Within a chapter, a gap of more than 45 min or a moment longer than 75 min starts a new moment. The photo that carries the **strongest line** becomes the note page.
3. **Budget.** `K = ⌊(75 s / beat − fixed beats) / 7.6⌋` moments. Fixed beats are the opening, the list, the transitions, the finale and the ending. The closest neighbouring moments (smallest time gap plus size) are merged until there are K. Up to 3 strong single photos (quality ≥ 0.85, or captioned) and one pair are protected so the reveals survive.
4. **Scene type** for each moment, taking the first candidate that passes the rules:
   - 1 photo → hero if quality ≥ 0.85, otherwise frozen photo
   - 2 photos → pair reveal (warm evening if after 17:30)
   - 2–4 photos after 17:30 → warm evening
   - 2–3 photos, or a moment within 15 min → icicle line or film strip
   - 4–8 photos within 75 min → scattered on snow
   - 6+ photos → film strip (montage); otherwise frosted window, then film strip, icicle line
   - the strongest line → note page
5. **Rules:**
   - never the same scene type twice in a row (frosted window and note page count as one family);
   - **variety first:** of the candidates that pass, take the least-used type, so no type repeats before every fitting type has been used;
   - **reveals** (hero, frozen, pair): at most 3 per film, never back to back;
   - a single photo that can't be a reveal joins the next moment (or the previous scene);
   - extra photos beyond a scene's maximum are trimmed, keeping the photos with notes first and then the highest quality.
6. **Coverage.** Films under 30 photos show every photo at least once in a scene. Bigger films show at least 70 %, and the trimmed photos go to film-strip montages (sets of 5, up to 15 per scene) first. **All photos appear in the finale.**
7. **Lines** belong to their scene's photos, one per scene. If the film is over budget, the line that lengthens its scene most is dropped first (never the strongest line), and then multi-photo scenes are trimmed toward their minimum.
8. **Fit.** The planner tries every chapter grouping with full and short transitions. It scores each plan on staying within the limit, variety, reveals, lines and finer chapters, and picks the best. Films of up to 20 photos aim at ≤ 55.5 s, and others at ≤ 75 s. Short films are stretched by up to ×1.35 toward 45 s.
9. **Hold time.** No photo is held in focus for longer than ~3 s unless its line needs the reading time (hero 7 b ≈ 4.6–5 s, of which ~3 s is clear after the reveal).

### How the film stretches and shrinks
| Memory | Photos | Days | Length | Scenes | Transitions | Shown in scenes | Reveals | Rules |
|---|---|---|---|---|---|---|---|---|
| birthday (as designed) | 15 | 1 | 55.0 s @ 84 bpm | 11 | 2 | 15/15 | 2 | all pass |
| ski week (as designed) | 35 | 5 | 74.7 s @ 92 bpm | 16 | 3 | 30/35 | 3 | all pass |
| Norway (as designed) | 60 | 8 | 74.1 s @ 100 bpm | 15 | 2 | 42/60 | 3 | all pass |
| 30 photos · 1 day | 30 | 1 | 72.1 s @ 92 bpm | 14 | 2 | 28/30 | 2 | all pass |
| 30 photos · 5 days | 30 | 5 | 74.0 s @ 92 bpm | 16 | 3 | 25/30 | 3 | all pass |
| 15 photos · 5 days | 15 | 5 | 53.8 s @ 92 bpm | 12 | 3 | 15/15 | 1 | all pass |
| 60 photos · 5 days, 1 place | 60 | 5 | 73.8 s @ 100 bpm | 16 | 3 | 42/60 | 3 | all pass |
| 60 photos · 8 days, 7 places | 60 | 8 | 74.1 s @ 100 bpm | 15 | 2 | 42/60 | 3 | all pass |


- **15 photos:** about 5–7 photo scenes, 2–3 reveals. Every photo appears in a scene. The finale has big prints, 2 per arm and 3 strays.
- **30 photos:** 8–9 photo scenes, usually with one film-strip montage, and 70–95 % of photos shown.
- **60 photos:** 9–10 photo scenes, with a film-strip montage of 10–15 photos (3.5 b per set of 5), 70 % shown and 60 in the finale (10 per arm).
- **1 day:** chapters come from the chapter titles' time ranges, and the snowfall transition carries the chapter title.
- **5 days:** per-day or 2-day chapters.
- **8 days:** chapters of 2–4 days. With 2+ places the footprints route carries up to 4 place names per chapter.

## 7. Example films (placeholder photos, sample user words)

### A. Winter birthday at home — 1 day · 15 photos · 2 notes · 1 place · no quests
Track: 84 bpm (beat 0.714 s) · length **55.0 s**

| # | Scene | Beats | Start (s) | Length (s) | Photos | Line |
|---|---|---|---|---|---|---|
| 1 | Opening | 8 | 0.0 | 5.7 | – |  |
| 2 | Day · snowfall (Before the guests) | 3 | 5.7 | 2.1 | – |  |
| 3 | Hero · ice frame | 7 | 7.9 | 5.0 | 1 |  |
| 4 | Scattered on snow | 8 | 12.9 | 5.7 | 5 |  |
| 5 | Pair · frozen reveal | 7 | 18.6 | 5.0 | 2 |  |
| 6 | Day · snowfall (The party) | 3 | 23.6 | 2.1 | – |  |
| 7 | Warm evening | 7 | 25.7 | 5.0 | 3 |  |
| 8 | Icicle line | 6.5 | 30.7 | 4.6 | 3 |  |
| 9 | Note page | 11.5 | 35.4 | 8.2 | 1 | “Thirty candles and every person I love squeezed into one small kitchen” |
| 10 | Finale | 9 | 43.6 | 6.4 | all 15 |  |
| 11 | Ending | 7 | 50.0 | 5.0 | – |  |

Rule check: ✓ No scene type twice in a row; ✓ Reveals: 2 (≤3, never back to back); ✓ Photos shown in scenes: 15/15 (all), all 15 in the finale; ✓ Length 55.0 s (≤ 75 s); ✓ Note page once

### B. Ski week — 5 days · 35 photos · 8 notes · 1 place · 4 quests (rendered to MP4)
Track: 92 bpm (beat 0.652 s) · length **74.7 s**

| # | Scene | Beats | Start (s) | Length (s) | Photos | Line |
|---|---|---|---|---|---|---|
| 1 | Opening | 8 | 0.0 | 5.2 | – |  |
| 2 | The list | 9 | 5.2 | 5.9 | – |  |
| 3 | Day · snowfall (Days 1–2 / First tracks) | 3 | 11.1 | 2.0 | – |  |
| 4 | Frosted window | 9 | 13.0 | 5.9 | 5 | “Первый спуск — и сразу в сугроб” |
| 5 | Pair · frozen reveal | 7 | 18.9 | 4.6 | 2 |  |
| 6 | Icicle line | 6.5 | 23.5 | 4.2 | 3 |  |
| 7 | Frozen photo | 6 | 27.7 | 3.9 | 1 |  |
| 8 | Warm evening | 6 | 31.6 | 3.9 | 2 |  |
| 9 | Day · snowfall (Days 3–4 / The black run) | 3 | 35.5 | 2.0 | – |  |
| 10 | Film strip | 10 | 37.5 | 6.5 | 10 | “Legs shaking at the top, grinning at the bottom” |
| 11 | Day · snowfall (Day 5 / Last lift) | 3 | 44.0 | 2.0 | – |  |
| 12 | Hero · ice frame | 7 | 46.0 | 4.6 | 1 |  |
| 13 | Note page | 13 | 50.5 | 8.5 | 1 | “Five days of falling over and laughing about it. Best week of the winter.” |
| 14 | Scattered on snow | 8 | 59.0 | 5.2 | 5 |  |
| 15 | Finale | 9 | 64.2 | 5.9 | all 35 |  |
| 16 | Ending | 7 | 70.1 | 4.6 | – |  |

Rule check: ✓ No scene type twice in a row; ✓ Reveals: 3 (≤3, never back to back); ✓ Photos shown in scenes: 30/35 (≥70%), all 35 in the finale; ✓ Length 74.7 s (≤ 75 s); ✓ Note page once

### C. Norway road trip — 8 days · 60 photos · 15 notes · 7 places
Track: 100 bpm (beat 0.600 s) · length **74.1 s**

| # | Scene | Beats | Start (s) | Length (s) | Photos | Line |
|---|---|---|---|---|---|---|
| 1 | Opening | 8 | 0.0 | 4.8 | – |  |
| 2 | Day · footprints (Days 1–4: Oslo → Lillehammer → Ålesund) | 5 | 4.8 | 3.0 | – |  |
| 3 | Hero · ice frame | 7 | 7.8 | 4.2 | 1 |  |
| 4 | Frosted window | 10 | 12.0 | 6.0 | 6 | “Ferry at dawn, coffee in paper cups” |
| 5 | Film strip | 11.5 | 18.0 | 6.9 | 14 | “Trondheim: cathedral, rain, then snow” |
| 6 | Day · footprints (Days 5–8: Trondheim → Bodø → Tromsø → Alta) | 5 | 24.9 | 3.0 | – |  |
| 7 | Scattered on snow | 9.5 | 27.9 | 5.7 | 4 | “Снег до самого моря” |
| 8 | Note page | 13.5 | 33.6 | 8.1 | 1 | “Eight days, one tiny car, and the whole country turned white around us” |
| 9 | Icicle line | 6.5 | 41.7 | 3.9 | 3 |  |
| 10 | Frozen photo | 6 | 45.6 | 3.6 | 1 |  |
| 11 | Frosted window | 10 | 49.2 | 6.0 | 6 |  |
| 12 | Pair · frozen reveal | 7 | 55.2 | 4.2 | 2 |  |
| 13 | Warm evening | 8.5 | 59.4 | 5.1 | 4 | “Alta: the last road on the map” |
| 14 | Finale | 9 | 64.5 | 5.4 | all 60 |  |
| 15 | Ending | 7 | 69.9 | 4.2 | – |  |

Rule check: ✓ No scene type twice in a row; ✓ Reveals: 3 (≤3, never back to back); ✓ Photos shown in scenes: 42/60 (≥70%), all 60 in the finale; ✓ Length 74.1 s (≤ 75 s); ✓ Note page once


Every reference frame appears at least once across the three films: 04 in all openings, 05 in every day transition and ending (the animated footprints route only in Norway; the birthday has none), 02 hero, 03 pair and frozen, 07 scattered, 08 icicle line, 01 film strip and montage, 09 frosted window, list and note page, 10 warm evening, 06 finale.

## 8. Background plates
**Current build:** the reference frames themselves are the plates. Their photos and words are removed (`plates/*.webp`; the PNG-alpha ones have transparent holes where the photos go), and every photo slot is measured in `plates/slots.json` (1080×1920 frame coordinates). Built by `mkplates.py`: the frames are upscaled from 768 px, so a higher-resolution regeneration of the same frames is the next step. Use the list below as the brief for those final plates.

All plates must be clean: no photos, no text, no people and no landscapes (no mountains, trees, skylines or northern lights). The dashed areas on the design canvas, listed below, must stay calm. `engine.js` uses a plate when one is loaded (`FirstSnow.setPlates({id: image})`) and draws the procedural version otherwise. Machine-readable copy: `first-snow-plates.json`.

#### `dusk_frost_window` — ref 04
- **Used by:** opening, snowday (dusk)
- **Files:** dusk_sky.jpg, dusk_frost_overlay.png (alpha) — 1080×1920 unless noted
- **Description:** Dusk sky seen through a window: deep blue at the top, a pink band, a low gold band, blue again at the bottom. Overlay: fern frost that is dense along all four edges and fades to a light haze in the middle, on transparent PNG so the finger-writing can cut through it.
- **Empty areas** (x, y, w, h as fractions of the frame):
  - Balloon emblem: `[0.26, 0.20, 0.48, 0.32]`
  - Finger-written name / Day N: `[0.09, 0.56, 0.82, 0.18]`
  - Serif title: `[0.15, 0.75, 0.70, 0.08]`
- **Notes:** Also needed in dawn, noon and night colourings for the snowfall day transition (4 sky files, one shared frost overlay).

#### `snow_topdown_bluehour` — ref 05
- **Used by:** footprints, ending
- **Files:** snow_topdown_bluehour.jpg — 1080×1920 unless noted
- **Description:** Untouched fresh snow seen from straight above at blue hour. Even, fine crystal texture, a few very soft undulations, no footprints, tracks, objects or horizon.
- **Empty areas** (x, y, w, h as fractions of the frame):
  - Day label: `[0.06, 0.04, 0.55, 0.12]`
  - Route + place names: `[0.06, 0.20, 0.86, 0.80]`
  - Ending name / dates / counts: `[0.08, 0.40, 0.84, 0.30]`
- **Notes:** Footprints, the pressed balloon and pressed text are procedural on top.

#### `snow_sunlit` — ref 03
- **Used by:** frozen, pair
- **Files:** snow_sunlit.jpg — 1080×1920 unless noted
- **Description:** Sunlit fresh snow from above with one soft diagonal band of warm light from top right and a gentle blue shadow drift at the bottom.
- **Empty areas** (x, y, w, h as fractions of the frame):
  - Print(s) + ice slab: `[0.06, 0.17, 0.88, 0.52]`
  - Label strips: `[0.06, 0.70, 0.88, 0.08]`
  - Line band: `[0.00, 0.78, 1.00, 0.14]`

#### `snow_fresh_topdown` — ref 07
- **Used by:** scattered
- **Files:** snow_fresh_topdown.jpg — 1080×1920 unless noted
- **Description:** Bright powder snow from above, sparkly crystals, slight wind ripples, cool white with pale blue shade.
- **Empty areas** (x, y, w, h as fractions of the frame):
  - 4–6 prints: `[0.05, 0.10, 0.90, 0.80]`
  - Line band: `[0.00, 0.88, 1.00, 0.10]`
- **Notes:** Sparkle and melting flakes are procedural.

#### `icicle_row` — ref 08
- **Used by:** icicle line
- **Files:** icicle_row_bg.jpg, icicle_row_overlay.png (alpha) — 1080×1920 unless noted
- **Description:** Background: soft blue-white bokeh of falling snow, no objects. Overlay: a row of clear icicles hanging from a frosted edge across the top, 2160 px wide so it can pan.
- **Empty areas** (x, y, w, h as fractions of the frame):
  - Icicles (overlay only): `[0.00, 0.00, 1.00, 0.34]`
  - Twine + pegged prints: `[0.00, 0.42, 1.00, 0.40]`
  - Line band: `[0.00, 0.84, 1.00, 0.12]`
- **Notes:** Overlay is 2160×700. Drops are procedural.

#### `frosted_window` — ref 09
- **Used by:** frosted window, note page, the list
- **Files:** window_outside.jpg, window_frost_overlay.png (alpha) — 1080×1920 unless noted
- **Description:** Outside: dim blue-hour view, fully defocused, a few warm bokeh lights low down. Overlay: dense fern frost and fine condensation over the whole glass with a few drip trails, on transparent PNG so wipes and finger text can cut through it.
- **Empty areas** (x, y, w, h as fractions of the frame):
  - Wiped patches (2×3 grid): `[0.06, 0.13, 0.88, 0.72]`
  - Note: big patch: `[0.10, 0.14, 0.80, 0.40]`
  - Note: line in condensation: `[0.06, 0.58, 0.88, 0.22]`
- **Notes:** The whole overlay is cut procedurally.

#### `bluehour_window` — ref 10
- **Used by:** warm evening
- **Files:** bluehour_window.jpg — 1080×1920 unless noted
- **Description:** Inside looking out: deep blue-hour window, a warm amber lamp glow with soft bokeh at bottom left, a wooden sill at the bottom, dark window frame edge on the left. Empty sill centre (the mug is drawn on top so its steam can move).
- **Empty areas** (x, y, w, h as fractions of the frame):
  - Drifting photos: `[0.06, 0.06, 0.88, 0.72]`
  - Mug on sill: `[0.35, 0.82, 0.30, 0.16]`
  - Line: `[0.06, 0.04, 0.88, 0.10]`

#### `ice_blue_haze` — ref 02
- **Used by:** hero
- **Files:** ice_blue_haze.jpg — 1080×1920 unless noted
- **Description:** Soft steel-blue haze with very defocused falling snow, slightly lighter in the centre, no objects.
- **Empty areas** (x, y, w, h as fractions of the frame):
  - Photo + ice frame: `[0.10, 0.12, 0.80, 0.55]`
  - Small-caps title + counter: `[0.08, 0.70, 0.84, 0.12]`
- **Notes:** Large foreground flakes are procedural.

#### `snow_bokeh_soft` — ref 06
- **Used by:** finale
- **Files:** snow_bokeh_soft.jpg — 1080×1920 unless noted
- **Description:** Bright snowy blur: pale sky fading into white snow, out-of-focus, soft round bokeh. No trees or landscape shapes.
- **Empty areas** (x, y, w, h as fractions of the frame):
  - Snowflake of prints: `[0.02, 0.20, 0.96, 0.55]`
  - Stray prints: `[0.00, 0.10, 1.00, 0.80]`


### Procedural textures (delivered as files in `textures/`)
- `frost_border.png`, `frost_full.png`: fern frost on transparent, 540×960, drawn at 2× (the softness is part of the look). Generated from seeded fronds. For growing frost the engine draws the frond segments in growth order instead.
- `snow_day.png`, `snow_sun.png`, `snow_bluehour.png`: top-down snow surfaces, 540×960, drawn at 2×.
- `grain_0..3.png`: 256 px noise tiles.
- `flake_sprite.png`: six-armed crystal, blurred.
- `dot_sprite.png`: soft snow dot.

## 9. Reduce motion
No camera drift (no push-ins, pans, rotation or bobbing), no shaking, and cracks become a simple fade of the ice. Snowfall runs at half speed and photos don't drift. Scene order and timings stay the same.

## 10. Technical notes
- 9:16 vertical, designed at 1080×1920, with every coordinate in frame units. `renderFrame` scales to any canvas size.
- Images are loaded before a scene starts. The engine pre-renders one 256 px blurred copy per photo for the ice slabs.
- Expensive textures (frost, snow surface, sprites, grain) are generated once per seed and cached. Per frame the engine only composites, so nothing is simulated.
- MP4 export renders `T = frame / fps` for each frame, exactly like the reference render.
