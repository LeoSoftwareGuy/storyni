# Sunkissed — film template spec

Warm-weather template for Storyni: beach holidays, summer city breaks, Tuscany in July. Vertical 9:16, 45–75 s, played in-app.
Palette: gold `#E9B04C`, coral `#E46F55`, cream `#FBF1DE`, paper `#FBF8F1`, ink `#4A3022`, one turquoise accent `#2FA89F`.
Hand lettering: Caveat 500/700 (bundled as a font file, not loaded from the web).
Recurring character: a small coral-and-cream striped hot-air balloon.

The reference implementation is the prototype artboard (`Main.dc.html`). Everything in it is drawn by `renderFrame(T)`, a pure function of film time `T`. It uses no timers and no CSS animation, and all randomness is seeded hashing of indices, so the same `T` always gives the same frame.

---

## 0. Conventions

- **Positions** are fractions of the 9:16 frame: `x` of width, `y` of height. Sizes marked `w` are fractions of frame width.
- **Time:** 1 beat = 0.6 s. Inside a scene, `u` is local time in seconds and `D` is the scene's length. Choreography is written as fractions of `D` plus fixed offsets, so a scene stretches cleanly between its min and max.
- **Camera** `{s, cx, cy}`: zoom `s` (≥ 1) around world point `(cx, cy)`, clamped so the plate always covers the frame (`cx ∈ [0.5/s, 1−0.5/s]`). A world point maps to the screen as `X = (x − cx)·s·W + W/2`.
- **Parallax depth** `f` (Rule 4): a foreground layer uses `s' = 1 + (s−1)·f` and `c' = 0.5 + (c−0.5)·f`. At rest (`s = 1`, centred) it lines up with the plate exactly. Cut-outs are separate PNGs with their plate rects; the plate under each prop is inpainted.

| Cut-out | Plate | Rect x, y, w, h | Depth f |
|---|---|---|---|
| sunglasses | 01 | 0.000, 0.067, 0.432, 0.257 | 1.10 |
| lemon | 01 | 0.799, 0.693, 0.201, 0.157 | 1.08 |
| iced coffee | 06 | 0.321, 0.000, 0.358, 0.195 | 1.12 |
| disposable camera | 08 | 0.138, 0.689, 0.729, 0.257 | 1.06 |
| candle glass | 11 | 0.378, 0.834, 0.244, 0.142 | 1.10 |

- **Easing:** `io` = cubic in-out, `out` = cubic out, `back` = overshoot 1.9, `bounce` = standard bounce, `sine` = sine in-out.

### The print (shared component)
- **Instant print:** the window is `0.88w` wide, and its aspect follows the photo (portrait 0.82, square 1, landscape 1.22). Borders are `0.06w` on the sides and top and `0.25w` at the bottom. The caption sits in the bottom border, Caveat 700 at `0.12w` (minimum 11 px), ink-soft `#6B4A36`, written left to right.
- **Postcard:** a thin `0.045w` cream border; aspect 0.70 portrait or 1.42 landscape. The caption is written on a small cream label at bottom-left.
- **Postage stamp:** aspect 1.2, perforated edges (punched semicircles), photo inset `0.1w`.
- **Cropping:** the photo is cover-cropped into the window, centred horizontally and biased 40 % from the top vertically. The window's aspect is clamped to the photo's orientation, so a crop never cuts more than one axis and never zooms in to a face.
- **Shadow:** `rgba(80,45,20,0.32)`, blur 14, offset (3, 7). It deepens while the print is in the air.
- **Develop** (`d` 0→1 over 2 s): milky `#D9D4CA` overlay at `0.75·(1−e)^1.4`, so the photo starts at about 25 % colour and never reads as a blank frame, plus a cool `#8FB3C4` multiply at `0.35·sin(πe)` mid-way, so the image comes through cool and then warms.
- **Breathing** (Rule 2): any print at rest has at least one of: scale 1.00→1.03, 1–4 px bob, a ±1° sway, or a light sweep across the window.

### Captions and text
All words come from trip data: place names, day numbers, quest items, the user's note, trip title and dates. The template never invents a sentence. A caption is the place (or "Day N"), never a timestamp.

---

## 1. Motion budget (Rule 1: three layers, always on)

