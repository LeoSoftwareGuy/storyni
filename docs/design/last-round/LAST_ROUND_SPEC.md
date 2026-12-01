# Last Round — film template spec

> **For the implementing agent (Claude Code).** This is the full spec for the Last Round film template in the Storyni Flutter app (repo `LeoSoftwareGuy/traviato`). It is a **re-skin of Neon Night** (`NEON_NIGHT_SPEC.md`): same renderer, same beat clock, same cue table in beats, same scene sequence, same data model, same adaptation rules. The reference prototype is `Last Round Film.dc.html` + `last-round.jsx`. When this spec and the prototype disagree, the prototype's numbers win.
>
> Suggested order:
> 1. Copy the Neon Night module and set `BPM = 120` (§2). The cue table in beats does not change.
> 2. Swap tokens, fonts and textures (§3), then the background and the balloon bar sign (§4).
> 3. Restyle the scenes in sequence order (§5).
> 4. New: balloon collage + cheers (§5.8) and the receipt ending (§5.9).
> 5. Data binding (§7: three new fields) and edge cases.
> 6. Export at 1080×1920 30 fps with the audio track.
>
> Acceptance: frame-match the prototype at the cue times in §5. No counts on screen before the receipt.

Storyni film template for nights at the bar with friends (pub crawls, bar nights, after-work drinks, karaoke, house parties, birthday drinks, stag/hen nights).
Reference implementation: `last-round.jsx` (played by `Last Round Film.dc.html`).

---

## 0. Differences from Neon Night

**Reused unchanged (copy the code as is)**
- Beat clock, `beatEnv`, `flare`, cue table **in beats** (only `BPM` changes 126 → 120).
- `rng` (mulberry32) and every seed in NN §3.3. Easing set.
- Chapter model (`buildChapters`, photo shares, `pick`).
- Contact-sheet layout (`contactTiles`: grid x 72, y 950, cell 106.5, gap 12, 2–5 rows, heroes).
- Highlight schedule (lb 4 + j, seed `n×1000+j`, 3-step trail), zoom schedule (lb 6/9/12, seed `n×77+1`, 3 beats each), zoom target rect.
- Split / Burst / Timeline / Peak / Note **timings** (every start lb and duration).
- Plan row timings (rows at lb 1 + 0.1 s × i, ticks at lb 3 + d), 5-row cap, "+N MORE".
- Note line split (16 chars, 5 lines, "…") and timing (line i at lb 1 + 2i, signature after).
- Finale photo schedule (cell rank via `rng(424242)` Fisher–Yates, appear at lb 0.5 + 5.5 × rank / cells), outline draw lb 6–8, glow-up lb 8, bursts lb 8 and 12, headline lb 9.
- Balloon pose interpolation (IGN → COR on the last beat of Ignition, COR → END at Ending lb 1–2.5) and tube lighting order/timing.
- Flash budget, reduced-flashing switches, safe zone, determinism, adaptation and chapter-count rules.

**Styling only (same block, same timing, new look)**
| Block | Neon Night | Last Round |
|---|---|---|
| Background | Black + violet haze | **One top-down bar table for the whole film** (§4.2 TableDeco): dark sticky wood, ring stains, wet spots, bottle caps, crumpled napkins, a lying bottle, warm light pool top-left, smoke |
| Lasers layer | 6 beams | Removed. Replaced by a red neon spill behind the sign and drifting warm smoke |
| Balloon sign | Pink/cyan/green tubes | All red tubes, amber basket + flame, dark acrylic back plate in the corner |
| Ignition | Glitch title + reflection | Neon script title spelled left→right, then buzz; date chalked on a kraft beer mat that flips in |
| Plan | Neon rows | Chalkboard "TONIGHT'S SPECIALS", rows chalked in, chalk ticks; undone rows faint and smudged |
| Chapter card (Ch 1, Ch 3, Ch 5…) | Neon numeral, chromatic title, glowing tiles | "ROUND ONE" chalkboard + torn receipt tag, prints in 6-column rows on the bar top, full-width note strip, amber progress bar on a black band; highlight = flash pop + lift + red marker circle; zoom = flash pop then the print lifts up (no laser) |
| Chapter card (Ch 2, Ch 4…) | as above | **Wall of Shame** corkboard (§5.3b): pinned prints, string lights, 3 neon-circled prints zoom up |
| Typed note | Mono `>` line + cursor | Mono on a full-width paper strip that slides in, 1 char per frame, no cursor |
| Progress bar | N neon segments | N amber outlined segments on a black band at the bottom |
| Split | Wiping neon strips | Torn diagonal split, before → after: print 1 on a blurred bar photo, torn paper reveals print 2 below, hand-drawn arrow, red star, two torn time tags |
| Burst | Neon frames pop | Wall top + table, big camera flash; captioned prints slapped onto the table |
| Timeline | 2-column vertical masonry, vertical scroll | Prints stand along the bar counter, times chalked under them, horizontal scroll |
| Peak | Laser fan + clipped strips | "Whoops" table: up to 6 prints slapped down, doodles and stickers drawn on each on its beat |
| Note | Neon tube lines over blurred photo | The check on a round table: lines print in receipt mono, one line circled in red marker, red signature |
| Title effect | Glitch-in | Write-on (left→right reveal) |
| Hit effect | Neon flare | Camera-flash pop (white core, 3 streaks) + print overexposure |
| Motion | Static camera | Hand-held drift on the whole scene layer |

