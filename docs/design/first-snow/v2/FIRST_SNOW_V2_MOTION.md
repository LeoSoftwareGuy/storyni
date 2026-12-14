# First Snow v2 — motion

This pass is **motion only**. Every plate, the scene list, the scene-choice rules, line and caption rules, the 75 s limit, variety first, the 3-reveal cap and reduce motion all stay as in `FIRST_SNOW_SPEC.md`. The developer adds layers, camera, travel, the balloon flights and transitions. No scene is added. The snow globe stays removed.

The source of truth is `engine.js` (section `V2 MOTION`). Every number below comes from it, and `renderFrame(ctx, T, film)` is still a pure function of film time `T`. `motion_timeline.json` lists, for all three example films, every transition, gust and balloon flight with times in seconds and beats.

## 0. Result (measured the way you measured: 10 fps, frame difference)

Method: frames downscaled to 270×480 in grayscale. A pixel counts as moving when it changes by more than 16/255 between frames 0.1 s apart. A frame counts as "almost nothing moves" when less than 0.5 % of pixels move. On my v1 render this gives numbers close to your phone measurements, so the two scales match.

| | Neon Night (yours) | Sky Story (yours) | First Snow v1 (yours) | First Snow v1 (my render) | **First Snow v2 (my render)** |
|---|---|---|---|---|---|
| Share of time where almost nothing moves | 22 % | 56 % | 76 % | 59 % | **0 %** |
| Typical share of the screen moving | 5.2 % | 0.6 % | 0.2 % | 0.18 % | **6.3 %** |
| Longest stretch with nothing moving | 1.9 s | 4.1 s | 8.1 s | 7.5 s | **0.2 s** |

Most of the moving pixels are calm ones: snowflakes, drift and camera. Fast motion happens only on beats: landings, cracks, wipes and transitions. That keeps the film quiet while it is never still.

## 1. Layers and z-order (every frame)

| # | Layer | Camera factor `f` | Notes |
|---|---|---|---|
| 1 | Background plate | 1.0 (the icicle line uses 0.35 of its pan) | `withCam(ctx, cam, 1, …)` |
| 2 | Photos inside plate holes (hero, strip, window) | 1.0 | must move with their holes |
| 3 | Free photos and prints (pair, frozen, scattered, icicle, warm, finale) | 1.12–1.3 | parallax against the plate |
| 4 | Scene FX: ice, powder, puffs, shards, drips, steam | same as what they belong to | |
| 5 | **Ambient**: snow far / mid / near, gust streaks, light sweep, beat glints, breath blooms | snow uses 0.35 / 0.7 / 1.45 × camera offset | always on, see §3 |
| 6 | Text | 0 (screen space), or with its plate for pressed-in text | |
| 7 | Transition compositing | – | §6 |
| 8 | **Balloon flights** | 0 (screen space) | §5 |
| 9 | Grain (overlay 7 %) | – | |

Camera: `cam = {s, x, y, r}` per scene (§4). `withCam(f)` translates by `(x·f, y·f)` about the centre, rotates by `r·f` and scales by `1 + (s − 1)·f`. Every pan stays inside `(s − 1)·W/2` so a plate never shows its edge.

## 2. Clock and beat accents

- `beat = 60 / bpm`. All three examples sit at 84 / 92 / 100 bpm.
- `pulse(T) = exp(−5 · fraction of the beat)` gives a decaying accent after **every beat**. `barPulse` is the same on beat 1 of every bar.
- **Something lands on every beat**: 3 beat glints (four-point stars, 0.45 b) at seeded positions, and the candle and lamp glow pulse. **Every bar** adds a camera bump (+0.8 % scale, decaying). Scene events (§7) fall on whole or half beats.
- **Light sweep:** every 8 beats, starting on beat 1 of a bar, a soft diagonal band (screen blend, 16–20 %) crosses the frame in 2.5 b.
- **Gusts:** on about 30 % of bars, seeded (`rnd('gust', bar) < 0.3`), plus one on every gust transition. Each gust starts on the downbeat and lasts 2 b, with velocity `A · sin²(π u)` (A = 520 px/s, or 900 px/s in a transition). The wind offset is its closed-form integral (`windX`), so the result is identical frame by frame and in export. During a gust, 16 streak sprites fly across at 2200–3400 px/s, and the hanging prints lean with it.

