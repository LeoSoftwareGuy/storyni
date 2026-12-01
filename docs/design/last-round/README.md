# Last Round — design reference (#476)

The fourth film template: a bar / pub night. This folder holds what the
player was built from:

- `Last Round Film.dc.html`, `last-round.jsx`, `support.js` — the
  prototype. **It wins over the specs** wherever they differ.
- `LAST_ROUND_SPEC.md` — the main spec (scenes, cues, motion, type).
- `LAST_ROUND_PHOTO_BG_SPEC.md` — the change spec: the procedural table
  became the bar photo (`assets/film/last_round/pub_bg.jpg`, the
  prototype's `pub-bg-2.jpg`) under a grade and overlay; no bottle caps
  or napkins.
- `Last Round Film 1.mp4` — a render of the prototype (720 × 1280,
  30 fps, 68 s, no audio).
- `stills/ref_SS_S.jpg` — frames of the render at the instants the
  player's goldens are taken
  (`test/features/wrap_up/presentation/film/last_round/goldens/reference_SS_S.png`),
  so the two can be compared side by side.

## How it was built

Each scene is ported from its prototype component, with the prototype's
values: colours (`LrColors`), type (`LrType`: Neonderthaw, Permanent
Marker, IBM Plex Mono), cue times in beats, motion (`LrMotion`: `enter`,
`pop`, `slam`, `inQ`, `scroll`, `P`, `flare`), the photo grade and
overlay, drift, smoke, grain and vignette (`LrAmbient`). Every frame is a
pure function of T; every random value is mulberry32 (`LrRandom`) with
the prototype's seeds.

| prototype | player |
|---|---|
| `Opening`, `Plan` | `LrOpeningPainter.ignition`, `.specials` |
| `ChapterCard`, `WallOfShame` | `LrCardPainter` (chalkboard, wall) |
| `Split`, `Burst`, `Timeline`, `Peak` | `LrMomentPainter`: taped, pile, strip, last orders |
| `NoteMoment` | `LrClosePainter.note` |
| `Collage`, `Cheers`, `Splash`, `FinaleText` | `LrClosePainter.finale` |
| `Ending` | `LrClosePainter.ending` |
| `Balloon`, `balloonPose`, `tubeOn` | `LrBalloon` |
| `TableDeco` | `LrTableDeco` (baked into the background) |
| `Piece` (drift, smoke, flash, grade, grain, vignette, outro) | `LrFrame`, `LrAmbient` |

## Clock and cues

A 120 bpm beat (`LrBeat`), 2 beats a second. The reference night:

| at (s) | scene | beats |
|---|---|---|
| 0 | Ignition — tubes buzz on, the title in neon, the date on a beer mat | 8 |
| 4 | Tonight's specials — chalkboard, ticks on done quests | 12 |
| 10 | Ch 1 card — numeral, "Round one", contact sheet, highlights, zooms at lb 6 / 9 / 12 | 16 |
| 18 | Ch 1 · split (torn paper, two prints, time tags) | 8 |
| 22 | Ch 1 · burst (prints slapped down a beat apart) | 8 |
| 26 | Ch 2 wall of shame — corkboard, bulbs, zooms at lb 2 / 4 / 6 | 8 |
| 30 | Ch 2 · strip (prints along the counter, times circled) | 12 |
| 36 | Ch 3 card | 16 |
| 44 | Ch 3 · peak (6 prints, doodles) | 8 |
| 48 | Note on a check — a line every 2 beats, a phrase circled, signed | 13* |
| 54.5 | Finale — prints fill the balloon, pints clink at lb 8 and 12, headline | 16 |
| 62.5 | Ending receipt — a line every half beat, sticker, Storyni, signature, fade | 12 |

\* The prototype gives the Note 12 beats; its last line, "OF THE YEAR.",
prints at lb 9 and needs 1.8 s to read (0.8 s + 1 s per 12 characters,
#399), so the player holds one beat longer and the film runs 68.5 s.

## Where the player differs from the prototype, on purpose

- **The user's words are never cut with "…"** (the issue): a long line
  gets smaller type (or a second line), a long note keeps its first whole
  sentences that fit, else there's no Note scene.
- **Captions over times** (the issue): a zoom, a burst print, a time tag
  and the strip show the photo's caption when it has one, else its time;
  a captioned zoom or strip photo holds until it can be read.
- **Cyrillic**: Neonderthaw falls back to Marck Script, Permanent Marker
  to Caveat; IBM Plex Mono has Cyrillic.
- **Data, not the prototype's sample**: chapter counts 1–5, the wall of
  shame for odd middle chapters, the moments a chapter's photos allow,
  receipt rows without zero counts.
- **Music**: `LastRoundTrack.asset` is null — the film plays silent on
  the 120 bpm clock. A track only needs its bpm and first downbeat.