**New**
- **Table / mirror / counter layouts** (§4.2 furniture, §5.4a mirror, §5.5b counter).
- **Finale:** balloon-shaped photo collage on the bar top (replaces the heart) + **cheers** (two pints clink on lb 8 and lb 12, foam splash replaces confetti).
- **Ending:** a bar **receipt** prints line by line with real data, the balloon sticker is stamped on it, then "Storyni" in neon script and `{firstName} · {Mon YYYY}`.
- Data: `firstPhoto`, `lastPhoto`, `funLine` (§7).

---

## 1. Output

| | |
|---|---|
| Canvas | 1080 × 1920 px, portrait, origin top-left. Clip everything to the frame. |
| Frame rate | 30 fps |
| Length | 68.000 s = 136 beats (3 chapters). See §9 for other chapter counts. |
| Determinism | Every pixel is a pure function of `T` (seconds). No live randomness, no wall clock, no physics. All randomness comes from `rng(seed)` (§3.3). The hand-held drift is a sum of sines of T. |
| Safe zone | **Bottom-right `x ≥ 760, y ≥ 1640` (320 × 280)** is left for the platform UI. No text, labels, counters or key photos go here. Only wood, smoke, bottle caps, ring stains, grain and (in Finale) the right-hand pint glass reach it. |

---

## 2. Music and the beat grid

**Track brief:** a 120 bpm, 4/4 upbeat indie-rock / soulful bar-band track (live drums, bass, guitar, piano or organ, a gang-vocal chorus).
- Bars 1–2 (0–4 s): count-in, room tone, a single strummed chord as the sign buzzes on.
- Bars 3–13 (4–26 s): verse groove. Kick on 1 and 3, snare on 2 and 4, bass and rhythm guitar.
- Bars 14–24 (26–48 s): second verse, a tambourine and handclaps on 2 and 4, organ pad.
- Bars 25–27 (48–54 s): **pre-chorus build.** Band drops to piano + claps, a drum fill in bar 27.
- **Bar 28, beat 1 = 54.000 s: the LIFT** (finale). Full band, sing-along "whoa-oh" chorus.
- Bars 32–34 (62–68 s): outro. Last chorus line, cymbal swell, ring-out.

```
BPM  = 120
BEAT = 60 / BPM = 0.500000 s
BAR  = 4 × BEAT = 2.000000 s
beatToSec(b) = b × BEAT
secToBeat(s) = s / BEAT
```

Everything inside a scene is timed in local beats `lb` from the scene cue. Every hit (cut, slap, flash pop, tick, highlight, clink) is on an integer or half beat. To re-sync to another track, change `BPM`; all seconds are recomputed as `beats × 60 / bpm`.

```
f = frac(T / BEAT);  beatEnv = exp(−f × BEAT / 0.14)
flare(T, at, τ) = T < at ? 0 : exp(−(T − at) / τ)
```

---

## 3. Shared tokens

### 3.1 Colours (RGB)

| Token | Hex | Use |
|---|---|---|
| night | #0E0604 | Canvas fill |
| wall | #1C0D07 → #33190D | Wall planks gradient |
| table | #55301A → #2A140A | Table top gradient |
| amber | #FFB347 | Ch 1 accent, sconce light, basket/flame tubes, beer |
| neon | #FF2E2E | Sign tubes, title glow |
| neonCore | #FFE3DC | Hot core of neon tubes and neon script fill |
| red | #D6262B | Marker circles, signature, sticker line art |
| chalk | #F1ECE0 | Chalk text, ticks |
| chalkY | #F4D77A | Chalk times, Ch 3 accent |
| board | #1B1D1A | Chalkboard |
| print | #FBF9F3 → #ECE6DA | Instant-print paper |
| paper | #F4F0E6 | Receipt slips |
| ink | #2A2420 | Receipt and marker ink |
| kraft | #CFAB7A → #8E6B40 | Beer mat |
| brass | #F0D08A → #5A4220 | Counter rail, clip |
| cream | #EAD9B8 | Ch 4 accent, end line |
| beer | #F7A526 → #C8670E, foam #FFF8E8 | Pints |

Chapter accent cycle: amber, #FF6A4D, chalkY, cream, amber… (used for the chalk numeral only).

**Neon recipe (title / wordmark):** fill neonCore, `text-shadow 0 0 3px neon, 0 0 10g px neon, 0 0 26g px neon, 0 0 60g px neon@60%`.
**Neon tube (sign):** stroke neon, then a core stroke #FFF1EC at 40% width α 0.85; glow = two gaussian blurs σ `6g/scale` and 3×.
**Chalk:** text in chalk colour masked by a noise texture (§3.5) + `0 0 1px` same-colour shadow.

### 3.2 Type

| Role | Font | Notes |
|---|---|---|
| Neon title, "Storyni" wordmark | Neonderthaw (fallback Yellowtail) | Title-cased from the uppercase title. k = 0.5 |
| Chalk headlines, chalk numerals, marker notes, captions | Permanent Marker | Caps. k = 0.70 (0.72 for chalk headlines) |
| Labels, times, receipt | IBM Plex Mono 500 / 700 | Caps, letter-spacing 1–3 px |

**Auto-fit:** `size = min(maxSize, maxWidth / (chars × k))`, longest line for multi-line text.

### 3.3 Seeded random (mulberry32)
Same function as NN §3.3. Seeds: grain `frame×7+3` · placeholder photo `i×977+13` · contact highlight `chapter×1000+j` · zoom picks `chapter×77+1` · finale order `424242` · **new:** card tile tilt `chapter×500+k` (±4°) · timeline print tilt `i×41+7` (±3°) · collage tile `k×31+5` (final tilt ±8°, entry spin ±28°) · splash `seed×1000+k`.

### 3.4 Easing
`enter = easeOutCubic` · `pop = easeOutBack` · `slam = easeOutExpo` (slaps, stamps) · `inQ = easeInCubic` (glasses swinging in) · `scroll = easeInOutCubic` · Ken Burns linear.

