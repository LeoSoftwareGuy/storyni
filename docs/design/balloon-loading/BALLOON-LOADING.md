# Balloon loading: implementation spec

Prototype: `balloon-loading.html`, one self-contained file with no network needed. It has a state switcher, EN/RU, a reduced-motion toggle, a saving-speed slider, and a 390 × 844 frame next to a 375 × 667 one. (The same prototype lives in the design project as `Balloon Loading.dc.html`.) Every frame in it is drawn by pure functions of time (`renderBuilding`, `renderPath`, `renderMini`, in the RENDER block of the script). The numbers below are copied from that code. Where they disagree, **the prototype is correct**.

The prototype also takes URL options, so any frame can be reproduced exactly:
- `?state=` one of `b_loop`, `b_long`, `b_ready`, `b_fail`, `s_run`, `s_done`, `s_paused`, `s_fail`, `s_space`, `s_perm`, `mini`
- `&lang=en|ru`, `&reduced=1`
- `&t=3.2` to freeze the clock, `&progress=0.42` to freeze saving
- `&frame=big|small|both`
- `&capture=1` for one bare phone

## Files

| File | What it is |
|---|---|
| `balloon-loading.html` | The interactive prototype and the source of every timing |
| `BALLOON-LOADING.md` | This spec |
| `strings.md` | Every string, EN and RU, by state |
| `svg/balloon.svg` | The whole balloon at rest, with named groups |
| `svg/balloon-envelope.svg`, `balloon-band.svg`, `balloon-basket.svg`, `burner-glow.svg`, `burner-flame.svg` | The same balloon as separate layers on one shared 60 × 84 artboard, so they stack without offsets |
| `svg/balloon-inline.svg` | Simplified balloon for 24–32 pt |
| `svg/polaroid-card.svg` | The blank card collected in `collect` |
| `svg/cloud-1.svg` | The puff used by all three cloud layers |
| `svg/cloud-2.svg` | The low cloud bank in the failure state |
| `svg/checkmark.svg`, `checkmark-landed.svg` | The landing mark, before and after |
| `svg/flight-path.svg` | Reference only, at 42 %: draw the path in code so it stretches (§3.2) |
| `png/state-*.png` | Every state at 390 × 844 (@2x), plus Russian and iPhone SE checks, rendered from the prototype |

**How the layers move.** In the prototype the balloon moves as **one rigid body**: bob, sway, lean, squash and dip all apply to every layer together, around the pivots in §1. Only `burner-glow` (opacity) and `burner-flame` (opacity and height) change on their own. The layers are split so the burner can animate independently, and so the band and basket can be re-coloured or given their own secondary motion later if you want.

One balloon, used in three places:

| # | Where | Progress | Feel |
|---|---|---|---|
| 1 | Full screen while the film is being built | Unknown (indeterminate) | Something is being made for you |
| 2 | Bottom sheet while the film is saved as a video | Exact (frames done / total) | Almost there, x % |
| 3 | 24–32 pt inline: Film button, film options row | Either | It's still working |

Notation: `W`, `H` are the screen (or canvas) width and height in points. `t` is seconds since the state started. `sin` takes radians. `smooth(a,b,x)` is smoothstep. All motion is a pure function of `t` (and `progress` for saving): no implicit timers, no CSS-style animations.

---

## 0. Palette