## 3. Always-on ambient layer (`ambient()`)

- **Snowfall that shows on bright plates.** There are 3 depth layers, all with parallax against the camera:
  - far: 90 flakes of 2.5–4.5 px at 50–75 px/s, factor 0.35
  - mid: 46 flakes of 6–10 px at 95–140 px/s, factor 0.7
  - near: 9 flakes of 26–44 px at 190–260 px/s, blurred, factor 1.45

  Each flake drifts at 14 px/s plus the gust wind plus a sine sway. The tone follows the plate:
  - **light plates** (03, 05, 01, 08, 09, finale, scattered snow): each flake is a **slate-blue shadow** `rgba(58,82,122)` offset down and right with a white core. Far flakes are the shadow only. Sprites: `flake_shade.png` and `flake_dot.png`.
  - **dark plates** (04 opening, 10 warm, 02 hero): white flakes.
- **Sparkle glints:** the plate sparkle (twinkling crystals, continuous) plus the beat glints from §2. On light plates every glint gets a blue halo so it reads on white.
- **Breath / steam:**
  - glass scenes (window, list, note): a breath bloom every 8 beats, starting on beat 3 of a bar. `breath_fog.png` grows from 150 to 350 px over 3 b and fades.
  - warm evening: steam rises over the mug.
  - ending and finale: snow density follows the scene.
- **Light sweep across frost and snow:** see §2. Sprite `light_sweep.png`.

## 4. Camera per scene (start → end over the scene, sine-eased; ±0.8 % bump on every bar)

| Scene | scale | x (px) | y (px) | roll (rad) | Free-photo factor |
|---|---|---|---|---|---|
| Opening | 1.04 → 1.12 | 0 | 10 → −40 | 0 | balloon in screen space |
| Day (one place and footprints) | 1.10 → 1.16 | −25 → 25 | 50 → −60 (tilts up along the trail) | −0.01 → 0.01 | – |
| List | 1.06 → 1.11 | 25 → −25 | 0 → −20 | 0 | – |
| Hero | 1.16 → 1.06 (pull back to reveal) | 0 | 30 → 0 | 0.015 → 0 | – |
| Frozen | 1.07 → 1.14 | −40 → 40 | 20 → −20 | 0 | 1.12 |
| Pair | 1.07 → 1.13 | 40 → −40 | −10 → 10 | 0 | 1.12 |
| Scattered | 1.12 → 1.04 | 0 | −30 → 20 | 0.015 → −0.01 | 1.3 |
| Icicle line | 1.12 | prints pan ±190 / ±110 / ±40 (5 / 4 / 3 prints); plate pans 0.35 of that | 0 | 0 | prints 1.0 of the pan |
| Film strip | 1.08 → 1.14 | 30 → −30 | −50 → 50 | 0 | photos run inside the holes |
| Frosted window | 1.06 → 1.12 | 0 | 25 → −25 | 0 | – |
| Note page | 1.04 → 1.16 | 0 | 0 → −30 | 0 | photo zoom 1.04 → 1.12 |
| Warm evening | 1.08 → 1.12 | 30 → −30 | 0 | 0 | 1.3 |
| Finale | 1.18 → 1.04 (pull back) | 0 | 0 | 0 | flake 1.15, strays 1.5 |
| Ending | 1.06 → 1.14 | −20 → 20 | 40 → −20 | 0 | – |

## 5. Recurring character: the frost-glass balloon