### 3.5 Reusable effects

**Write-on** (replaces Glitch-in): `clip inset(−25% (1−p)×100% −25% −6%)`, p = linear over 0.5 s (titles) or 0.8 beat (note lines). Reduced: 0.3 s opacity fade, no clip.
**Buzz-on** (sign tubes, title): Neon Night tube-on flicker, unchanged.
**Slap** (prints landing): over 0.28 s with `slam`: scale 1.35→1, rotation (rot ± 9°)→rot, opacity in over the first 25%, shadow lift 1→0.
**Slide**: translate from off-frame with `enter`.
**Flip** (beer mat): `perspective(1200) rotateY(90°→0)`, `pop`, 0.5 s.
**Camera-flash pop** at (x, y), size s, amount a: radial `#FFF 0% → #FFF6E4@90% 9% → #FFD6A0@35% 28% → 0 64%` plus three 4 px streaks at 15°, 75°, 135°, blend screen. On the print under it: photo brightness × (1 + 0.55a), contrast 0.9 when brighter than 1.2, a white radial overlay at (68%, 26%) α 0.8a. Local only (not full frame).
**Instant print**: outer box w × h, paper gradient, photo inset 5% w on top/sides and 15% w at the bottom (caption strip). Shadow `0 (3+18L)px (8+30L)px rgba(0,0,0,0.5+0.15L)` where L = lift 0..1.
**Marker circle**: ellipse `w+36 × h+36` around a print, stroke red 5, rotated −8°, drawn with `pathLength 1`, dash 1.08 over 0.2 s.
**Ken Burns**: unchanged.

Textures (all procedural, no image files):
- Grain: NN tile, opacity 0.10.
- Chalk mask: 160 px fractal noise, baseFrequency 1.3, alpha = 2.15 − 2.6·R.
- Wall: planks 148 px + 6 px seam @55% black, fine grain stripes, sconce glow at (0%, 36%) amber@42%.
- Table: planks 268 px + 4 px seam, two grain layers, light pool at (45%, 32%) amber@26%.

---

## 4. Layer order (bottom → top)

1. Night fill #0E0604.
2. **Scene layer** (moves with the hand-held drift):
   1. Scene content (one block per scene, §5), each block draws its own wall / table / counter first.
   2. **Smoke**: three blobs 1400 × 840, radial warm white@0.11 → 0, blend screen. Centres `(260+120 sin(0.11T), 480+60 cos(0.09T))`, `(820+120 sin(0.11T+2), 1060+60 cos(0.09T+1))`, `(480+120 sin(0.11T+4), 1580+60 cos(0.09T+2))`, rotated −12°, −6°, 0°. Fades out with the outro.
   3. **Balloon bar sign** (§4.1) with its red spill.
3. **Flash overlay** (full frame): radial `#FFF 0% → #FFD6A0@75% 45% → 0`, opacity = drop flash + glow-up flash (§5.8).
4. Warm grade: `rgba(255,150,60,.08)` blend soft-light.
5. Grain (overlay, 0.10, offset re-rolled per frame).
6. Vignette: ellipse at (50%, 45%), clear to 50%, `rgba(10,3,0,.62)` at 100%.
7. Outro black 0→1 over the last 2 beats (67.0 → 68.0 s).

**Hand-held drift** (applied to layer 2 as `translate(dx, dy) rotate(rz) scale(1.03)`; the 1.03 hides the edges):
```
dx = 5 sin(2πT/7.3) + 3 sin(2πT/3.1 + 1)
dy = 4 sin(2πT/5.9 + 2) + 2 sin(2πT/2.3) + thud
rz = 0.25° sin(2πT/9.7)
thud = 7 × flare(T, stampAt, 0.09)      // receipt stamp, §5.9
```
×0.5 and no thud when reduced. Can be switched off (`handheld` tweak).

### 4.1 Balloon bar sign
- Same viewBox 200 × 300 and the same tube paths as NN §4.1. Colours: env, gores, bands, neck + ropes **neon red**; basket and flame **amber**.
- Tube thickness `4.5 + 6.5 × clamp((w − 130)/470)`; unlit glass α 0.08.
- **Red spill:** a circle 2.6w across centred on (x + w/2, y + 0.75w), radial red@55% → 0 at 62%, opacity 0.4 × average tube brightness.
- **Back plate** (bar-sign acrylic): rect at (x − 0.12w, y − 0.08w), 1.24w × 1.62w, radius 0.06w, `rgba(22,6,5,.62)`, 1 px `rgba(255,140,120,.2)`. Opacity `clamp((330 − w)/130)`: full in the corner, gone at full size.
- **Poses** (x, y, w): IGN `315,150,450` · COR `884,64,130` · END `80,430,320`. Interpolation and timing as NN.
- Glow g: `0.9 + 0.3 beatEnv`; Finale `+0.9 flare(lb 8, 0.5)` (0.3 reduced); Ending 1.15.