| # | Scene | Camera | Ambient | Content |
|---|---|---|---|---|
| 1 | Opening postcard | crane 1.60→1.04 from the lemon, then a slow push | leaf shadows sway, dappled light, glint across the lenses | print drops and bounces, title written, date stamped |
| 2 | Quest list | tilts down the card (cy 0.44→0.60), push 1.10→1.16 | leaf shadow sway, dust in the sunbeam | pencil rules draw, lines write, sun ticks thump with a dust puff |
| 3 | Day page, one place | push 1.02→1.08 with a tilt up | sun moves on its arc, clouds drift | title written, prints rise and bob, balloon crosses |
| 4 | Day page, 2+ places | drift following the plane (cy 0.44→0.58) | leaf shadows, scrolling airmail border, balloon shadow | dotted route draws, plane flies, prints slide half out |
| 5 | Hero | linear push 1.02→1.22 with a small drift | gusting leaf shadows and dapple over the photo, dust | develops from 25 % colour, light sweep, caption, breeze lift |
| 6 | Pair | sideways drift (cx 0.40→0.60) at 1.16 | ice clink, condensation drop, swaying glass shadow | two develop half a beat apart, optional 3rd print slides in |
| 7 | Rack | push in on the column, then pulls back for the fan | street bokeh flicker, awning stripe shadow | carousel squash-turns, cards pulled and fanned |
| 8 | Montage | push plus a damped shake on each shot | bokeh breathes and drifts | flash, print pops in, film wheel ticks, stack breathes |
| 9 | Note page | push 1.03→1.13 with a two-axis sway | 36 bubbles, straw shadow, drips that keep forming, fog creeping back | finger-written note; photo seen through the liquid (lens bulge, slow ripple, drifting) |
| 10 | Water | tilts from the sand up to open water (cy 0.64→0.40) | two-layer caustics, surface glitter | prints land, bob, rotate and send out ripple rings |
| 11 | Summer night | tilts from the candle up to the lights, 1.30→1.06 | bulbs flicker, fireflies, candle breathes | prints rise and peg onto the string, then swing |
| 12 | Finale | push 1.02→1.08 | sun swells with bloom, heat shimmer, screen warms | rays fly in from every edge, then the ring rotates |
| 13 | Ending | push 1.04→1.12 with a drift up | haze wisps drift, stars twinkle in | balloon rises and shrinks, text writes on, warms then dims |

Film-wide layers: film grain (four seeded 192 px tiles, re-chosen 24 times a second, overlay blend), a warm vignette, and the balloon.

**Stillness check (Rule 2/5).** The meter measures the **final frame, grain included**. Each 540×960 frame is box-filtered down to 68×120, which averages the grain out, and compared with the previous 30 fps frame. A pixel counts as changed when its R+G+B difference is more than **10**. A frame is still when fewer than **1.0 %** of pixels changed, and a run of still frames longer than 1.5 s fails.

Calibration: with the scene frozen and only the grain changing, 0.00–0.09 % of pixels count as changed, so grain alone can never pass a static frame.

| Photos | Frames under threshold | Longest still run | Result |
|---|---|---|---|
| 5 | 26.4 % | 0.97 s | pass |
| 12 | 16.9 % | 1.17 s | pass |
| 18 | 18.6 % | 1.23 s | pass |
| 30 | 16.1 % | 1.17 s | pass |

These numbers are stricter than the earlier version of the meter, which measured before grain with a 135×240 frame and a delta of 6; that version gave about 7–12 % for the same films. First Snow v1 measured 76 %.

**Longest still run per scene (seconds):**

| Scene | 5 photos | 12 photos | 18 photos | 30 photos |
|---|---|---|---|---|
| Opening postcard | 0.43 | 0.33 | 0.33 | 0.33 |
| Quest list | 0.30 | 0.20 | 0.20 | 0.20 |
| Day page, one place | 0.53 | 0.30 | 0.30 | 0.37 |
| Day page, 2+ places | – | – | – | 0.63 |
| Hero | 0.70 | 0.73 | 0.73 | 0.70 |
| Pair | – | 0.20 | 0.23 | 0.20 |
| Rack | – | 0.13 | 0.07 | 0.07 |
| Montage | – | – | 1.23 | 0.53 |
| Note page | – | 0.03 | 0.20 | 0.00 |
| Water | – | 0.63 | – | 0.63 |
| Summer night | 0.00 | – | 0.00 | 0.00 |
| Finale | 0.70 | 0.47 | 0.53 | 0.53 |
| Ending | 0.97 | 1.17 | 1.03 | 1.17 |