- **One flight at every scene change** (not into the ending). It runs from `cut − 1.25 b` to `cut + 1.75 b`, so the balloon **carries the viewer across the cut**.
- **Path:** a cubic Bézier from off-screen on one side to off-screen on the other, alternating direction at each cut. It starts at a seeded height (y 380–1080), arcs up by about 220 px, and exits 150–400 px higher.
- **Movement along the path:**
  - position eased in-out;
  - envelope radius 82 px × 0.85 → 1.05, with a +12 % swell mid-flight;
  - sway of ±0.06 rad;
  - a 6-dot amber ember trail;
  - a soft navy shadow below it, plus a thin navy outline on light plates so it reads on white.
- **Handoff from the opening:** the opening draws the balloon itself (radius 210, rising in and bobbing). At `opening end − 1.25 b` the first flight takes over from exactly that position, (540, 690), and climbs out at the top right while shrinking to 0.45.
- **Last flight:** in the ending, b2.5–6.5, it rises along the footprint trail from (230, 1560) to the pressed balloon at (790, 420), shrinking to 0.25 and fading into it.
- Files:
  - `balloon_glass.png`: the sprite
  - `balloon_flight_paths_ski.svg`: all ski flights drawn on the frame
  - `motion_timeline.json` → `flights`: every flight of the three films, times and control points

## 6. Themed transitions (they replace the crossfades; the cut is always on the new scene's first beat)

| Type | Before the cut | After the cut | How it works |
|---|---|---|---|
| **Snow gust wipe** | 0.75 b | 0.75 b | The new scene is revealed behind a moving edge, eased in-out from −420 to W + 420, alternating direction. The edge has a 260 px feather, is led by a band of `breath_fog` puffs, and carries 26 gust streaks. The global gust (A 900) blows every flake sideways at the same time. |
| **Frost creep** | 1 b | 1 b | Before: fern frost (`frost_creep_layer.png`) grows over the old scene from the edges inward (radial threshold, `frost_creep_mask.png`) and covers it fully on the cut. After: the new scene is under the frost, which **melts from the centre outward** with 14 drip lines running down. |
| **Breath fog** | 0.75 b | 1 b | A breath cloud blooms from the bottom centre and fogs the glass completely by the cut. The new scene appears behind it, and the fog lifts and fades upward. |
| **Ice shatter** | 0.25 b | 1.1 b | Before: cracks race across the old scene from a seeded impact point. On the cut there is a white flash (40 %, 0.25 b) and the old frame **breaks into 33 shards** that fly out and fall with gravity, revealing the new scene. The pattern is in `motion_timeline.json` → `shatter` (vector polygons). |

**Choice, in this order:**
1. into a day transition → gust;
2. out of a reveal scene (hero, frozen, pair) → shatter;
3. into window, note, list or ending → breath;
4. into a reveal or the finale → frost;
5. never the same type twice in a row (fall back to the next in the cycle gust → breath → frost → shatter).

The film fades up from navy over 0.6 b and down over the last 0.8 b.

## 7. Per scene: what moves, when (in beats from scene start) and on which layer

Layers: **P** plate, **Ph** photos, **FX** scene effects, **A** ambient, **T** text, **Bal** balloon. Ambient (§3) and camera (§4) run in every scene and aren't repeated below.

### Opening (frame 04, plate `p04_clean`) · 8 b
| Beat | Layer | Motion |
|---|---|---|
| 0–2 | Bal | The balloon (radius 210) rises in from 160 px below, fading in, then bobs ±14 px. Its candle glow pulses on every beat. |
| 1 → 1 + ≤1.4 s | T | The memory name is finger-written (0.07 s per character, at most 1.4 s). |
| 2.5–3.3 | T | The dates fade in and slide up 30 px. |
| end − 1.25 | Bal | Flight 1 takes the balloon from (540, 690) out at the top right. |
| always | P, A | Push 1.04 → 1.12 with tilt; white snow; light sweep. |

### Day transition, one place or footprints (frame 05, plates `p05_clean` + `p05_trail`) · 3–5 b
| Beat | Layer | Motion |
|---|---|---|
| from 0.5, every ½ b | P, FX | **A footstep pair stamps in** (the trail mask grows along `slots.trail` with a 0.35-step ease), with a small powder puff at the trail head. |
| 0.5 | T, FX | `Day N` / `Days a–b` is pressed in with a pop (scale 1.18 → 1) and a powder puff. |
| 1.3 | T, FX | The chapter title pops in (pressed for one place, serif for footprints). |
| as the trail reaches them | T | Places in the middle pop beside the trail. The last place pops at 85 % of the trail, next to the pressed balloon. |
| always | P | Tilt up along the trail (y 50 → −60), slight roll. |