| Token | Hex | Use |
|---|---|---|
| skyTop | `#14123A` | Sky gradient, top |
| skyBottom | `#1C1850` | Sky gradient, bottom; sheet top |
| horizon | `#F29520` at 10 % | Radial glow centred (0.5W, 1.05H), radius 0.55H |
| star | `#FBFAF6` | Stars, alpha ≤ 0.8 |
| cloud | `rgb(196,190,232)` | Clouds, alpha 0.07–0.16 |
| envelope | `#F29520` | Balloon envelope |
| envelopeShade | `#D9821A` | Left shaded gore |
| envelopeLight | `#F2A65A` | Centre light gore |
| band | `#E8692E` | Thin warm-orange band, stroke 2.6 units |
| highlight | `#FFF3DC` at 32 % | Cream highlight ellipse |
| ropes | `#FBFAF6` at 75 % | 1.3 units |
| basket | `#8A5A2B` + band `#5E3B19` | Basket |
| flame | `#FFC15A` | Burner flame |
| burnerGlow | `rgb(255,196,110)` | Light on the envelope's underside |
| polaroid | `#F4EBDD`, window `#D9CCB8` | Collected cards (blank) |
| amber | `#F29520` | Filled path, check, primary button |
| muted | `rgb(174,172,183)` | Unfilled dots, secondary text `#AEACB7` |
| cream text | `#FBFAF6` | Headlines |
| navy | `#0C0F27` | Check mark on amber, button text |

**Band colour.** The app's existing balloon (`create-memory-art/balloon.svg`) has a coral band, `#FF6D79`. The brief asks for warm orange and no other bright colours, so the loading balloon uses `#E8692E`. Everything else matches the existing balloon shape-for-shape. If you'd rather keep coral, it's a one-token change.

**Type.** Fraunces has no Cyrillic glyphs, so Russian headlines fall back to another serif. The prototype's stack is Fraunces → Noto Serif → PT Serif → Georgia. Choose the app's Cyrillic serif explicitly.

**Sizes.**
- Headline: Fraunces 400, 28/1.15 full screen or 24/1.2 in the sheet, cream.
- Small line: Roboto 400, 14/1.45 full screen or 13/1.45 in the sheet, `#AEACB7`.
- Buttons: Roboto 600, 15.5.

---

## 1. The balloon (shared)

Use the geometry of `balloon.svg`: a viewBox of 60 × 84 units. Layers, back to front:
1. envelope
2. shade gore
3. light gore
4. band
5. highlight ellipse (centre (20,16), radii 4.2 × 7, rotated 24°)
6. burner glow, clipped to the envelope
7. ropes
8. flame
9. basket (23.6, 68.2, 12.8 × 10.6, r 2) and basket band at y 71.6

**Anchor.** Position by the balloon's box centre (30, 42). The basket bottom is at +0.5h.

**Sway pivot.** Sway rotates around the envelope centre (30, 27), which is 15/84 of h above the box centre. The basket swings; the envelope barely moves.

**Burner flicker** gives `f` in 0..1:
```
flicker(t, period, offset, base):
  u = (t − offset) mod period
  if u > 0.6: return base
  jitter = 0.8 + 0.2 · sin(2π·11u) · sin(2π·7u + 1)
  return base + (1 − base) · sin(π · u/0.6) · jitter
```
- Defaults: period 5.4 s, base 0.12 (pilot light). The burner is off (`f = 0`) when paused or failed.
- `f` drives the glow: a radial gradient centred (30, 60), radius 36 units, alpha 0.6·f → 0, clipped to the envelope.
- `f` also drives the flame: a teardrop between the ropes. Its base is at y 67.5 and its tip at y 66.5 − (3 + 6f); the side control points stay at (33, 64) and (27, 64). Alpha min(1, 1.4f). Draw the flame only when f > 0.05. `burner-flame.svg` is drawn at f = 1; scaling Y by (4 + 6f) / 10 about the base matches it closely.

**Readability.** The balloon reads at 64 pt and at 160 pt as drawn. At 24–32 pt the highlight and basket band are below a pixel; it's fine to drop them.

---

## 2. Building the film (full screen, indeterminate)

Replaces the film player until the film is ready.

### 2.1 Layout