A run that crosses a cut is counted in both scenes.

**Lesson from the audit:** an eased camera (sine or cubic in-out) stops at both ends of its move, and on a soft, pale plate that reads as a still frame. Every camera move therefore has a linear part, so it never reaches zero speed. Shadows and dappled light on pale plates (hero, note) sway with a quick gust, 1–1.5 px per frame, rather than a slow drift.

---

## 2. Scenes

Lengths are in beats: **min / typical / max**. Photo bands: solo = 1, small = 2–3, crowd = 4+.

### 1 · Opening postcard — plate 01 — 7 / 8 / 10 b — 1 photo (cover)
- **Layout:** blank postcard at x 0.26–0.74, y 0.31–0.69. The print is centred at (0.50, 0.45), w 0.30, tilted −3°. The trip title is centred at y 0.615, Caveat 700 44 px. The date stamp is centred at (0.50, 0.66), turquoise, DM Sans 15 px with a double border.
- **Camera:** from s 1.60 at (0.82, 0.79) (the lemon) pulling to s 1.04 at the centre over 0–0.5D (`io`), then a push of +0.05 to the end.
- **Print drop:** 0.24D → +0.9 s. Scale 1.35→1 (`bounce`), falls 30 px, rotation −10°→−3°, shadow blur 32→12. A light sweep runs from 0.55D to 0.85D.
- **Title:** stroke-reveal over 0.42D → +1.2 s. **Stamp:** at 0.66D. Scale 1.7→1 over 0.35 of 0.5 s, then a squash of 1.12 across and 1/1.12 down (the "thunk"). The ink is broken up with seeded speckle.
- **Glint:** a 40 px soft diagonal band crossing each lens ellipse (L (0.05, 0.25), R (0.255, 0.165), r 0.10), with x = `sin(0.8T)`.
- **Ambient:** two leaf-shadow sprites (multiply, α 0.18–0.20, ±3° sway plus 7 px drift) and six dapples.
- **Balloon:** enters from the **top edge**, s 26 px, from (0.86, −0.08) to (0.86, 0.13), and leaves by the **right edge** over 0.55–1.0D.

### 2 · Quest list — plate 02 — 6 / 7 / 10 b — 0–1 photo
- **Layout:** card at x 0.07–0.92, y 0.16–0.85. The list starts at y 0.42 with a 0.07 line pitch (up to 6 items, ending by y 0.77). Text is at x 0.22, Caveat 700 27 px. The tick is at x 0.15. The stamp box is x 0.73–0.87, y 0.19–0.28.
- **Per item i** (span = 0.78D / n, t0 = 0.08D + i·span): a pencil rule draws (t0−0.4 → t0+0.2), the line writes (t0 → t0 + 0.62·span), then the **sun tick** thumps in (scale 1.8→1, squash 1.14) and a 10-grain dust puff fans out over 0.6 s. Ticks alternate turquoise and coral.
- **With 0 photos:** the list alone. **With 1 photo:** a postage stamp drops into the box at 0.15D (scale 1.6→1), and four wavy postmark lines ink in 0.4 s later.
- **Band rule:** right after the opening (solo), the planner gives this scene 0 photos.

### 3 · Day page, one place — plate 03 — 6 / 7 / 9 b — 1–3 photos
- **Grade** from the mean photo hour: under 9 → sunrise, under 16 → noon, under 19.5 → golden, otherwise dusk. Multiply gradient (top / mid / bottom):

| Grade | top | mid | bottom | α | Sun (x, y) | Darken |
|---|---|---|---|---|---|---|
| sunrise | #C9BDE6 | #FFD0C2 | #FFE2C4 | 0.55 | 0.22, 0.74 | – |
| noon | #A7CDEA | #E8F3F9 | #FFF7E6 | 0.60 | 0.52, 0.15 | – |
| golden | #F0BD86 | #F7C27A | #F2A24C | 0.55 | 0.74, 0.55 | – |
| dusk | #4F4F86 | #D88A8C | #C55A45 | 0.72 | 0.76, 0.79 | 12 % |

