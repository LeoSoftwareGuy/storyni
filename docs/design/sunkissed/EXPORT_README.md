# Sunkissed: film template project

This is everything needed to rebuild the Sunkissed film in Flutter. The **prototype is the source of truth**. Where `SUNKISSED.md` and `src/engine.js` disagree, the code wins: it is the exact choreography that the audit and the exported video were made from.

## Run it

```bash
cd sunkissed
python3 -m http.server 8000
# open http://localhost:8000  (redirects to prototype/standalone.html)
```

Serve it over http rather than opening the file directly. With `file://` the browser blocks the stillness meter, which has to read pixels back from the canvas.

`prototype/standalone.html` is the full prototype with the same controls as the Design canvas version, and it runs offline: play/pause, scrubber, photo count (5 / 12 / 18 / 30), day-page grade, photos-per-scene min/max, particle tier, live stillness meter, full-film stillness audit (with per-scene longest still runs), planner rule checks and a scene jump list.

## What's in the box

| Path | What it is |
|---|---|
| `SUNKISSED.md` | Written spec: every scene, element, position, timing, motion budget, transitions, carry pairs, planner rules, stillness results |
| `prototype/standalone.html` | Offline prototype player (plain HTML + `src/engine.js` + `src/standalone_ui.js`) |
| `prototype/Main.dc.html` | The same prototype as it lives in the Design canvas: one file, engine inlined. It loads assets from the canvas's uploads (`/_blob/<id>`, see the table below), so it only runs inside the canvas. |
| `prototype/render.html` | Headless page used by `tools/render_video.py` |
| `src/engine.js` | **The film engine.** Plans, scenes, transitions, carry-over, balloon, grain, stillness meter. Plain JS, Canvas 2D, about 1,100 lines. |
| `src/component.js`, `src/markup.html` | The Design canvas UI wrapper (how `Main.dc.html` is assembled) |
| `src/standalone_ui.js` | The plain-DOM UI for `standalone.html` |
| `assets/plates/p01–p13.jpg` | The 13 plates at 720×1290 (source 1536×2752). **p01, p06, p08 and p11 have their props removed and the gap inpainted**, because the props are drawn separately as cut-outs. |
| `assets/cutouts/*.png` | Rule 4 parallax props with alpha: `glasses`, `lemon` (plate 01), `coffee` (06), `camera` (08), `candle` (11) |
| `assets/sprites/*.png` | The procedural textures the engine builds at start-up, exported 1:1 (see below) |
| `assets/fonts/caveat-500/700.woff2` | Hand-lettering font (Caveat, Latin subset; OFL licence included) |
| `tools/prep_plates.py` | Rebuilds `assets/plates` and `assets/cutouts` from the original 1536×2752 plates (mask recipes, inpainting) |
| `tools/render_video.py` | Renders any photo count to MP4 from `renderFrame(T)` (needs Playwright Chromium and ffmpeg) |

### Cut-out placement (fractions of the frame) and parallax depth

| Cut-out | Plate | x | y | w | h | depth f |
|---|---|---|---|---|---|---|
| glasses | 01 | 0.0000 | 0.0667 | 0.4319 | 0.2566 | 1.10 |
| lemon | 01 | 0.7986 | 0.6930 | 0.2014 | 0.1574 | 1.08 |
| coffee | 06 | 0.3208 | 0.0000 | 0.3583 | 0.1946 | 1.12 |
| camera | 08 | 0.1375 | 0.6891 | 0.7292 | 0.2574 | 1.06 |
| candle | 11 | 0.3778 | 0.8341 | 0.2444 | 0.1419 | 1.10 |

Draw the plate with camera `{s, cx, cy}`, then each cut-out with `s' = 1 + (s−1)·f`, `c' = 0.5 + (c−0.5)·f` (`cam()` in the engine). At rest they line up exactly.

### Sprites

All of these are generated in `buildTextures()` from seeded random numbers, so a port can either load the PNGs or regenerate them; both give the same pixels.

| File | Size | Use | How it's made |
|---|---|---|---|
| `leaf.png` | 600×600 | Swaying leaf-shadow layer, multiply, α 0.12–0.36 | five branches of ellipse leaves, blur 7 px, `rgb(70,45,25)` |
| `glow.png` | 128×128 | Bulbs, fireflies, candle, dapples, bokeh, flash | radial gradient, warm white → amber → 0 |
| `cloud.png` | 300×120 | Day-page clouds, ending haze | nine blurred cream ellipses |
| `caustic.png` | 160×160, tiles | Water caustics, two layers, screen | cellular noise F2−F1 ridge, 26 seeded points, wraps |
| `grain_0–3.png` | 192×192, tiles | Film grain, overlay, α ≈ 0.10, re-picked 24 times a second | seeded grey noise |
| `fog.png` | 540×960 | Note-page condensation | plate 09 blurred 5 px, brightness 1.06, saturation 0.95, 42 % cream wash, masked to the glass |