| Element | Position / size |
|---|---|
| Sky | Full screen, vertical gradient skyTop → skyBottom, plus the horizon glow |
| Balloon | Centre (0.5W, 0.40H), height min(0.19H, 0.45W). That's 160 pt on 390 × 844 and 127 pt on 375 × 667. |
| Close × | 44 × 44, top 56 (below the status bar), right 16. Fill navy at 45 %, 1 pt border muted at 22 %. |
| Headline | Top edge at 0.66H, side margins 28, centred, balanced wrap, up to 2 lines |
| Small line | 10 pt below the headline, 1 line, min-height 21 |
| Try again (failure only) | Left/right 24, bottom 34 + safe area, height 54, radius 17, amber |

There are never more than two lines of text on screen: the headline and the small line.

### 2.2 Motion: `climb` loop

**Seam.** Every periodic term divides the master loop **L = 10.8 s** (the lowest common multiple of 3.6 and 5.4), so `climb(t)` and `climb(t + 10.8)` are identical. Clouds wrap off-screen, so there is never a visible jump.

| Part | Formula |
|---|---|
| Bob | y += 0.008H · sin(2π t / 3.6) |
| Sway | rotation = 0.038 rad (2.2°) · sin(2π t / 5.4 + 0.6) |
| Burner | f = flicker(t, 5.4, 0, 0.12) |
| Clouds | 3 parallax layers (below); each puff y = (y0·1.4H + speed·H·t) mod 1.4H − 0.2H |
| Stars | 46 fixed stars in the top 72 % (below) |

**Cloud layers**

| Layer | Clouds | Speed (H/s) | Alpha | Puff radius |
|---|---|---|---|---|
| far | 4 | 0.025 | 0.07 | 0.054W |
| mid | 4 | 0.05 | 0.11 | 0.072W |
| near | 3 | 0.09 | 0.15 | 0.096W |

- Each cloud is 5 overlapping circles. Offsets × radius: (0,0,1), (−0.9,0.25,0.7), (0.9,0.2,0.75), (0.35,−0.35,0.65), (−0.4,−0.25,0.55).
- Clouds move down, so the balloon reads as climbing.
- Use a fixed seed for x positions and y0. The prototype uses a Park–Miller generator with seeds 11, 23 and 41.

**Stars**
- Star i appears at a time in [0, 32 s], fading in over 2 s. Twinkle multiplier: 0.55 + 0.45·(0.5 + 0.5·sin(2π t/period + phase)), period 3–7 s. Final alpha × 0.8. Radius 0.5–1.4 pt.
- Stars fill in once, over the first ~34 s, and then stay. That part is monotonic, not looped, and it's the only part that doesn't loop: the sky gets richer the longer you wait.

### 2.3 `collect`: a blank polaroid every 5.4 s

The cycle has period 5.4 s and starts at offset 2.7 s, halfway between burner flares. With `u = (t − 2.7) mod 5.4`:

| u (s) | What happens |
|---|---|
| 0 → 2.6 | The polaroid flies from (0.5W ± 0.2W, 1.08H) to the basket (0.5W, balloonY + bob + 0.43h), with p = easeInOutSine(u/2.6). The x path bulges by ±0.06W·sin(πp). Rotation goes from ±12° to 0. Width goes from 0.15W to 0.057W (scale 1 − 0.62p). Height = 1.18 × width. |
| 2.35 → 2.6 | The polaroid fades out as it reaches the basket |
| 2.5 → 2.95 | Sparkle: 4 amber dots (r 1.6) at 45°, 135°, 225° and 315°, moving out to 0.05W (easeOutCubic) and fading 1 → 0 |
| 2.55 → 3.15 | Basket dip: y += 0.005H · sin(π (u − 2.55) / 0.6) |

- Sides alternate left and right on each cycle.
- The polaroid is drawn **behind** the balloon, so it disappears into the basket.
- It has a soft shadow: blur 0.12w, y +0.04w, black at 25 %. No content, no names.

### 2.4 Copy rotation