### The list (plate `p09_frost`) · 3 + 1.5 b per quest
| Beat | Layer | Motion |
|---|---|---|
| 1 + 1.5 i (0.7 b) | T | Quest i is finger-written. |
| 2 + 1.5 i (0.4 b) | FX | When done: a wipe streak, and the amber tick pops (scale 1.4 → 1, glow). |
| always | A | Breath blooms on the glass; the frost-mark balloon bobs. |

### Hero (frame 02, plate `p02` with hole) · 7 b
| Beat | Layer | Motion |
|---|---|---|
| 0–1 | Ph | The photo is under the ice; the camera pulls back from 1.16. |
| 1–1.5 | FX | Cracks spread. |
| **1.5–2.1** | FX | **Shatter** (shards out and down) and a **powder burst** of 300 flakes from the frame edge, lasting 1.6 b. |
| 1.5–3.5 | Ph | The photo settles from zoom 1.12 → 1.04, then a slow push. |
| 2.2–3 | T | The small-caps title fades in while its tracking tightens from 0.45 em to 0.12 em. |
| 3–3.6 | T | The counter appears. |

### Pair (frame 03, plate `p03_single`; prints and strips are now drawn) · 7 b
| Beat | Layer | Motion |
|---|---|---|
| 0.05–0.75 | Ph | Print 1 **slides in across the snow** from the left (−420 px, rotation −0.5 → −0.012). A soft groove shadow is left behind (fades over 3 b). |
| 0.75 | FX, T | Powder puff on landing; its label strip drops in by 30 px. |
| 0.8–1.5 | Ph | Print 2 slides in from the right. |
| 1.5 | FX, T | Puff and strip. |
| 2.5–2.9 | FX | Cracks spread on the frozen print. |
| **2.9–3.5** | FX | **Shatter.** Shards land below the print and sparkle; its strip appears. |

### Frozen photo (plate `p03_single`) · 6 b
| Beat | Layer | Motion |
|---|---|---|
| 0–1 | Ph | The print slides in from the bottom right (from W + 520, tilt 0.55) and **lands on b1** with a powder puff. |
| 1–1.8 | FX | Frost creeps over the photo. |
| 1.8–2.2 | FX | Cracks spread. |
| **2.2–2.8** | FX | **Shatter**; shards on the snow. |
| 2.4–2.9 | T | The label strip slides up 40 px with its text: `caption ?? time`, never empty. |

### Scattered on snow (plate: procedural snow) · 3 + n b
| Beat | Layer | Motion |
|---|---|---|
| i + 0.2 → i + 1 | Ph | Print i **flies in from outside** (left, right or bottom in turn, 900 px out, spinning 0.7 rad) and **slides across the snow**, easing out. |
| i + 1 | FX | It lands with a puff on its trailing side and a groove shadow. Flakes settle on the print and melt into droplets over ~1.2 s. |
| always | P | The camera pulls back 1.12 → 1.04 with a slight roll. |

### Icicle line (plate `p08_bare` + mist band) · 2.5 + 1.25 n b
| Beat | Layer | Motion |
|---|---|---|
| 0.5 + 0.75 i (0.45 b) | Ph | Print i **drops onto its peg** from 520 px above (ease-in). |
| after landing | Ph | It **swings like a pendulum**: θ = ±0.30·e^(−0.9 t)·cos(2π t / 1.15 s), plus a constant sway of 0.035·sin(1.3 T), plus a **lean of 0.14 rad into each gust**. The peg is the pivot. |
| always | P, Ph | The line pans ±190 px (5 prints) / ±110 (4) / ±40 (3); the plate pans 0.35 of that (parallax). Drops fall from the 11 icicle tips on their own periods (1.8–4.4 s), and the icicles sparkle. |

