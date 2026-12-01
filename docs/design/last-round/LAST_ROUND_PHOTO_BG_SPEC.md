# Last Round — photo background update (change spec)

> **For the implementing agent (Claude Code).** Delta on top of `LAST_ROUND_SPEC.md`. Repo `LeoSoftwareGuy/traviato`. Reference: `Last Round Film.dc.html` + `last-round.jsx` (`Table()` component, ~line 193). When this file and the prototype disagree, the prototype wins.
>
> **Scope:** background look only. Do not change timing, cues, beats, animations, transitions, photo placements, titles, receipts, timestamps, captions, chapter sequence, finale or ending.
>
> Acceptance: every scene that drew the procedural table/wall now shows the bar photo with the grade below; no bottle caps or napkins anywhere in the film; frame-match the prototype at the §5 cue times.

---

## 1. What changes

| | Before (LAST_ROUND_SPEC §3.5, §4.2) | After |
|---|---|---|
| Base background | Procedural wood planks (`TABLE_BG`), warm light pool | **Bundled photo** `assets/film/last_round/pub_bg.jpg` (portrait bar interior, warm amber, dark wood) |
| Bottle caps (`Cap`) | In TableDeco + Ignition, Ch3Card, Burst, Peak, Note, Finale, Ending | **Removed everywhere** |
| Napkins (`Napkin`) | In TableDeco | **Removed** |
| Ring stains, wet spots, lying bottle | TableDeco | Unchanged (kept) |
| Chalkboard, counter, corkboard, mirror, round table, coasters, pints, receipt, check, props drawn inside scenes | Procedural | Unchanged |
| Smoke, warm grade, grain, vignette, flashes, hand-held drift | §4 | Unchanged |

Source image: `assets/pub-bg-2.jpg` in the design project (736 × 1308, portrait). Ship it in the app bundle (no network fetch); export at ≥ 1080 × 1920 if a higher-res original is available, else upscale once at build time.

---

## 2. Background layer (replaces the Table texture)

Applies wherever the prototype calls `Table({top})` / `Wall()` — i.e. every scene's base layer. The photo is **anchored to the full frame**, not to the table rect, so it stays in the same place across scenes and when `top > 0`.

Draw order inside the background rect (clipped to `0, top, 1080, 1920 − top`):

1. Fill `#140805`.
2. **Photo**, full frame `(0, 0, 1080, 1920)` offset by `−top`:
   - Fit: `BoxFit.cover`, alignment centre `(50%, 50%)`.
   - Scale 1.04 about the frame centre (hides edges under the hand-held drift).
   - Colour grade (apply as one `ColorFilter.matrix`, or chained):
     `saturate 1.05 · contrast 1.05 · brightness 0.85`.
3. **Readability overlay**, full frame offset by `−top`, three layers bottom → top:
   - Vertical gradient: `rgba(14,6,4,.35)` at 0% → `.15` at 35% → `.45` at 75% → `.75` at 100%.
   - Warm lamp: radial ellipse 70% × 40% at (30%, 18%), `rgba(255,160,70,.22)` → transparent.
   - Vignette: radial ellipse 90% × 70% at centre, clear to 55%, `rgba(0,0,0,.6)` at 100%.
4. TableDeco (ring stains, wet spots, bottle) — same positions as before, minus caps and napkins.
5. Scene children.

The photo is static: no Ken Burns, no per-scene motion. Movement comes only from the existing hand-held drift on the scene layer.

Cache the graded photo + overlay as one `ui.Image` / `Picture` per `top` value at load (only a few distinct `top` values are used).

---

## 3. Removals (exact)

- Delete the `Cap` component and every instance (12 in the prototype):
  - TableDeco: 4
  - Ignition (Opening): 2 at (150,1790) and (330,1850)
  - Ch1 Burst: 1 at (480,1540)
  - Ch3 Peak: 4 at (1000,830) (1030,900) (120,1600) (60,1720)
  - Note: 1 at (900,1290)
  - Ending set: 2 at (200,1800) (340,1860)
  - Finale table props: 2 at (960,1260) (120,360)
- Delete the 3 `Napkin` instances in TableDeco.
- Update `LAST_ROUND_SPEC.md`: §0 background row, §4.2 (drop "Bottle cap" and "Napkin" rows), §5.1 props, §5.4b, §5.7, §5.8 table props, §5.9 ending set, §1 safe-zone note ("bottle caps" → remove).
- Remove the procedural `TABLE_BG` texture from the table base. `WALL_BG` stays only where a scene draws its own wall band on top (e.g. Burst wall band 0–640) — keep as in the prototype.

---

## 4. Data / settings

No new data fields. The background is fixed per template (not user-selectable). Reduced-flashing and grain settings are unaffected.

---

## 5. Checks

- Prints, chalk text, receipt and captions keep ≥ 4.5:1 contrast against the graded photo (the overlay is tuned for this; don't lighten it).
- The safe zone `x ≥ 760, y ≥ 1640` contains only photo, overlay, smoke, grain (and the Finale pint).
- No legible third-party signage/branding in the photo; if a replacement photo is used, it must be portrait, warm-lit, without readable logos.
- Determinism unchanged: background is a pure function of `top`.