| t | Small line |
|---|---|
| 0–45 s | Rotates through 5 lines, 4 s each. Fade in 0–0.3 s and fade out 3.7–4.0 s, both smoothstep. |
| ≥ 45 s | "Taking a little longer than usual" / «Чуть дольше обычного», fixed, no fade |
| Phone has started rendering | "Almost ready" / «Почти готово» |

"Almost ready" is honest only when the AI step is done and the phone is composing the film. Show it **only** on that signal, never on a timer.

### 2.5 `lift_off`: handoff to the player (0.8 s)

- **When to start.** Start when the film's first frame is decoded and ready. If a polaroid is mid-flight (u in 0.8–2.6), wait until it's absorbed, at most 1.2 s. If the film is ready in under 1.2 s from tapping Film, still show the building screen for at least 1.2 s, so it doesn't flash.

| Time in lift_off | What happens |
|---|---|
| 0 → 0.25 s | Headline and small line fade 1 → 0 |
| 0 → 0.8 s | Balloon y −= 0.75H · easeInCubic(v); scale 1 → 0.85 |
| 0 → 0.8 s | Film first frame alpha easeOutCubic(v); sky and clouds alpha 1 → 0.1 |
| 0.8 s | The player takes over on the first frame and starts playing |

### 2.6 `descend`: failure / offline

| t (s) | What happens |
|---|---|
| 0 → 1.2 | Burner fades out: f × (1 − smooth(0, 1.2, t)) |
| 0 → 2.4 | Balloon y += 0.13H · easeInOutSine(t / 2.4); alpha 1 → 0.9 |
| 0 → 2.4 | Clouds decelerate linearly to a stop: climb = t − t²/4.8, then holds at 1.2 |
| 0 → 1.5 | A low cloud bank fades in: radial at (0.5W, 0.66H), radius 0.55W, cloud colour at 16 % |
| 1.6 → 2.2 | Failure headline, small line and Try again fade in |
| ≥ 2.0 | Settled: bob 0.003H · sin(2π t/5), sway 0.017 rad (1°) · sin(2π t/6.2). It never freezes. |

**Try again** restarts the build and plays `climb` from t = 0.

### 2.7 Close ×

Close doesn't cancel the build:
- The screen goes away, and the journal's Film button switches to the inline "Making…" state (§4).
- Tapping the button reopens the full screen at the **current** build time, so the loop picks up where it is.
- When the film is ready in the background, the Film button returns to "Film" and the next tap opens the player directly, with no lift-off.

---

## 3. Saving the video (bottom sheet, determinate)

### 3.1 Layout

The sheet sits over the film, which stays paused and visible behind it under a scrim of `rgba(5,6,18,.6)`.

| Element | Spec |
|---|---|
| Sheet | Full width, radius 28 on the top corners only, gradient skyBottom → `#16133F` → skyTop (top to bottom), 1 pt top border muted at 16 %. Padding: top 26, bottom 18 + max(16, safe area). Height fits its content. |
| Headline | Fraunces 24/1.2, centred, side padding 24, up to 2 lines |
| Flight path | A canvas the full width of the sheet, 132 pt tall, directly under the headline |
| Small line | 13/1.45, `#AEACB7`, centred, min-height 20 |
| Actions | Side padding 22, 12 pt below the small line. Primary 54 pt (radius 17, amber); quiet text button 44 pt |

There's no grabber while saving: swipe-to-dismiss would hide a running job. Cancel is explicit.

### 3.2 The flight path

Fractions below are of the path canvas: `W` is the sheet width, `H` = 132.

| Part | Spec |
|---|---|
| Curve | point(u) = (lerp(0.12W, 0.88W, u), 0.80H − 0.13H · sin(πu)), u in 0..1: a shallow arc that peaks in the middle |
| Dots | Every ~9 pt (n = round(0.76W / 9)). Unfilled: r 1.5, muted at 45 %. Filled (u ≤ progress): r 1.8, amber. |
| Trail | 2 pt round line from u = 0 to progress, amber at 35 % (18 % when failed) |
| Start mark | Ring r 4 at point(0), 1.5 pt, muted at 60 % |
| Landing mark | Circle r 11 at point(1), 1.5 pt stroke, muted at 50 %, with a check (−4.5,0.3 → −1.2,3.5 → 4.8,−3.4), 2 pt, muted at 70 %. When landed: fill amber, stroke amber, check navy. |
| Balloon | Height 64 · min(1, W/342). Box centre x = point(progress).x. Basket bottom = point(progress).y − 9. |