- **Sun:** a disc of radius 0.055 with a screen glow of radius 0.36. It travels along an arc segment, Δx = ±0.06 across the scene, rising and falling by 0.015 and drifting by the grade's slope. The sun is clipped at the horizon (y 0.82).
- **Title:** "Day N · Place" centred at y 0.20, Caveat 54 px, written over 0.2–1.7 s.
- **Prints:** 1 → (0.50, 0.53) w 0.44. 2 → (0.34, 0.48) and (0.66, 0.62). 3 → (0.27, 0.43), (0.54, 0.55) and (0.77, 0.67); w 0.34, rotations −6°, +4°, −3°. Each rises from y 1.08 (`out`, 1.9 s, staggered 0.45 s), unrotating from ±23°, then bobs 4 px and sways ±1°. Captions write in 1.4 s after each print starts.
- **Clouds:** four wisp sprites drifting left to right at 0.012–0.024 frame widths per second.
- **Balloon:** enters by the **left edge** at y 0.48 and crosses behind the prints, then leaves by the **top edge**.

### 4 · Day page, 2+ places — plate 04 — 8 / 10 / 12 b — 2–4 photos (one per stop)
- **Safe area:** x 0.12–0.88, y 0.18–0.80. "Day N" is at (0.14, 0.23), left-aligned, 52 px.
- **Stops:** 2 → (0.30, 0.42), (0.68, 0.66). 3 → (0.28, 0.38), (0.70, 0.52), (0.34, 0.70). 4 → (0.26, 0.36), (0.72, 0.44), (0.30, 0.60), (0.72, 0.74).
- **Route:** quadratic segments between stops, control point at the midpoint ±50 px across and −30 px up. Dots are 1.8 px every 3.5 % of the segment and draw on behind the plane. Arrivals are at `0.12D + k·0.68D/(n−1)`.
- **At each stop:** a pocket slit draws (0.30 w, 2 px) and a coral dot appears. The print (w 0.25) slides **half out** from behind the slit (`back`, 0.7 s) and tilts ±4.6°. The place name writes 40 px below.
- **Plane:** a white paper dart with a shadow, facing along the route's tangent. It comes in from the left before the first stop and climbs off after the last.
- **Border:** coral and turquoise diagonal stripes, 13 px wide, scrolling at 10 px/s.
- **Balloon:** only its **shadow** (multiply α 0.13, 150 px), crossing from the top-right corner to the bottom-left corner.

### 5 · Hero — plate 05 — 7 / 8 / 10 b — 1 photo
- **Layout:** the print is the plate's own, taped at x 0.33–0.67, y 0.39–0.62. The photo fills the window x 0.351–0.653, y 0.402–0.571 (cover crop). The caption is centred at y 0.67, 34 px.
- **Develop:** 0.14D → +2.0 s, starting at about 25 % colour. **Light sweep:** 0.45–0.75D. **Caption:** 0.45D → +1.2 s.
- **Camera:** linear push 1.02→1.22 centred on the print, with a ±0.02 sideways drift.
- **Leaf shadows over the photo itself:** two sprites (multiply α 0.36 and 0.26) gusting ±18 px plus a ±7 px flutter and ±6° rotation, plus eleven dapples (screen α 0.42) inside x 0.2–0.8, y 0.25–0.70.
- **Breeze:** from 0.8D the bottom edge lifts. The photo shears 2 % and compresses 1.2 % against the top tape, a soft shadow opens below it, and there are small flutters `max(0, sin 3u)·0.15`.
- **Reveal moment** (counts toward the limit of 3).

### 6 · Pair — plate 06 — 7 / 8 / 10 b — 2–3 photos
- **Layout:** the plate prints are left x 0.089–0.471 and right x 0.528–0.912, at y 0.372–0.643. Windows: left x 0.114–0.447, right x 0.553–0.887, y 0.390–0.589. Captions sit at y 0.625, 24 px. The iced coffee is a cut-out at x 0.32–0.68, y 0–0.195.
- **Develop:** left at 0.1D, right half a beat later, each over 2 s. Light sweeps follow at 0.55D.
- **With 3 photos:** the third print (w 0.36) slides in from x 1.35 to (0.80, 0.57) at 0.42D (`out`, 0.9 s) and settles at +11°, overlapping the right print. If the third print is carried in from the previous scene, it arrives already developed in that same slot.
- **Glass:** ice glints jitter on a 1.6 s clink cycle. A condensation drop runs down x 0.636 from y 0.03 to 0.16 (accelerating, with a trail) about every 2.9 s. The coffee's shadow is a blurred ellipse swaying ±3.4°.
- **Reveal moment.**