### Film strip and montage (frame 01, plate `p01` with holes) · 2 + (n + 5)·step b
| Beat | Layer | Motion |
|---|---|---|
| from 1, every step (0.75 b, or 0.5 b for 9+ photos) | Ph | **The film advances one frame** (ease-out over 40 % of the step). Photos enter at the bottom window, run up through the strip and leave at the top. Empty frames are frosted. |
| every beat | FX | The light leak pulses. |
| per step | T | The caption of the photo in the middle window cross-fades. |

### Frosted window (frame 09, plates `p09_frost` + `p09`) · 2.5 + 1.25 n b
| Beat | Layer | Motion |
|---|---|---|
| 0.5 + 1.25 i (0.8 b) | P, Ph, FX | **A finger wipes patch i in three zig-zag strokes** (brush 0.95·ry, fingertip glow at the head). Behind the glass the photo **slides in 90 px → 0** and zooms 1.04 → 1.12. The patch rim and its drips appear with the wipe. |
| after the wipe | FX | 3 drips per patch run down on a 2.4–4.4 s loop. |
| 1.3 + 1.25 i (0.6 b) | T | The caption is finger-written under the patch. |
| always | A | Snow density 0.55, breath blooms. |

### Note page (plate `p09_frost`) · 7 b, or longer if the line needs it
| Beat | Layer | Motion |
|---|---|---|
| 0.5–1.3 | Ph, FX | Finger wipe of the large patch; the photo slides in. |
| **1.4 → +2.0 s** | T | **The line is written in 2 s.** |
| then until the end | Ph, A, FX | The photo keeps zooming (1.04 → 1.12 over 6 s) and the camera pushes in (1.04 → 1.16). Snow at density 0.9 falls over the photo, drips run, breath blooms rise, and glints land on every beat. |

### Warm evening (frame 10, plate `p10`) · 3 + 1.4 n b
| Beat | Layer | Motion |
|---|---|---|
| 1.1 i (1.3 b) | Ph | Print i **falls in from 900 px above like a snowflake**, then keeps sinking at 26 px/s. It sways ±38 px and rolls ±0.14 rad like a falling leaf; both halve as it settles. |
| every beat | P | The lamp glow pulses. |
| always | FX | Steam rises over the mug; the camera pans 30 → −30. |

### Finale (frame 06, plate `p06`) · 9 b
| Beat | Layer | Motion |
|---|---|---|
| 0–3.6 | Ph | **The flake spins in** from +1.6 rad to its rest angle, then keeps turning at 0.07 rad/s. |
| 0.5 / 1.5 / 2.5 | Ph | **Two arms land per beat**: arms 0–1, then 2–3, then 4–5, inner prints first. Each print spirals in from a radius of 1500 px with +2.4 rad of extra angle over 1.1 b. |
| 3–3.8 | Ph, Bal | The centre hexagon and glass balloon appear; their glow pulses on every beat. |
| 0–1.6 + 0.3 j | Ph | The stray prints drift in from the sides (parallax 1.5). |
| 5–8 | A | Snow density rises from 0.6 to 1.4; the camera pulls back 1.18 → 1.04. |

### Ending (frame 05, plate `p05_trail`) · 7 b
| Beat | Layer | Motion |
|---|---|---|
| 0.5 + i | T, FX | Line i of the name is **pressed in on the beat**, with a pop and a powder puff. |
| next beat | T | The dates pop in. |
| +1 b | T | The counts fade in. |
| 2.5–6.5 | Bal | **Last flight**: up the footprint trail into the pressed balloon, shrinking to 0.25 and fading. |
| 4–5 | T | The signature band appears. Snow thins out and the film fades to navy. |