**`travel(progress)`.** The balloon's x is exactly `progress`; there's no easing between progress updates beyond the 60 fps redraw. Add these on top:

| Part | Formula |
|---|---|
| Bob | 2.5 pt · sin(2π t / 3.6) |
| Sway | 0.02 rad · sin(2π t / 5.4) |
| Lean | +0.035 rad (2°), tilted into the direction of travel while saving |
| Burner | flicker(t, 5.4, 1, 0.12) |

Feed progress from the encoder: `framesDone / totalFrames`. Update at least 10× a second. Never estimate it.

### 3.3 `land` (0.9 s, when progress reaches 1)

With `v = time in land / 0.9`:

| Part | Formula |
|---|---|
| Basket bottom | point(1).y − lerp(20, 11, easeOutCubic(v)): it settles onto the top of the check circle |
| Squash | 4 % · sin(π · clamp((v − 0.55) / 0.45)), anchored at the basket |
| Lean | 0.035 · (1 − v) |
| Check fill | smooth(0.6, 0.95, v) |
| Copy | At the end: headline "Saved to Photos"; small line removed; Share (primary) and Done appear |

Afterwards (`done`), the balloon sits on the check with a 1 pt bob (period 4 s) and its burner flicker (base 0.1).

### 3.4 Sheet states

| State | Balloon | Headline | Small line | Actions |
|---|---|---|---|---|
| Saving | travel(progress) | Saving your film | {pct} · keep Storyni open | Cancel |
| Saved | done (on the check) | Saved to Photos | — | **Share** · Done |
| Paused (app was closed) | Hovering at progress, burner off, still bobbing | Paused at {pct} | — | **Continue** · Cancel |
| Failed | Sinks 9 pt onto the path over 1.6 s (easeInOutSine), burner off, alpha 0.85; trail dims | Couldn't save the video | — | **Try again** · Cancel |
| Not enough space | Waiting on the start mark (1 pt bob, period 4 s) | Not enough space on your phone | Free up about 150 MB and try again. | **Try again** · Cancel |
| Photos permission off | Waiting on the start mark | Storyni can't save to Photos | — | **Open Settings** · Cancel |

**Format `{pct}` with the locale's percent formatter**, never by hand: EN gives "42%", RU gives «42 %» (with a no-break space). The prototype follows this. The brief wrote "42 %" for English; switch to that only if you prefer it.

### 3.5 Transitions

- **Save video** tapped:
  - Check Photos permission. If it's off, show the permission state. **Open Settings** opens the app's settings page; when the user returns, check again and start automatically if access is now on.
  - Check free space: estimated size × 1.2 + 50 MB. If there isn't enough, show the no-space state, with the MB figure from the estimate, rounded up to the nearest 50.
  - Otherwise, start Saving at progress 0.
- **Progress reaches 1:** play `land`, then show Saved. Save to Photos happens before `land` starts, so "Saved" is true.
- **App goes to the background:** pause the encoder and keep the partial file. On return, show Paused at the same progress. **Continue** resumes from the last encoded frame; the balloon is already there.
- **Encoder error:** show Failed. **Try again** restarts from the last checkpoint if the encoder supports it, otherwise from 0. When restarting lower, the balloon flies back to that point over 0.4 s (easeInOutSine) before travelling.
- **Cancel:** stop the encoder, delete the temp file and close the sheet. Nothing is saved.
- **Done:** close the sheet. **Share:** open the system share sheet with the MP4.