### 7 · Rack — plate 07 — 10 / 13 / 14 b — 4–6 photos
- **Layout:** rack x 0.34–0.94, y 0.15–0.93. The clean centre column is x 0.545–0.770, with slot k at y `0.14 + 0.0955k` and height 0.088 (8 slots). Photos take rows 3, 1, 5, 2, 6, 4.
- **Spin** (0–0.46D, one turn per photo): every centre card squashes across (`|cos|` 1→0→1). At the zero crossing the next card swaps to face the camera with the next photo, and a light band sweeps across the column.
- **Pull-out** (0.46D+0.1 → 0.92D): each card moves from its slot to a fan pivoting at (0.47, 0.98) with radius 0.5 W across and 0.4 H up. The total spread is `min(0.9, 0.22·(n−1))` rad; card w 0.40 postcards. Each card arcs 40 px upwards on the way.
- **Ambient:** ten flickering bokeh in the shop window (x 0–0.35, y 0.33–0.73); diagonal awning-stripe shadow scrolling across the pavement (y > 0.72) at 6 px/s.
- **Balloon:** emerges **from behind the rack** at (0.93, 0.13) and drifts left, then **rises behind the awning** (fades out).

### 8 · Montage — plate 08 — 9 / 12 / 14 b — 5–8 photos (energy peak)
- **Shots:** `gap = min(1.4 beats, 0.82D/n)`, first shot at 0.06D. The length is `4 + 1.25n` beats, clamped to 9–14.
- **Each shot:** a white bloom from the flash window (0.375, 0.845) with radius 1.1 W, adding light and decaying as `exp(−11t)`, plus a full-frame +35 % white. A print pops down from above the frame (y −0.25) into the stack (`back`, 0.32 s), scale 1.15→1. Stack positions are seeded: x 0.50±0.11, y 0.33±0.06, rotation ±14°, w 0.50. The film wheel (0.393, 0.903) steps 40°. The camera shakes `sin(50t)·exp(−9t)` × 5 px across and 3 px down.
- **Between shots:** bokeh breathe (±25 %) and drift; each settled print breathes (1.00→1.03), drifts 3–4 px and catches a repeating light sweep.
- Always entered with the **camera-flash cut**. **Reveal moment.**

### 9 · Note page — plate 09 — 6 / 7 / 12 b — 0–1 photo
- **Layout:** glass at x 0.12–0.90, y 0.03–1.0. Text is centred in x 0.20–0.80 (wrap width 0.58 W), starts at y 0.24, Caveat 700 50 px, line height 56 px.
- **Fog:** the plate blurred 5 px (brightness 1.06, saturation 0.95) under a **42 % cream wash**, masked to the glass, drawn at α 0.94. The lemonade's orange, the straw and the ice stay readable through it.
- **Cleared strokes:** under the fog the drink is deepened with a `#EA8C58` multiply (α 0.5) and a saturation boost (α 0.35), so every finger stroke shows rich, saturated drink.
- **Writing:** the note is erased from the fog line by line (`destination-out`, stroke 4 px plus fill) over 0.06D–0.78D, each line taking time in proportion to its characters.
- **Drips:** every line spawns drips that keep forming for as long as the page is on screen: three at a time, a new wave every 2.3 s. Each runs 0.07–0.16 H over 3.2 s with a slight wobble and a 6 px bead. A white highlight is drawn on top of each bead and trail so drips read over the fog.
- **Long notes:** once the written lines pass y 0.74 the whole block scrolls up as each new line starts (`sine` over 1.2 s). A finished note is never held still.
- **Fog re-forms:** each finished line refogs up to 30 % over 2D. An edge haze creeps inwards from the start, at strength 0.15→0.55 with its inner radius shrinking 0.42→0.32 W and breathing ±6 px.
- **Bubbles:** 36 rising bubbles, radius 2–6.5 px, white rings with a specular dot, drawn over the fog and fading near the surface.
- **Ambient:** straw/palm shadow sway (multiply α 0.16, ±3.4°); the camera pushes 1.03→1.13 and sways on both axes.
- **Optional photo (seen through liquid):** centred at (0.50, 0.64), w 0.50, and drifting ±10 px / ±12 px on slow sines. It is drawn as a 12×14 mesh with a **lens bulge** (`m = 1 + k(1 − r²)`, k = 0.22 ± 0.06 breathing) and a slow ripple (±6 px at 0.9 rad/s, ±5 px at 0.7 rad/s). It is tinted with the drink (`rgba(236,134,78,0.5)` over it), feathered with a radial mask, blurred 1.2 px and composited at α 0.55.

