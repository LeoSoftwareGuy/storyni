# Sunkissed — design export (#551)

The warm-weather film. **`SUNKISSED.md` is the written spec; `src/engine.js`
(and `prototype/Main.dc.html`, the same engine) is the source of truth where
they disagree.** `EXPORT_README.md` is the export's own README (how to run the
prototype, how the engine is organised, the Flutter-port notes).

## What is here, and what is not

- `SUNKISSED.md`, `EXPORT_README.md`, `src/`, `prototype/`, `tools/`,
  `OFL-Caveat.txt` — as exported.
- **Not here: the 1536 × 2752 PNG originals of the plates.** They live in the
  Claude Design export; they are 79 MB and would stay in git history for good.
  `tools/prep_plates.py` rebuilds the 720 × 1290 plates and cut-outs from them.
- **Not here: the MP4** (`Sunkissed 18 photos v2.mp4`, 38 MB).
- The assets the app uses are in `assets/film/sunkissed/`: the 13 plates
  (1440 � 2580 WebP, q82), the 5 cut-outs (WebP with alpha, 2� the export's)
  and the sprites (leaf, glow, cloud, caustic, fog, 4 grain tiles), about
  2.9 MB in all. They are built by `tools/rebuild_plates_hires.py` from the
  originals and the export's cut-out alphas: each prop's footprint is
  re-inpainted at full size, with matching grain. (`tools/prep_plates.py`
  makes the export's 720 px plates, which the app does not use.)
  `prototype/standalone.html` expects the export's own `assets/` next to `src/`.
- `verify/`: the plates at the camera's worst parallax poses (opening start,
  pair, montage, night start) composited with their cut-outs: no smear, no seam.
- Fonts: the app reuses Field Notes' bundled Caveat (`FNHand`, `FNHandBold`),
  which carry Cyrillic; the export's Latin-only `woff2` subset is not bundled.

## Where the port lives

`lib/features/wrap_up/presentation/film/sunkissed/` — one `sk_*.dart` file per
part of the engine (`sk_math`, `sk_camera`, `sk_print`, `sk_draw`,
`sk_balloon`, `sk_layers`, `sk_images`, `sk_tokens`, `sk_text`).

## Deviations from the engine (each noted where it happens)

- A postage stamp's perforation is cut out of the stamp's own layer. The
  engine's `destination-out` also punched through the scene behind it.
