# Last Round — design reference (#476)

The fourth film template: a bar / pub night. This folder holds what the
player was built from:

- `Last Round Film 1.mp4` — the reference render (720 × 1280, 30 fps,
  68 s, no audio).
- `LAST_ROUND_PHOTO_BG_SPEC.md` — the change spec: the procedural table
  became a bundled bar photo under a grade and overlay.
- `stills/ref_SS_S.jpg` — frames of the video at the instants the
  player's goldens are taken
  (`test/features/wrap_up/presentation/film/last_round/goldens/reference_SS_S.png`),
  so the two can be compared side by side.

## How it was built

The main spec and the HTML/JSX prototype the issue mentions were not in
the repo. The player is therefore **rebuilt from the video**:
cuts measured with ffmpeg scene detection, layouts read off frames
(360-wide frames × 3 → the 1080 × 1920 canvas), colours sampled. Expect a
close match in layout and timing, not a pixel match with the prototype.

## Clock and cues

A 120 bpm reference beat (`LrBeat`), so 2 beats a second. Measured cuts
of the reference night and the beats the player gives each scene:

| at (s) | scene | beats |
|---|---|---|
| 0 | Ignition — neon balloon, script title, date coaster | 8 |
| 4 | Tonight's specials — chalkboard, ticks on done quests | 12 |
| 10 | Ch 1 chalkboard card — numeral, "Round one", contact sheet, 3 zooms | 16 |
| 18 | Ch 1 · taped prints (2, tags, arrow, star) | 8 |
| 22 | Ch 1 · pile (2–4 prints tossed on a coaster) | 8 |
| 26 | Ch 2 wall of shame — corkboard, string lights, 2 zooms | 8 |
| 30 | Ch 2 · strip (chalk title, prints scroll, times circled) | 12 |
| 36 | Ch 3 chalkboard card | 16 |
| 44 | Ch 3 · last orders (6 prints, doodles, flash) | 8 |
| 48 | Note on a receipt — typed, a phrase circled, signed | 13* |
| 54.5 | Finale — prints form the balloon, pints clink, headline | 16 |
| 62.5 | Ending receipt — totals, quote, stamp, Storyni, signature, fade | 12 |

\* The video gives the Note 12 beats; the player gives it its reading
time (0.8 s + 1 s per 12 characters from when the receipt shows), 13
beats for the reference note, so the film runs 68.5 s.

## Mapping to the issue's scene list

- **Chapter card** = the chalkboard card: numeral, receipt tab
  "CH 01/03 · place · from–to", contact sheet, caption band, progress.
  The contact sheet ("Round three") is part of it.
- **Wall of shame** is a middle chapter's card (the video's Ch 2 has no
  chalkboard): `LastRoundStory.cardKindOf` — first and last chapters a
  chalkboard, odd middle ones with ≥ 4 card photos the wall.
- **Moments**: taped prints, pile, strip (the "timeline strip"), last
  orders (the peak).

## Not supplied yet

- `assets/film/last_round/pub_bg.jpg` — a **placeholder** (a generated,
  logo-free blurred back bar) until the real photo arrives; replace the
  file at the same path, nothing else changes.
- **Music** — `LastRoundTrack.asset` is null: the film plays silent on
  the 120 bpm clock. A track only needs its bpm and first downbeat.