### 10 · Water — plate 10 — 8 / 9 / 11 b — 2–4 photos — only with ≥ 2 sea/beach/pool/lake photos
- **Layout:** water y 0–0.45, sand 0.45–1. Prints at (0.30, 0.38), (0.68, 0.54), (0.38, 0.72), (0.72, 0.83); w 0.33; rotations +7°, −9°, +5°, −6°.
- **Caustics:** a cellular (F2−F1) light tile drawn in two layers moving in opposite directions (180 px at (+11, −7) px/s; 230 px at (−14, +9) px/s), screen-blended over the sand (α 0.42 high, 0.28 low tier). A second pass at α 0.14 plays over the prints too.
- **Prints:** each lands (scale 1.2→1, 0.8 s, staggered 0.6 s), then bobs ±4–6 px, rotates slowly (±1.7°/s) and keeps sending three expanding ellipse ripple rings.
- **Surface glitter:** 30 (high) or 12 (low) twinkling sparks in the water.
- **Entered with the splash ripple.** **Balloon:** in by the **right edge**, out by the **left edge**, high over the sea.

### 11 · Summer night — plate 11 — 8 / 9 / 11 b — 2–3 photos (evening)
- **Layout:** string lights at y 0–0.37, open dusk sky at 0.37–0.80, candle glass at x 0.38–0.58, y 0.84–0.96. The peg line follows the lower strand: (0, 0.15), (0.10, 0.20), (0.33, 0.30), (0.47, 0.345), (0.58, 0.36), (0.78, 0.31), (1, 0.22). Pegs are at x 0.30 and 0.70 (2 photos) or 0.20, 0.50 and 0.78 (3 photos). Prints are w 0.26 and hang below their pegs.
- **Prints:** each rises from below and clips on (`back`, 1 s, staggered 0.7 s), then swings as a pendulum: `0.08·sin(1.6u + 1.9k) + 0.04·noise`.
- **Bulbs:** 31 measured bulb centres, each with its own flicker from value noise plus rare dips; additive glow α ≤ 0.28.
- **Fireflies:** 16 (high) or 7 (low), on two-frequency Lissajous paths in y 0.42–0.78, blinking.
- **Candle:** the flame glow breathes `1 + 0.12·sin 5T + noise`, with a flattened light pool on the table at (0.50, 0.968).
- **Balloon:** dusk-tinted; rises from the **bottom-left corner** and **fades into the lights**.

### 12 · Finale — plate 12 — 11 / 12 / 14 b — 6–12 photos (chosen from earlier scenes)
- **Layout:** sun at (0.50, 0.64), radius 0.13 W; horizon at y 0.79. Ring radius 0.33 W; ray prints are w 0.17. Ray k sits at angle `−90° + k·360°/n`, rotated so its top points outward.
- **Fly-in:** print k starts at 0.08D + 0.32k s from one of eight edge or corner points (top, right, bottom-right, bottom, bottom-left, left, top-right, top-left, in turn), travelling 1 s (`out`) and unspinning from +86°.
- **Ring:** once complete it rotates at 0.09 rad/s (about 5°/s).
- **Sun:** from 0.4D it swells to 1.35× with a screen bloom (3.2 × radius); the prints pick up light (α up to 0.33). The screen warms with a soft-light `#FF9A4A` at up to 50 %.
- **Heat shimmer:** 3 px slices within ±28 px of the horizon, shifted by `2.2·sin(0.35y + 6T)` px, fading with distance.
- **Balloon:** **rises from the horizon** at x 0.64 past the sun, then is **carried across the cut** into the ending.