### 4.2 Furniture (shared pieces)
| Piece | Spec |
|---|---|
| Counter(y) | Table texture from y down + brass lip at y−6, h 14, gradient #F0D08A→#9A7638→#5A4220, shadow below |
| Chalkboard(x,y,w,h) | Wood frame 20 px (#6A3E20→#3E2210), board #1B1D1A with two soft smudges + 168° streaks, inset shadow 40 px |
| Ring stain(x,y,d) | Circle, border 4.5% d `rgba(40,14,3,.45)`, blur 1.2 |
| Bottle cap(x,y,d=74) | Crimp `repeating-conic #B39A6C/#6A5536 7°`, inner disc radial #E6D8B5→#6E5A3B, shadow |
| Receipt slip | Plex Mono 500 36 px, ink on paper, padding 12/22, rotation ±1.5°, shadow `0 6px 14px rgba(0,0,0,.5)` |
| Napkin | #F7F4EE + 45° emboss lines, inner embossed square inset 38, shadow |
| Pint(w,h,fill) | Clip `polygon(0 0,100% 0,87% 100%,13% 100%)`, glass tint, beer height `fill × 0.94h`, foam `min(0.12h, 0.35 × beer)`, highlight stripe at 18%, outline stroke |
| Balloon sticker(d) | Cream disc, red line-art balloon (env, 2 gores, neck, ropes, basket) stroke 9 vb |

No real brands: mats, caps, glasses and signs carry no logos or text other than the user's own.

---

## 5. Sequence (3 chapters)

| # | Scene | Cue (s) | Beat | Length | Background |
|---|---|---|---|---|---|
| 1 | Opening (Ignition) | 0.000 | 0 | 2 bars | Wall + counter at 1660 |
| 2 | Plan | 4.000 | 8 | 3 bars | Wall + board |
| 3 | Ch1Card (3 zooms) | 10.000 | 20 | 4 bars | Wall top, counter at 925, board |
| 4a | Ch1Split | 18.000 | 36 | 2 bars | Wall + mirror |
| 4b | Ch1Burst | 22.000 | 44 | 2 bars | Table |
| 5a | Ch2Card | 26.000 | 52 | 2 bars | as 3 |
| 5b | Ch2Timeline | 30.000 | 60 | 3 bars | Wall + bar counter |
| 6a | Ch3Card (3 zooms) | 36.000 | 72 | 4 bars | as 3 |
| 6b | Ch3Peak | 44.000 | 88 | 2 bars | Table |
| 7 | Note | 48.000 | 96 | 3 bars | Table |
| 8 | **Finale (lift) — balloon collage + cheers** | **54.000** | **108** | 4 bars | Table |
| 9 | Ending — receipt | 62.000 | 124 | 3 bars → 68.000 s / b136 | Wall + counter at 1680 (fades in) |

Hard cuts on the cue. Unless stated otherwise, scene content fades 1→0 over its last 0.18 s.

### 5.1 Opening — 0.000 s, 8 beats

| Element | Position / size | Start (lb) | Dur | Effect |
|---|---|---|---|---|
| Sign tubes env / gore / band / neck / basket / flame | Pose IGN 315,150 · 450 × 675 | 0 / 1 / 2 / 2.5 / 3 / 3.5 | 0.32 s | Buzz-on |
| Props | Caps (150,1790) (330,1850 d66), ring (600,1800 d190) | — | — | Static |
| Title `titleCase({title})` | Centred, top 870. Neon script, fit(940, 200, 0.5) | 4 | 1.5 beats | Write-on, then buzz-on at lb 5.5 (one dip). Glow 0.9 + 0.3 beatEnv |
| Beer mat with `{date}` | Circle 360 at (360, 1190), rot −4°, kraft. Date chalked in 2 lines (first word / rest), fit(270, 96, 0.72) | 6 | 0.5 s | Flip-in |
| Exit (title, mat) | — | 7.4 | 0.5 s | Fade. Sign moves to the corner lb 7–8 |

### 5.2 Plan — 4.000 s, 12 beats

| Element | Position / size | Start (lb) | Dur | Effect |
|---|---|---|---|---|
| Lamp glow | Ellipse 520 × 300 at (280,160), amber@35% | — | — | Static |
| Board | (50, 290, 980 × 1300) | — | — | — |
| "TONIGHT'S SPECIALS" | Centred, top 360. Chalk, fit(820, 110, 0.72) | 0 | 0.5 s | Write-on |
| Underline | x 140, top 360 + 1.1·size, w 800, h 6, chalk | 0.5 | 0.4 s | Width 0→800, enter |
| Row i (i = 0..4) | y = 600 + 180i. Time x 110 chalkY 84 px, item after a 26 px gap, chalk fit(480, 84, 0.72), baselines aligned | 1 + 0.1 s × i | 0.45 s | Write-on |
| Done row d | Opacity 0.78 → 1 | **3 + d** | instant | Item scale 1 + 0.05 × flare τ 0.25 |
| · tick | x 900, y−6, 92 × 84, path `M4 40 L28 66 L76 6`, chalk stroke 9, chalk mask | 3 + d | 0.25 s | Draw dash 120→0 |
| Undone rows | Opacity 0.34, blur 0.8 px | — | — | Stay faint |
| "+N MORE" | x 380, top 1480, chalk 48, α 0.45 | 2 | 0.4 s | Fade |
| Exit | — | 11.4 | 0.5 s | Fade, scale 1→1.03 |

### 5.3 Chapter card "Round" (reusable) — Ch1 10.000 s (16 beats), Ch3 36.000 s (16), and every odd chapter

Set: wall with two panel trims (x 780, 1020), chalkboard (−30, 300, 770 × 660) behind the counter lip at 930, table below. Ring stains (60,1260 d240) (1020,1180 d220).

| Element | Position / size | Start (lb) | Dur | Effect |
|---|---|---|---|---|
| Flash | Full frame radial at (82%, 12%) `#FFF → #FFD6A0@50% 22% → 0 62%` | 0 | τ 0.16 s | α 0.35 × flare (reduced 0.12, τ 0.4) |
| Torn receipt tag | (70, 16), w 500, mono 36, 3 lines: `CH 0n/0N` / `{title}` / `{from} – {to}`, zig-zag bottom 16 × 12 | 0.5 | 0.3 s | Drops from −260 |
| Numeral `n` | (200, 290), IBM Plex Mono 700 330 px, outline stroke 7 chalk + −55° hatch fill, chalk mask | 0 | 0.25 s | Clip top→bottom (slam), scale + 0.05 × flash |
| "ROUND / {WORD}" | (70, 640), chalk, fit(520, 140, 0.72), lh 0.98, 2nd line indented one space. WORD = ONE…FIVE | 1 | 0.5 s | Write-on |
| Coaster | (590, 740), 220², radius 16, rot 5°, cream with a ring stain | 1.5 | 0.4 s | Pop |
| Prints | 6 columns: print 156 × 180, pitch 168 × 196, x0 = 42. Tiles = n ≥ 6 ? min(18, floor(n/6)×6) : n. Block centred vertically in y 958–1546. Tilt `rng(n×500+k)` ±3° | 2 + 0.03 s × k | 0.28 s | Deal: drop 40, scale 1.3→1 |
| Highlight | Tile k | 4 + j every beat, until lb 6 on 16-beat cards | — | Lift, scale 1.1, tilt × 0.3, flash pop + red marker circle; trail 0.5 / 0.25 |
| Note strip `{note}` | (0, 1576), full width, h 96, paper, mono 500 fit(960, 36, 0.6), padding-left 60 | 4 | 1 char / frame | Slides in from −1100 |
| Black band | (0, 1690, 1080 × 230), #140B06 → #060302 | — | — | Static (background only) |
| Progress | (72, 1790), total width 628, gap 10, h 22, amber 3 px outline | 3 | 2 beats | Previous full, current fills 0→1 |

No counts on the band (counts appear only on the receipt).

**Zooms** (16-beat cards with ≥ 4 tiles; c = lb 6, 9, 12; picks `rng(n×77+1)`): flash pop on the tile at c (s 320, τ 0.25), scrim `rgba(12,5,2,.72)` × z, print lifts tile → **(90, 430, 900 × 1030)** over c + ½…c + 1 beat, tilt → −2°, landing flare τ 0.3, caption = photo time in marker at c + 1, back at c + 2.5 (easeInOutCubic).

### 5.3b Chapter card "Wall of Shame" — Ch2 26.000 s (8 beats), and every even chapter

| Element | Position / size | Start (lb) | Dur | Effect |
|---|---|---|---|---|
| Cardboard sign "THE WALL / OF SHAME" | (250, 70, 580 × 300), torn-edge clip, kraft, rot −1.5°, marker 96 ink | 0 | 0.3 s | Slam down from −420 |
| Corkboard | (40, 410), w 1000, h = rows × 226 + 70, frame 18 px #5A3418, cork dots | — | — | Static |
| Prints | 6 columns, 150 × 196, pitch 163 × 226, jitter ±5 px, tilt ±3° (`rng(n×600+k)`). Tiles = min(30, floor(photosSoFar/6)×6): this chapter's photos first, then earlier chapters' | 0.25 + 0.025 s × k | 0.25 s | Slap scale 1.25→1, push pin (red/blue/yellow/green) or tape (20%) |
| String lights | Wire `M40 BY+20 Q540 BY+140 1040 BY+20`, 9 bulbs on the curve, glow 120 px | — | — | Glow 0.75 + 0.25 beatEnv |
| Slip `CH 0n/0N · {title}` / `{from} – {to}` | (48, min(1650, board bottom + 30)), rot −1.5° | 1 | 0.3 s | Fade |
| Zoom ×3 | Picks `rng(n×77+1)` from this chapter's tiles. Cycle c = lb 2, 4, 6 | c | 2 beats | Neon red circle r 150 + curved arrow (from 260 px to the side, 300 px above, or below for rows above y 900) draw in 0.25 s, flash pop at c; print lifts to (90, 430, 900 × 1030) over c + ½…c + 1, holds, back over c + 1.5…c + 2. Circle/arrow fade at c + ½. Caption = time at c + 1 |

The 8-beat card has no separate highlight run: the three neon-circled zooms are the highlights.

### 5.4a Split — 18.000 s, 8 beats — torn diagonal, before → after

Uses the first 2 split photos (a 3rd is ignored). Top half: photo 1 blurred 18 px, brightness 0.55, red-to-clear wash. Bottom half: photo 2 blurred 16 px, brightness 0.7, amber spotlight wash, clipped below a jagged diagonal edge from (0, 1500) to (1080, 1200) with a 16 px paper rim (#F4F0E6).

| Element | Position / size | Start (lb) | Dur | Effect |
|---|---|---|---|---|
| Print 1 | (80, 200, 880 × 760), rot −3°, tape | 0 | 0.45 s | Slides down from −900 |
| Time tag 1 | (100, 890), rot −6°, torn paper, mono 72 | 1 | 0.28 s | Slap 1.4→1 |
| Torn lower half | Edge polygon | 2 | 0.45 s | Rises from +900 (reduced: 0.3 s fade) |
| Print 2 | (70, 1180, 690 × 600), rot −2°, two tape strips. Right edge x 760 (safe zone) | 2.5 | 0.45 s | Rises from +900 |
| Arrow | Double-stroke marker arrow, box (520, 880, 160 × 340) | 3 | 1 beat | Draw |
| Red star + time tag 2 | Star (700, 1080) 90 px; tag (760, 1060) rot 5° | 4 | 0.3 s | Pop / slap |
| Pulses | Print i | 2 + i, 5 + i | τ 0.3 | Flash pop s 420 + scale 1.03 |

Time tags = `from + span × split.pick[i]`.

### 5.4b Burst — 22.000 s, 8 beats — prints slapped on the table

Set: table full frame; wall band 0–640 on top (amber glow at 18%/20%, red glow at 90%/30%, dark lip 26 px). Big flash bloom at (600, 640), s 760, α 0.45 + 0.35 × Σ slap flares. Round cream coaster d 390 at (160, 1150), cap d 110 (480, 1540), rings (1000,960) (90,1600) (220,1790).

Slots (x, y, w, h, rot): `[70,180,560,600,−5]` `[450,460,560,600,4]` `[60,800,560,600,−2.5]` `[380,1060,500,540,3.5]`.

| Element | Start (lb) | Dur | Effect |
|---|---|---|---|
| Print i slapped | 1 + i | 0.28 s | Slap + flash pop (s 420) τ 0.3. Caption = photo time, marker 48 |
| Print i picked up | 5 + i | 1 beat | On top, lift 1, scale 1.06, settles over the last 40% |
| Label `{burst.label}` | 1 | 0.3 s | Slip at (48, 1760) |

### 5.5b Timeline — 30.000 s, 12 beats — along the bar counter

Set: wall, shelf at y 380 (h 16), counter top from 1080, brass rail at 1408 (h 22), counter front panels 1420–1920.

| Element | Position / size | Start (lb) | Dur | Effect |
|---|---|---|---|---|
| Title `{chapter.title}` | (72, 150), chalk, fit(760, 130, 0.72) | 0 | 0.5 s | Write-on. Fixed |
| Print i (m ≤ 8) | x = 90 + 540i, y 520, 460 × 540, tilt `rng(i×41+7)` ±3°, brightness 0.72 | 1 + 0.06 s × i | 0.4 s | Slide in from +140, enter |
| Time i | Centred under print, top 1180, chalk 72, α 0.6 | with print | — | — |
| Highlight | Item j | 2 + j | — | Print lifts 30 px, scale 1.04, tilt × 0.4, brightness 1, flash pop τ 0.3; time turns chalkY α 1 and gets a chalkY marker ellipse 300 × 120. Holds on the last item |
| Scroll | Row translateX(s) | 2 + j | 0.35 s | s = clamp(540 − centreX(j), minS, 0), minS = 990 − rightEdge(last) |
| Row mask | Clear at 0 → solid 70…1010 → clear at 1080 | — | — | — |

### 5.6b Peak — 44.000 s, 8 beats — "Whoops" table

Set: table; yellow and green coasters (no text), crumpled receipt + pen right, caps; flash bloom at (90, 140), s 560, α 0.55 + 0.35 × Σ flares.

Slots (x, y, w, h, rot): `[120,430,430,470,−5]` `[560,490,430,470,4]` `[80,890,430,470,−2.5]` `[520,950,430,470,3]` `[130,1330,410,450,−4]` `[570,1210,380,420,5]` (last one ends at y 1630, clear of the safe zone).

| Element | Position / size | Start (lb) | Dur | Effect |
|---|---|---|---|---|
| Print i (n = 3–6) | Slot i | 0.25 i (16th notes) | 0.28 s | Slap (rot ±10° → rot), small flash 0.6 τ 0.25 |
| Pulse | Print i | 2 + i, then all at 7 | τ 0.3 | Flash pop + lift + scale 1.03 |
| Doodles | Per print (WH_DOODLES): white stars / crown / motion lines on the photo, ink star or arrow on the bottom strip; stickers: red smiley, pink blob, yellow crown | 2 + i | 0.35 s | Line doodles draw (pathLength), stickers pop; each extra doodle 0.3 later |
| Title `{chapter.title}` | Centred in 0–1000, top 150, marker chalk colour, fit(640, 200, 0.7) | 0 | 0.5 s | Write-on |
| Underline | (160, 150 + 1.05·size), 680 wide, chalk stroke 9 | 0.5 | 0.4 s | Draw |
| Label `{peak.label}` | Slip at (300, 1770) | 1 | 0.4 s | Fade |

### 5.7 Note — 48.000 s, 12 beats — the check on the table

Set: wall top with a taped photo (30, 120, 520 × 380, rot −1.2°, brightness 0.85 — a photo from Ch 2); round table ellipse (−260, 700, 1600 × 1500) with rim light; coaster (−60, 1140) 300², cap (900, 1290), napkin (840, 1520) 380 × 440, pen from (110, 1500) at 62°.

| Element | Position / size | Start (lb) | Dur | Effect |
|---|---|---|---|---|
| Check | (270, 930), w 540, h = 70 + 62 × header lines + 44 + lines × lh + 170, rot −0.8° | 0 | 0.35 s | Slides up from +900 |
| Header `{tag}` split at " · " | Centred, mono 600 52 px, ls 4, one line each | 0.5 | 0.2 s | Fade |
| Dashed rule | Under the header | 0.5 | 0.2 s | Fade |
| Line i (max 5) | x 50, mono 700 fit(430, 64, 0.68), lh 1.32 × size | **1 + 2i** | 2 chars / frame | Prints character by character (reduced: line fades in 0.3 s) |
| Red marker circle | Around line `circle` (default = second-to-last line): x 22, w = chars × 0.7 size + 70, h 1.95 size | 2 + 2·circle | 0.3 s | Draw |
| Dotted rule | Under the last line | 0.5 | — | — |
| Signature `— {firstName}` | Centred, 50 px under the rule, marker 58 red | 1 + 2 × lines | 0.4 s | Write-on |
| Exit | — | t1 − 0.25 s | 0.25 s | Fade |

### 5.8 Finale — 54.000 s (the lift), 16 beats

| Element | Position / size | Start (lb) | Dur | Effect |
|---|---|---|---|---|
| Lift flash | Flash overlay | 0 | τ 0.12 | α 0.5 (reduced 0.12, τ 0.4) |
| Table props | Ring (150,1500 d230), caps (960,1260) (120,360) | — | — | — |
| Collage prints | Each balloon cell gets a 164 × 182 print (9 px border, photo 146 × 140) at cell − (12, 16), final tilt ±6° | 0.5 + 5.5 × rank/cells | 0.22 s each | Slap: scale 1.7→1, spin ±28° → final tilt, shadow lift, flash brightness τ 0.25. Later prints paint on top |
| Neon outline | ENV, NECK, ROPES (red) and BASKET (amber) at box (240, 300, 600 × 900), scaled 1.04 about the centre. Stroke 2.6 vb + core 0.9 vb, glow σ 1.4g / 4.2g | **6** | 2 beats | Draw `pathLength 1`, dashoffset 1→0, enter |
| Bounce | Collage + outline scale about (540, 750) | from 8, every beat | — | `1 + 0.03 × flare(beat, 0.12)` (0.015 reduced) |
| Glow-up | Outline g 0.9→1.3 + 0.9 flare; sign + 0.9 flare; prints brightness + 0.5 flare, then + 0.1 holds | 8 | τ 0.5 | Flash overlay 0.22 (reduced 0.08) |
| **Cheers** | Two pints 230 × 390, top 1380, centres x 400 / 680 at contact, rot +13° / −13° about the bottom centre | 7 → 8 | 1 beat | Swing in: separation 1100→0 with easeInCubic, **contact on lb 8** |
| · bounce | — | 8 | 3 beats | sep = 34 · \|sin(2π(lb−8))\| · e^(−2.4(lb−8)) |
| · second clink | — | 11 → 12 | 1 beat | Apart to 90 (enter, 0.6 beat), back to 0 (inQ, 0.4 beat), **contact on lb 12**, same bounce |
| · exit | — | 14 | 1.5 beats | sep 0→1200, inQ |
| Foam splash 1 / 2 | 60 / 40 drops from (540, 1400) | 8 / 12 | 2.6 s | See below |
| Headline `{finaleHeadline}` | Centred, top 110, rot −3°. Marker white with 9% stroke #A3121A (paint-order stroke), fit(620, 140, 0.7) | 9 | 0.45 s | Write-on + pop scale 1.3→1 |

**Balloon cells:** 150 px grid (140 px cells) over the box; a cell is used when its centre and ≥ 2 of its corners (inset 30) fall inside ENV ∪ NECK ∪ BASKET → ~16 cells, so every photo is readable. The app picks 16 photos evenly spread over the night (starred first). Photo for cell k = `floor(k × N / cells) mod N`.

**Foam splash** (drop k; t = T − burst; r = `rng(seed×1000+k)`): angle −90° ± 75°, speed 500–1600, `d = (1 − e^(−2.6t))/2.6`, x = 540 + cos a · v · d, y = 1400 + sin a · v · d + 900t². Size 8–22 round, colour foam #FFF6E2 (55%) or beer #F7A526. Opacity 0.95 until 1.4 s, linear to 0 at 2.6 s.

### 5.9 Ending — 62.000 s, 12 beats — the receipt

| Element | Position / size | Start (lb) | Dur | Effect |
|---|---|---|---|---|
| Collage, headline | Scale 1→0.85 about (540, 750) | 0 | 1.5 beats | Fade out |
| Ending set | Wall + counter at 1680, caps, ring | 0 | 1.5 beats | Fade in over the table |
| Sign | COR → END (80, 430, 320) | 1 | 1.5 beats | Enter, g 1.15 |
| Clip | Brass clip 120 × 70 centred over the receipt at top 124 | 0 | 1.5 beats | Fade with the set |
| Receipt paper | x 430, top 170, w 600, zig-zag tear at the bottom | 0 | — | Height = 76 + printed lines × 60 + 50 (+ 230 stamp area after the last line, enter 0.3 s) |
| Line k | Mono 38 (overrides below), padding 40 | **1.5 + 0.5k** | 0.15 s | Paper feeds down one line (enter); the line appears at once |
| Stamp: balloon sticker d 200 | Centred on the receipt's stamp area (bottom − 235) | 1.5 + 0.5 × lines + 0.5 | 0.2 s | Scale 1.8→1, rot −30°→12°, slam. Camera thud 7 px (τ 0.09) |
| "Storyni" | Centred, top 1300, neon script 190 px | 8 | 0.5 s | Fade + rise 24 |
| `{firstName} · {Mon} {YYYY}` | Centred, top 1540, mono 40, ls 3, cream | 8.5 | 0.5 s | Fade + rise 24 |
| Fade to black | Full frame | 10 | 2 beats | → 68.000 s |

**Receipt lines (real data only):**
```
{TITLE}                       centred, 700, fit(510, 46, 0.6)
{DATE} · {firstPhoto}         centred, 32
----------------------
PLACES ........... {chapters.length}
PHOTOS .......... {photosTotal + videosTotal}
NOTES ........... {notesTotal}
HOURS OUT ....... {hours}
----------------------
"{funLine}"                   centred, 34 — only if funLine is set
TOTAL: ONE GREAT NIGHT        700, 36
```
`dots(label, value)` pads to 20 characters with dots. `hours = floor((lastPhoto − firstPhoto) / 60)` (minutes wrap past midnight); under 60 min → `"{m} MIN"`. With the fun line there are 10 lines (stamp at lb 7.5), without it 9 (stamp at lb 7).

---

## 6. Flashing safety

- **Limit: no more than 3 flashes in any 1 s window.** At 120 bpm beat-locked pops run at 2/s.
  - Contact-sheet, split, burst, timeline and peak flash pops are **local** (one print), at most one per beat.
  - Finale photo slaps (~27/s) carry only a local brightness bump (+0.5 → 0, τ 0.25) on a 48 px print — no frame flash.
  - Sign buzz-on: one dip per tube, tubes ≥ 0.5 beats apart.
- Full-frame flashes, 5 in total: three chapter-card flashes (warm white, radial from the top-right, α ≤ 0.35), the lift (white→amber, α 0.5) and the glow-up at lb 8 (α 0.22). **No red full-screen flashes.** The red neon spill is a steady local glow.
- **Reduced-flashing version** (user setting; also when the OS has reduce motion on):
  - Buzz-on → 0.3 s linear fade. Write-on → 0.3 s fade.
  - Camera-flash pops → soft fades: every pop and print flare × 0.4–0.5.
  - Card flash α 0.12 τ 0.4; lift flash α 0.12 τ 0.4; glow-up α 0.08.
  - Highlights fade in over 0.15 s; plan ticks fade over 0.2 s without the scale bump.
  - Collage bounce 0.015; hand-held drift × 0.5; no stamp thud.
  - Timings unchanged: one cue sheet for both versions.

---

## 7. Data the app fills

Same model as Neon Night (`NeonNightFilm`, NN §7), renamed `LastRoundFilm`, plus three fields:

```ts
LastRoundFilm extends NeonNightFilm {
  firstPhoto: 'HH:MM'          // takenAt of the first photo → receipt date line + HOURS OUT
  lastPhoto: 'HH:MM'           // takenAt of the last photo  → HOURS OUT
  funLine?: string | null      // one short line from the owner's own notes, ≤ 22 chars, uppercase;
                               // app picks the shortest note sentence; null → line omitted
}
```
Sample: `title 'FRIDAY DRINKS'`, `date 'FRI 13 NOV'`, `firstName 'Leo'`, `monthYear 'NOV 2026'`, `photosTotal 47`, `notesTotal 6`, chapters `THE ANCHOR` (split + burst), `KARAOKE` (timeline, no note), `LAST ORDERS` (peak), `noteMoment.lines ['GOT KICKED OUT','OF KARAOKE.','SANG ANYWAY.','BEST NIGHT','OF THE YEAR.']`, `finaleHeadline 'ONE MORE ROUND'`, `funLine 'SANG ANYWAY.'`.

`noteMoment.bgPhoto` is used as the taped photo on the wall in the Note scene. New optional `noteMoment.circle: int` picks the line that gets the red marker circle (default: second-to-last). `momentsCount` is not shown (the receipt shows PHOTOS instead). Moment-type choice rules: unchanged.

---

## 8. How each block adapts

| Block | Fewer photos | No note | Long text |
|---|---|---|---|
| Opening | — | — | Script fit(940, 200, 0.5); date mat fit(270, 96) |
| Plan | 0 items → scene skipped (−6 s). 1–5 rows keep the 180 px pitch | — | Item fit(480, 84, 0.72) |
| Chapter card (Round) | Full rows of 6 up to 18; < 6 photos → one partial row; block re-centres vertically | Note strip omitted | Note strip fit(960, 36); title shown on the receipt tag |
| Chapter card (Wall of Shame) | Rows of 6 up to 30, padded with earlier chapters' photos; board height follows rows; < 3 chapter photos → fewer zooms | — | Slip text, no wrap |
| Split | 2 prints → sw 408 | — | Slip, no wrap, keep < 24 chars |
| Burst | 2–3 prints → first 2–3 slots | — | — |
| Timeline | 2–8 prints; scroll clamps so the last print stays fully visible | — | Title fit(760, 130) |
| Peak | 3–6 prints, first n slots; pulses stop at n | — | Title fit(640, 200) |
| Note | 1–5 lines, check height follows | `noteMoment = null` → skipped (−6 s) | 16 chars / line, fit(430, 64) |
| Card zooms | Needs ≥ 4 tiles; else highlight runs to the end | — | — |
| Finale | Always ~16 prints; N > cells → sampled evenly | — | Headline fit(620, 140) |
| Ending | — | No funLine → 9 lines | Title line fit(510, 46) |

Photo count 20–200 never changes the film length.

---

## 9. Chapter count → length

| Chapters | Blocks | Length |
|---|---|---|
| 1 | Card (4 bars, zooms) + split + burst | 24 bars → 48.0 s |
| 2 | + card (2) + timeline (3) | 29 bars → 58.0 s |
| 3 (reference) | + card (4, zooms) + peak (2) | 34 bars → 68.0 s |
| 4 | + card (2) + 1 moment (2) | 38 bars → 76.0 s |
| 5 | + card (2) + 1 moment (2) | 42 bars → 84.0 s |

- Each extra chapter adds 4 bars = **8 s** (card 2 + moment 2); a timeline moment is 3 bars (+2 s). A zoom card adds 2 more bars (+4 s).
- Zoom rule, optional Plan/Note (−6 s each), Finale + Ending always close: as NN.
- The lift always lands on the Finale cue. Cut the track so its chorus starts on that bar.

---

## 10. Render checklist

- Fonts: Neonderthaw, Permanent Marker, IBM Plex Mono (400/500/700), loaded before the first frame.
- Neon glow: blur-based (`MaskFilter.blur` / `ImageFilter.blur`), glow colour = stroke colour.
- Chalk: render the text, then `BlendMode.dstIn` with the noise texture (§3.5).
- Textures are procedural; cache the wall / table / board as pictures per scene.
- Shadows on prints are part of the look — keep them (Flutter `BoxShadow`).
- Same seeds on every platform; frame f renders at `T = f / 30`.