## How the engine is organised (`src/engine.js`)

- **`renderFrame(canvas, plan, T, env, sampler)`** is the whole film, as a pure function of `T`. It finds the scene. Inside a 1.0 s transition window it renders both scenes into buffers, composites them with the transition, draws any carried photo or balloon in flight, then adds the vignette and grain. The optional `sampler` runs on the final frame and feeds the stillness meter.
- **`buildPlan(N, rangeMode)`** returns the scene list with start, length, photos, carried photo, transition and balloon carry; `checkPlan` runs the planner rules. Plans for 5, 12, 18 and 30 photos are hand-solved instances (`PLANS`). The rules are written out in SUNKISSED.md §5 for the real planner.
- **`SC.<scene>`**, one object per scene type: `cam(sc, u)` is the camera at local time u, `draw(...)` draws the scene, and `slot(sc, u, k)` gives the screen pose of photo k (used for carry-over flights). The scene names are `open`, `quest`, `day1`, `env`, `hero`, `pair`, `rack`, `montage`, `note`, `water`, `night`, `finale` and `ending`.
- **`composite(...)`** holds the four transitions: `leak`, `flare`, `flash`, `splash`.
- **`balloonPath(type, u, D)`** gives the balloon's position, size and alpha per scene; `drawBalloon` draws it.
- **`drawPrint`** is the shared instant print / postcard / stamp component, with develop, sweep, caption, lift and peg.
- **`makeMeter()`** is the stillness meter: final frame, box-filtered to 68×120, a pixel counts as changed at R+G+B Δ > 10, a frame is still under 1.0 % changed, and a run over 1.5 s fails.
- **`TRIP`** holds the mock trip data. Every word on screen comes from here. **`photoCanvas`** draws the placeholder photos.

Determinism: there is no `Math.random`, no timers and no wall clock. All variation is `hash(index, seed)`, and every animation is a function of `T` (film time) or `u = T − scene.start`.

## Upload ids used by `prototype/Main.dc.html`

| Asset | Upload id |
|---|---|
| p01 | c0ee6baf726d3007ad0eb964455ad674 |
| p02 | 8845985ea1d0b016575d5f94d2417ef7 |
| p03 | 95df6f9ed10f4750cec518dedaa4ee50 |
| p04 | e1562fbdbf1d1ef488f607ad7fcd5571 |
| p05 | 0b07cc26abd47580f2e9bff3b4c0eac1 |
| p06 | f82905228f1119a05462edbe49956709 |
| p07 | 24a40874cddbe18a10ddc400d3211a11 |
| p08 | 3cb7f20a16d9273fa20a167e8fbe2e4e |
| p09 | e1ded80fab36d755af4337796bfcc242 |
| p10 | fcc9ce792ccd71798eff00f4892231cb |
| p11 | 2c668f963c6913cdb3d47d28182382dc |
| p12 | 66bd75ba106b7c190e637da738875f88 |
| p13 | b82332cfc879db6b7b8d4e18aa2f149a |
| glasses | f2f6dafcd839af9d6267d76900ac3f25 |
| lemon | 9956a441512f7330ffe8d792ad6461fc |
| coffee | 92c07d3141784779fcf822de2cb4628a |
| camera | d8ef05e69d1d678a7bd8267abf9a473f |
| candle | fd336dfd727c000217bacc6f13d4d4c6 |
| caveat-500 | 23c1728fd5dc494bece0994450d5a6e7 |
| caveat-700 | c6a681c026de36fb237144d048a59349 |

`src/engine.js` is identical to the engine inside `Main.dc.html` except for the asset table, which points at `assets/` instead of these ids.

## Notes for the Flutter port

- Canvas 2D maps closely onto `CustomPainter`. `globalCompositeOperation` modes are `BlendMode`s (`multiply`, `screen`, `overlay`, `softLight`, `lighten`→`plus` for `lighter`, `dstOut` for `destination-out`, `srcATop`, `dstIn`). `ctx.filter = 'blur()'` is an `ImageFilter.blur`. Text is a `TextPainter` clipped by a growing rect.
- Offscreen buffers (two scene buffers, the fog layer and a temp layer) become `PictureRecorder` → `Image`, or `saveLayer`.
- The note page's mesh distortion (12×14 cells) and the slice displacement (splash transition, heat shimmer) are `drawImageRect` loops. A `FragmentShader` is the faster option.
- The placeholder photos and `TRIP` stand in for real data. Real photos go through `photoInto` (cover crop, 40 % top bias, window aspect clamped to the photo's orientation).