### 13 · Ending — plate 13 — 6 / 7 / 8 b — 0 photos
- **Text:** the trip title centred at y 0.45 (Caveat 70 px), the dates at 0.51 (30 px), and "made with Storyni" at 0.86 (26 px). They write on at 0.12D, 0.30D and 0.50D. Cream text with a plum shadow.
- **Light:** a soft-light warm wash peaks mid-scene (`sin`). A plum dim deepens from 0.1D, with a second dim from 0.55D to the end card.
- **Stars:** 40 stars at y < 0.32 appear between 0.25D and 0.8D and twinkle. Five haze wisps drift across.
- **Balloon:** carried in, then drifts up while shrinking from 38 px to **a speck**.

---

## 3. Transitions (1.0 s, centred on the cut)

Both scenes render during the window (A at its local time, B from −0.5 s), and `p` runs 0→1 across it.

1. **Light-leak burn:** B fades in over p 0.3–0.7 (`sine`). Three screen-blended radial burns (orange `255,120,40`, amber `255,190,80`, red `255,90,60`, radius 0.7–1.1 W) sweep across, two left to right and one right to left, with intensity `sin(πp)`.
2. **Sun-flare wipe:** a diagonal wipe from the top-left reveals B along `x/(2d·W) + y/(1.5d·H) < 1`, where d = −0.25→1.25 (`io`). A 120 px bright streak runs along the wipe edge, with a hot core and three coloured ghost discs mirrored through the centre, at intensity `sin(πp)`.
3. **Camera-flash cut:** A whitens (`in`, p 0.1–0.5), full white at p = 0.5, then B emerges as the white decays `(1−p')²` to p 0.95. **The montage always enters this way.**
4. **Splash ripple:** 6 px horizontal slices displaced by `16·sin(πp)·sin(0.045y − 18p)`, cross-mixed around p 0.3–0.7, with four expanding white ellipse rings from (0.50, 0.55). **The water scene enters this way.** It may also leave this way, but not if it entered this way, since the same transition never runs twice in a row.

**Picking:** montage gets the flash and water gets the splash. Otherwise the planner alternates leak and flare, and never uses the same transition twice in a row.