## 8. Rhythm rules: how they're met
- **Nothing is static for more than ~1.5 s:** the ambient layer and camera always move. Measured longest still: 0.2 s.
- **Something lands every 1–2 beats:** beat glints on every beat, a camera bump every bar, and the scene events above fall on whole or half beats (landings, swings, wipes, footstep pairs, strip advances, ticks, word stamps).
- **Ice reveals are shorter:**
  - hero: crack b1, clear by b2.1 (≈ 0.7 s after the crack starts at 92 bpm);
  - pair: crack b2.5, clear by b3.5;
  - frozen: crack b1.8, clear by b2.8.

  The photo is always visible again within about 1 s of the crack.
- **Note page:** the line is written in **2.0 s** whatever its length (from b1.4). Then the photo keeps zooming (1.04 → 1.12) under snow at density 0.9, with drips running, breath blooms and beat glints. The scene length rule for reading time is unchanged.
- **Durations:** unchanged except the film strip, which is now `2 + (n + 5) · step` beats with step = 0.75 b (up to 8 photos) or 0.5 b (9–15). The planner re-fits every film, and all three examples pass every rule check (birthday 55.0 s, 5/5 pass; ski 74.7 s, 5/5 pass; norway 74.1 s, 5/5 pass).

## 9. Music
Design to a calm but clearly pulsed track at 80–100 bpm: piano or bells with a **soft low pulse on every beat** (stronger on 1 and 3), off-beat ticks, and a bell on each downbeat. The reference MP4 uses a placeholder track built this way on the film's own beat grid, so the visual accents you see land on audible beats. Phase: beat 0 = film time 0, and every scene starts on a whole or half beat.

## 10. Reduce motion
Every scene falls back to its v1 version: no camera, no travel, no swing, no gusts, no flights, no light sweep or beat glints, and ice reveals become fades. Snowfall drops to v1 density at half speed. **Every transition becomes a ½-beat crossfade.** Scene order and timings stay the same.

## 11. Bugs seen on the phone: cause and fix
1. **Blank prints on the icicle line.**
   - Cause: v1 drew every slot from the start and filled photos in one by one ("developing"), so slots waiting their turn showed a grey blank. Also, with fewer photos than the 5-slot plate, an unfilled hole could show through.
   - Fix: the icicle line now uses the print-free plate **`p08_bare`** and draws **only the n prints it has**, each with its own peg and twine. A print appears only when it drops in, and always with its photo. There is no grey placeholder state. Never pick a plate variant with more slots than photos.
2. **Empty label strip under the frozen print.**
   - Fix: the strip text is `caption ?? time`, and time is always set by the planner. It's drawn on the text layer **after** the strip rectangle, in `#2B2F3A` PT Mono 30 → 20 px (shrinks, then wraps to 2 lines), and it fades in with the strip at the reveal. Two things to check in the Flutter build:
     - the text isn't drawn under the strip's paint;
     - PT Mono is bundled for both Latin and Cyrillic, or the fallback is used.
3. **Snow invisible on the bright plates.** Fix: tone-aware flakes (§3): slate-blue shadow plus white core on light plates.

## 12. New files
| File | Use |
|---|---|
| `plates/p04_clean.webp` | frame 04 without the baked balloon (the balloon is now the flying character) |
| `plates/p08_bare.webp` | frame 08 with prints, pegs and twine removed (prints now swing on drawn pegs) |
| `sprites/gust_streak.png`, `gust_streak_shade.png` | gust streaks (white; slate for light plates), 512×32 |
| `sprites/breath_fog.png` | breath cloud for blooms, the breath transition and the gust edge, 512×512 |
| `sprites/frost_creep_layer.png` | full-screen fern frost on haze for the frost transition, 1080×1920 |
| `sprites/frost_creep_mask.png` | radial threshold mask (value = reveal order, centre first), 540×960 |
| `sprites/light_sweep.png` | diagonal light band (rotate 0.35 rad) |
| `sprites/flake_shade.png`, `flake_dot.png` | snow sprites for light and dark plates |
| `sprites/balloon_glass.png` | the balloon character |
| `sprites/balloon_flight_paths_ski.svg` | ski film flight paths drawn on the frame |
| `sprites/motion_timeline.json` | per film: scenes, transitions, gusts, flights in seconds and beats, plus the shatter pattern |