---

## 4. Inline small (24–32 pt)

The balloon fills a 28 × 28 pt box (24–32 allowed), with height 0.92 × the box.

| Part | Formula |
|---|---|
| Bob | 1.2 pt × (size/28) · sin(2π t / 3.6) |
| Burner | flicker(t, 5.4, 0.4, 0.12) |
| Sway, clouds, polaroids | None |

| Where | Spec |
|---|---|
| Film button while a film builds in the background | The pill turns from solid amber to navy surface `rgba(19,23,54,.95)` with a 1.5 pt amber border at 60 %. An amber balloon can't be seen on an amber pill. Contents: 28 pt balloon + "Making…" / «Собираем…», cream Roboto 600 15. Same 56 pt height. Tapping it reopens the full-screen build (§2.7). |
| Film options sheet row while a video saves | 28 pt balloon + "Saving · 42%" / «Сохраняем · 42 %», Roboto 500 14 cream, 48 pt row. Tapping it reopens the save sheet. |

---

## 5. Reduced motion

When the system Reduce Motion setting is on, nothing travels:

| Surface | Behaviour |
|---|---|
| Building | Balloon fixed at its base position. Alpha 0.86 → 1 and scale ±1.2 %, period 4 s (sine). Clouds still, no polaroids. Stars fade in and twinkle (alpha only). Burner at pilot level. |
| Handoff | A 0.4 s crossfade from sky to the first frame, with no lift |
| Failure | Balloon shown at its settled position, alpha 0.9, no descent |
| Saving | The balloon still sits at `progress`, because position is information, not decoration. No bob, sway or lean; the same alpha breathing as building. Land becomes the check fill alone. |
| Inline | Alpha breathing only |

Copy timing doesn't change.

---

## 6. One asset: Rive state map

Build **one `.riv` file** with two artboards. Keep all text in Flutter so it stays localised and accessible.

**Artboard `balloon` (60 × 84).** Named layers as in §1. A state machine with:
- inputs `burner` (number 0–1, or let the timeline flare every 5.4 s), `amplitude` (number: 1 full, 0.4 sheet, 0.15 inline) and `reduced` (bool);
- state `idle`: the bob, sway and flare loop, 10.8 s.

**Artboard `sky` (responsive, fills the screen).** Sky gradient, the three cloud layers, stars, the polaroid and the sparkle, with the `balloon` nested inside. State machine `loading`:

| State | Type | Duration | Out |
|---|---|---|---|
| `idle` | loop | 10.8 s | — |
| `climb` | loop (idle + clouds + stars) | 10.8 s | trigger `ready` → `lift_off`; trigger `fail` → `descend` |
| `collect` | one-shot layered on climb, fired every 5.4 s at +2.7 s | 3.2 s | back to `climb` |
| `lift_off` | one-shot | 0.8 s | event `handoff_done` |
| `descend` | one-shot, then settled loop | 2.4 s + loop | trigger `retry` → `climb` |
| `travel` | blend by input `progress` (0–100) along the path | — | `progress` = 100 → `land` |
| `land` | one-shot | 0.9 s | event `landed`, then settled loop |

- The flight path, dots and check can live on a third artboard `path`, or be drawn in Flutter with `CustomPainter` from §3.2. They're simple, and the path has to stretch to the sheet width, so Flutter is easier.
- Without Rive, the pure functions in the prototype port one-to-one to a `CustomPainter` driven by a `Ticker`: `paint(canvas, size)` calls `render…(t)`.

---

## 7. Copy

The full list, with keys and the state each string belongs to, is in `strings.md`. Summary:

| Key | EN | RU |
|---|---|---|
| build.headline | Making your film | Собираем ваш фильм |
| build.line1 | Gathering your photos | Собираем фотографии |
| build.line2 | Reading your notes | Читаем ваши заметки |
| build.line3 | Choosing the best moments | Выбираем лучшие моменты |
| build.line4 | Setting the scenes | Расставляем сцены |
| build.line5 | Adding the music | Добавляем музыку |
| build.almost | Almost ready | Почти готово |
| build.long | Taking a little longer than usual | Чуть дольше обычного |
| build.fail.headline | We couldn't make your film | Не получилось собрать фильм |
| build.fail.line | Check your connection and try again. | Проверьте интернет и попробуйте снова. |
| tryAgain | Try again | Попробовать снова |
| close (VoiceOver label for ×) | Close | Закрыть |
| save.headline | Saving your film | Сохраняем фильм |
| save.line | {pct} · keep Storyni open | {pct} · не закрывайте Storyni |
| save.done | Saved to Photos | Сохранено в Фото |
| share / done | Share / Done | Поделиться / Готово |
| save.paused | Paused at {pct} | Пауза на {pct} |
| continue | Continue | Продолжить |
| save.fail | Couldn't save the video | Не удалось сохранить видео |
| save.space | Not enough space on your phone | Мало места на телефоне |
| save.space.line | Free up about {mb} MB and try again. | Освободите около {mb} МБ и попробуйте снова. |
| save.permission | Storyni can't save to Photos | Storyni не может сохранить в Фото |
| openSettings | Open Settings | Открыть настройки |
| cancel | Cancel | Отмена |
| saveVideo (entry point) | Save video | Сохранить видео |
| inline.making | Making… | Собираем… |
| inline.saving | Saving · {pct} | Сохраняем · {pct} |

The copy marked "entry point", "VoiceOver label" and the RU «Закрыть» / «Отмена» / «Сохранить видео» was added for completeness; the rest is from the brief.

**Russian.** It runs ~30 % longer. Headlines wrap to two lines (balanced). No line truncates at 375 pt.

**Copy note.** In Russian, the headline «Собираем ваш фильм» and the first line «Собираем фотографии» repeat the same verb. An option is «Отбираем фотографии» for line 1. Not changed.

---

## 8. Accessibility

- **Headline.** It's a status region: announce it once on entering each state.
- **Rotating small line.** Don't announce it; it would be chatty every 4 s.
- **Saving progress.** Announce at 25 %, 50 % and 75 % ("Saving your film, 50%"), then "Saved to Photos".
- **Balloon canvas.** It's decorative and hidden from assistive tech. The meaning is always in the text.
- **Tap targets.** All are ≥ 44 pt. Close × is first in focus order on the building screen.
- **Reduce Motion.** §5, and it follows the system setting live.

---

## 9. Test matrix

| Case | Expected |
|---|---|
| Build done in 0.6 s | Building screen shows ≥ 1.2 s, then lift_off |
| Build ~20 s | Lines rotate every 4 s; polaroids every 5.4 s; no visible loop seam at 10.8 s |
| Build 50 s | Line fixed on "Taking a little longer than usual" from 45 s |
| Phone starts composing | Line switches to "Almost ready" |
| Ready while a polaroid is mid-flight | lift_off waits ≤ 1.2 s for it to land in the basket |
| Offline during build | descend; Try again restarts climb |
| Close during build | Film button shows "Making…" with the inline balloon; tapping resumes the same moment |
| Save a 60 s film | Balloon x tracks frames exactly; at 100 % it lands, then Saved; file is in Photos |
| Background mid-save | Paused at {pct}; Continue resumes from that frame |
| Encoder error | Failed; Try again resumes or restarts, and the balloon flies back if lower |
| Low storage | No-space state with an MB figure; no file written |
| Photos permission off | Permission state; Open Settings → return with access → saving starts |
| Cancel mid-save | Temp file deleted; sheet closes |
| Reduce Motion on | Nothing travels; saving balloon still sits at progress |
| RU at 375 × 667 | Every headline fits in ≤ 2 lines; nothing truncated |
| 24 pt inline | Balloon still reads; bob ≤ 1 pt |