### Carry-over
When scene B's photo `c` was also in scene A, it flies across the cut instead of cutting. A stops drawing it at the start of the window and B starts drawing it at the end. In between, the overlay draws it from A's exit pose (A's slot at `D_A − 0.5 s`) to B's entry pose (B's slot at 0.5 s). The path is `io`-eased with a 60 px arc up, ×1.18 scale at mid-flight, +14° spin and a deeper shadow. The print changes kind (print, postcard or stamp) at the midpoint. In B the carried photo is already settled: it does not develop, pop or rise again.

Slots each scene exposes for a carried photo:

| Scene | Entry/exit slot |
|---|---|
| Opening | the dropped print |
| Day page, one place | print k in the diagonal |
| Day page, 2+ places | stop k's half-out print |
| Hero | the taped print |
| Pair | left or right print, or the 3rd jaunty print |
| Rack | the facing card in the column before it is pulled, the fan position after |
| Montage | stack position k (a carried print is the first card in the stack) |
| Note | the refracted photo |
| Water | float position k |
| Night | peg k |
| Finale | ray k (a carried print is the first ray) |

The balloon carries over at finale → ending.

**Rule: a photo is carried across at most ONE cut.** No chain such as montage → note → pair → rack with the same photo. The finale may still reuse earlier photos. Where the next scene has no fresh photo to carry, the cut is left uncarried, or the balloon carries instead. At least 50 % of cuts stay carried.

**Carry pairs in the reference plans** (photo numbers start at 1)

| Photos | Carries (A → B: photo) | Cuts carried |
|---|---|---|
| 5 | hero → night: photo 4, onto peg 1 · night → finale: photo 5 becomes ray 1 · finale → ending: balloon | 3 of 6 |
| 12 | hero → water: 4 · water → rack: 6 · rack → pair (3rd print): 10 · pair → note (through the liquid): 12 · finale → ending: balloon | 5 of 9 |
| 18 | day page → montage (first in stack): 3 · montage → note: 9 · pair → rack: 11 · hero → night: 16 · night → finale (first ray): 18 · finale → ending: balloon | 6 of 10 |
| 30 | hero → day page 2+ (first stop): 5 · day page → rack: 7 · rack → pair: 12 · pair → note: 14 · night → montage: 16 · montage → water: 23 · water → finale: 25 · finale → ending: balloon | 8 of 12 |

Every carried photo number appears once per row. **The 18-photo film shows all 18 photos**:

| Photos | Scene |
|---|---|
| 1 | opening |
| 2–3 | day page |
| 3–9 | montage, where photo 3 is carried in |
| 9 | note, carried in |
| 10–11 | pair |
| 11–15 | rack, where photo 11 is carried in |
| 16 | hero |
| 16–18 | night, where photo 16 is carried in |
| a selection | finale |

---

## 4. Global layers
- **Grain:** always on, four tiles at α ≈ 0.10, overlay blend, re-picked 24 times a second.
- **Vignette:** warm radial `rgba(90,40,10,0.32)` at the edges.
- **Balloon:** an envelope of cream and coral gores with a light gradient, ropes and a basket with a turquoise rim. It sways ±3° (`sin 1.3T`) and is always moving. It appears in at least 5 scenes, and every entry and exit is unique across the film:

| Scene | Enters | Leaves |
|---|---|---|
| Opening | top edge | right edge |
| Day page, one place | left edge | top edge |
| Day page, 2+ places | shadow from the top-right corner | shadow to the bottom-left corner |
| Rack | from behind the rack | rises behind the awning |
| Water | right edge | left edge |
| Night | bottom-left corner | fades into the lights |
| Finale | rises from the horizon | carried across the cut |
| Ending | carried across the cut | shrinks to a speck |

- **Dust in sunbeams:** an optional particle layer (quest list, hero, note).
- **Performance tiers:** caustic strength, glitter count and firefly count drop on the low tier. Everything else is shared, so the low tier keeps every motion layer.

---

## 5. Planner rules (enforced by the engineer's planner)
- Total length ≤ 75 s (125 beats). For small trips, scenes stretch toward their max (the 5-photo film runs 42 s).
- Order: the opening first, then the quest list if there is one. The finale and the ending are always last.
- Never the same scene type twice in a row. At most 3 reveal moments (hero develop, pair develop, montage flash), never back to back.
- **Bands alternate:** never two scenes in a row with the same band (solo / small / crowd). A 0-photo scene (quest, note, ending) has no band. The reference plans never rely on one to separate two same-band scenes.
- Every photo is shown in films under 30 photos; ≥ 70 % in larger films. Carried photos count in both scenes. The finale reuses earlier photos.
- At least half of the cuts carry a photo or the balloon. A photo is carried across at most one cut.
- A scene's text belongs to that scene's photos (day titles use the day and place of the scene's first new photo).

### Reference plans (beats)

| Photos | Sequence (photos per scene) | Length |
|---|---|---|
| 5 | opening 1 · quest 0 · day 2 · hero 1 · night 2 · finale 6 · ending | 42.0 s |
| 12 | opening 1 · quest 0 · day 2 · hero 1 · water 3 · rack 5 · pair 3 · note 1 · finale 7 · ending | 51.6 s |
| 18 | opening 1 · quest 0 · day 2 · montage 7 · note 1 · pair 2 · rack 5 · hero 1 · night 3 · finale 9 · ending | 59.3 s |
| 30 | opening 1 · quest 0 · day 3 · hero 1 · day 2+ 3 · rack 6 · pair 3 · note 1 · night 2 · montage 8 · water 3 · finale 12 · ending | 71.4 s (25 of 30 photos shown) |

### Each scene at both ends of its range
The prototype's **Photos per scene → Range min / Range max** switch replays the current plan with every scene at its minimum or maximum count, so you can check both ends.

| Scene | Min | Max |
|---|---|---|
| Quest | list only | + postage stamp in the box |
| Day page, one place | one large print (w 0.44), centred | three prints on a diagonal |
| Day page, 2+ places | 2 stops, one zig-zag | 4 stops, a Z route |
| Pair | two develops | + jaunty third print |
| Rack | 4 turns, 4-card fan (0.66 rad) | 6 turns, 6-card fan (0.9 rad) |
| Montage | 5 flashes, 9 b | 8 flashes, 14 b |
| Note | note only | + refracted photo |
| Water | 2 floats | 4 floats |
| Night | 2 pegs (x 0.30 / 0.70) | 3 pegs (x 0.20 / 0.50 / 0.78) |
| Finale | 6 rays at 60° | 12 rays at 30° |
