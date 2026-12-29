# Storyni Director: implementation spec

Prototype: `storyni-director.html`, one self-contained file that works offline. It has a state switcher, EN/RU, Reduce Motion, larger text and pressed states, at 390 × 844 and 375 × 667. It uses the glass-controls tokens unchanged (see `GLASS-CONTROLS.md`).

Where this document and the prototype disagree, **the prototype is correct**.

**This replaces `AI-DIRECTOR-CONSENT.md` and the earlier Storyni Magic spec.** It's the same flow as Magic, renamed to the Storyni Director, with director imagery instead of sparkles and a Film button that never changes its label. No with/without comparison, no "Make it without AI", no end card, no asking per memory.

URL options:
- `?state=onboarding|sent|journal|needs|making|profileOn|confirmOff|profileOff|profileTurnOn`
- `&film=film|preview|again` (the Film button's normal label)
- `&lang=en|ru`, `&rm=1` (Reduce Motion), `&type=1` (one Dynamic Type size larger), `&pressed=1`
- `&t=2.5` (freeze the animation at a time in seconds)
- `&frame=big|small|both`, `&capture=1` (one bare phone)

## Files

| File | What it is |
|---|---|
| `storyni-director.html` | The interactive prototype. The animation is `directorPose(t, width, height)` in its script. |
| `STORYNI-DIRECTOR.md` | This spec |
| `png/<state>-en.png`, `png/<state>-ru.png` | Every state at 390 × 844 (@2x): `onboarding`, `what-is-sent-sheet`, `journal-director-off`, `film-tapped-sheet`, `turned-on-making-film`, `profile-on`, `profile-turn-off-confirmation`, `profile-off`, `profile-switching-on-sheet` |
| `png/journal-film-preview-*`, `journal-film-again-*` | The Film button's other labels, unchanged while the Director is off |
| `png/onboarding-anim-1-loose`, `-2-gathering`, `-3-framed` | Three moments of the animation |
| `png/*-reduce-motion`, `*-larger-text`, `*-pressed` | Those variants |
| `png/se-*.png` | Every state at 375 × 667, EN and RU, plus larger text |

**Sample memory:** the animation uses the app's three hot-air balloon photos (`journal/balloon_1–3`) as a sample. Ship it as app assets; it contains no user data. The Journal screen's photos are crops of your screenshots, as test content only.

---

## 0. Decisions

| Question | Decision | Why |
|---|---|---|
| Name | **Storyni Director** / **Режиссёр Storyni** everywhere. Headline: "Meet the Storyni Director" / «Знакомьтесь: режиссёр Storyni». | Your brief |
| Where it's asked | **Once, during onboarding**, right after sign-up and before the usage & crash reports screen. After that, only when the user taps Film with the Director off, or switches it on in Profile. | Films need the Director, so the natural moment is "this is how your films get made". Nothing nags. |
| The visual | **The Director at work** on a sample memory. Loose photos and a handwritten note gather into a film page, then **viewfinder corners close in and frame it**, like a shot being lined up. | The user has no photos yet. It shows the job without a word, and the framing is the director motif. |
| The motif | Storyni's balloon with a **tiny clapperboard** hanging from the basket (onboarding, animation stamp). A **clapperboard line icon** for the Claude/Anthropic line and the Profile row. No sparkles anywhere. | Subtle, and reads as "director" |
| The small label above the headline | "HOW YOUR FILMS GET MADE" / «КАК СОЗДАЮТСЯ ВАШИ ФИЛЬМЫ» | Frames the screen as onboarding, not a permission prompt. My addition; remove it if you'd rather not. |
| "Not now" | **Full width, glass capsule, cream label**, directly under "Turn on" | The brief's clear-choice rule; only the visual weight differs |
| The Film button | **Never changes.** It keeps reading Film / Preview / Watch again, as it does today. With the Director off, a tap opens a sheet. | Your brief |
| The sheet | One sheet with two titles: **"Your film needs the Storyni Director"** from the Film button, **"Turn on the Storyni Director"** from the Profile switch | From Film, the user wanted a film, so the title says why it's asking. From Profile, they're only switching it on. |
| Turning off | A confirmation with **two equal-size** buttons: "Keep it on" carries the amber tint (the cancel-style answer), "Turn off" is plain glass | Equal size, so turning off isn't harder |

### Flow

```
Sign-up ─▶ [Meet the Storyni Director] ──Turn on──▶ director = on  ─┐
                                       └─Not now──▶ director = off ─┤
                                                                    ▼
                                         [Usage & crash reports]   (separate screen, not in this design)
                                                                    ▼
                                                                  Home

Journal ─ Film / Preview / Watch again ─▶ director on?  yes ─▶ as today
                                                        no  ─▶ [Your film needs the Storyni Director]
                                                                 ├─Turn on──▶ director = on ─▶ balloon "Making your film"
                                                                 └─Cancel / × / scrim ─▶ back to the journal

Profile ─ switch ON→OFF ─▶ [Turn off the Storyni Director?] ──Turn off──▶ director = off
                                                            └─Keep it on──▶ unchanged
        ─ switch OFF→ON ─▶ [Turn on the Storyni Director] ──Turn on──▶ director = on   (no film starts)
```

**"Watch again" with the Director off:** watching a film that's already made needs no Director, so it plays as normal. The sheet appears only when a tap would make a new film: Film, or Preview when the preview hasn't been made yet. The prototype shows the sheet for every label so the flow can be tried with each.

---

## 1. Onboarding screen

Full screen, no top bar and no close button: it's an onboarding step with two answers.

| Part | Spec |
|---|---|
| Top | Safe area top + 18 |
| Body | A column, side padding 24, centred |
| Balloon | 60 × 66 pt: Storyni's balloon with a tiny clapperboard (15 × 14 in an 80 × 96 box) hanging off the basket on a thin cream line. The clapper is cream `#FBFAF6`, with its top bar tilted −16° and three navy stripes. It bobs ±1.5 pt every 3.6 s. Decorative. |
| Kicker | JetBrains Mono 10, 0.2 em, `#F2A65A`, 8 pt below the balloon |
| Headline | Fraunces 34/1.1, cream, centred, 6 pt below |
| Sentence | Roboto 15/1.5, `#C9C7D4`, centred, max width 340, 10 pt below |
| Animation stage | 16 pt below. It takes all the height that's left, min 150 pt, full body width. §2. |
| Facts | 3 rows, 16 pt below, gap 9. Each: 18 pt amber `#F2A65A` icon (small-photos, shield-check, clapperboard) + Roboto 13/1.42 `#D6D4E0` |
| Link | "What exactly is sent ›", Roboto 500 14, `#F2A65A`, underlined at 45 %, 44 pt tall tap area, 10 pt below. Opens §4. |
| Actions | Pinned under the body, side padding 24, gap 10, bottom = safe area bottom − 6 (min 16) |
| Turn on | Solid amber pill, height 56, radius 28, Roboto 600 16.5, navy, with the Film button's sheen, edges and pressed state |
| Not now | `GlassTextButton` secondary, full width, min-height 48, radius 24, Roboto 500 15.5 `#E6E4EE` |

### Fitting the screen

- **390 × 844 and iPhone SE:** no scrolling, in EN and RU.
- **Short screens (height < 700):** the layout tightens.
  - The balloon is hidden; the kicker keeps the screen's identity.
  - Headline 29; sentence 14/1.45 with 6 pt above it.
  - Stage margin 10, minimum 132.
  - Facts 12.5 with gap 7; link margin 0; actions gap 8.
- **Larger text:** the stage gives up height first, down to its minimum. If the content still overflows, the body scrolls. The buttons stay pinned, and the body's last 28 pt fade out to show there's more.

---

## 2. The director animation

A pure function of time: `pose = directorPose(t, stageWidth, stageHeight)`, with `t` in seconds, looping every **L = 5.0 s**. Each element has a box (centre x, centre y, width, height), a rotation, a scale and an opacity. In Flutter, draw it with a `CustomPainter`, or position the widgets with a `Ticker`, from the same formulas.

**Reduce Motion:** draw `t = 3.0` (the finished, framed page) and stop.

### 2.1 Geometry (`sw`, `sh` = stage size; `cx = sw / 2`, `cy = sh / 2`)

| Thing | Value |
|---|---|
| Film page | Height `ph = sh`, width `pw = round(sh × 9 / 16)`, centred |
| Polaroid card | Width `cw = min(0.62 pw, 0.27 sw)`, height `1.2 cw`, colour `#FBF7EE`, radius 3, shadow `0 8 20` black 35 % |
| Photo window | Inside a card: inset 6 % left/right/top, 20 % bottom |
| Note card | Width `min(0.62 sw, 1.5 pw)`, height `max(34, 0.2 sh)`. Paper `#F1EDE1`, ruled every 16 pt at ink 8 %, radius 4. Text Fraunces italic in ink `#2A2640`, size `max(9, 0.26 × note height)`. |
| Title area | Centre `(cx, cy + 0.30 ph)`, width `0.82 pw`, height `0.22 ph` |

**Loose positions (t = 0)**

| Element | Centre | Size | Rotation |
|---|---|---|---|
| A: balloon photo 1 | `(cx − 0.31 sw, 0.40 sh)` | card | −9° |
| B: balloon photo 2 | `(cx + 0.31 sw, 0.37 sh)` | card | +8° |
| C: balloon photo 3, the hero | `(cx, 0.33 sh)` | card × 1.12 | −3° |
| Note | `(cx + 0.03 sw, 0.80 sh)` | note card | +2° |

### 2.2 Timeline

`ease` = easeInOutCubic. `g = ease((t − 0.6) / 1.0)` is the gather progress.

| t (s) | What happens |
|---|---|
| **0.0 – 0.6** | Rest: the loose cards and the note, as in §2.1 |
| **0.6 – 1.6 · gather** | **A** and **B** move to `(cx ∓ 0.12 pw, cy − 0.04 / 0.07 ph)`, scale their size to 60 %, rotate to ∓4°, and fade out (opacity `1 − smooth(0.6, 1.0, g)`), as if tucked behind the hero. **C's photo window** grows into the page: its box goes from the window rect to the page rect, rotation −3° → 0°, corner radius 2 → 14. Its white card fades out faster (`1 − smooth(0, 0.45, g)`). **The note paper** moves to the title area and fades (`1 − smooth(0.2, 0.7, g)`). **The note's words** move to the title area too; the ink copy fades out (`1 − smooth(0.35, 0.75, g)`) while a cream copy fades in (`smooth(0.45, 0.95, g)`), and the font grows to `0.105 pw`. |
| **1.6 – 2.0 · finish** | `fin = smooth(1.6, 2.0, t)`. The page grade fades in (§2.3), the 1 pt amber border at 55 % with its glow, and the kicker "DAY 1 · SAMPLE" (mono `0.056 pw`, `#F2A65A`, just above the title). The balloon-with-clapperboard stamp pops in: centre `(cx + 0.36 pw, cy − 0.40 ph)`, width `0.13 pw`, scale 0.6 → 1 with `ease`, opacity 0.9 × fin. |
| **1.7 – 2.3 · frame the shot** | Four viewfinder corners close in on the page. `vf = ease((t − 1.7) / 0.6)`; gap from the page edge `lerp(0.22 pw, 0.05 pw, vf)`; arm length `vs = max(10, 0.14 pw)`. Corner `i` with direction `(dx, dy)` ∈ {(−1,−1), (1,−1), (1,1), (−1,1)} has a `vs × vs` box centred at `(cx + dx (pw/2 + gap − vs/2), cy + dy (ph/2 + gap − vs/2))`. Each corner is an L of two 1.6 pt strokes, cream `#FBF3E4`, 3 pt outer radius, amber glow (`0 0 4` `#F29520` 45 %). Opacity `0.9 × smooth(1.7, 2.1, t) × (1 − out)`. |
| **1.6 – 4.2 · hold** | The finished page. The hero photo pushes in slowly inside its frame: scale `1 + 0.05 × smooth(1.6, 4.2, t)`. |
| **4.2 – 4.6 · fade** | The whole page (hero, grade, border, kicker, title, stamp, corners) fades out: `out = smooth(4.2, 4.6, t)` |
| **4.5 – 5.0 · return** | The loose cards and the note fade back in at their rest positions (`smooth(4.5, 5.0, t)`), so t = 5.0 equals t = 0. No jump. |

### 2.3 The finished page

It's the same chapter-page look as the real film:
- **Grade:** vertical gradient `#140E28` 25 % at 0 → 0 at 35 % → `#0C0A1E` 15 % at 55 % → `#0A081A` 88 % at 100 %. Plus an amber wash `#F29520` at 12 % and an inner vignette (40 pt blur, black 45 %).
- **Title:** Fraunces italic `0.105 pw` / 1.2, `#FBF3E4`, text shadow `0 1 8` black 40 %, balanced wrap.

### 2.4 The sample note

| | EN | RU |
|---|---|---|
| Note (handwritten) | Up before sunrise, and the whole sky was balloons. | Встали до рассвета, а всё небо было в шарах. |
| Title it becomes | “The whole sky was balloons.” | «Всё небо было в шарах.» |
| Kicker | DAY 1 · SAMPLE | ДЕНЬ 1 · ПРИМЕР |

The title is part of the note, which is exactly what the Director does with real notes.

### 2.5 The small version (Turn on sheet)

Same function in a 150 pt tall stage (110 on short screens). At that size the loose cards are small, and the finished page reads best, as `film-tapped-sheet-*.png` shows.

---

## 3. Journal: the Film button

**It never changes.** It's the solid amber Film pill from `GLASS-CONTROLS.md` §6.3, with the same icons and labels as today:

| | EN | RU |
|---|---|---|
| Not made yet | ▶ Film | ▶ Фильм |
| Preview | ▶ Preview | ▶ Превью |
| Made | ↻ Watch again | ↻ Смотреть снова |

**Tap with the Director off:** opens the sheet in §5, titled "Your film needs the Storyni Director". For "Watch again", see the note in §0.

The bar fits as in `GLASS-CONTROLS.md`, in this order:
1. Labels on.
2. Photo and Note become icon-only, 56 pt wide, keeping their VoiceOver labels.
3. The Film label wraps onto two lines.

"Смотреть снова" with larger text on iPhone SE is the only case that needs step 2 (`se-journal-film-again-larger-text-ru.png`).

---

## 4. "What exactly is sent" sheet

- **Sheet:** the standard bottom sheet. Radius 28 on the top corners, gradient `#1C1850` → `#16133F` → `#14123A`, grabber, `GlassIconButton` Close × (top 12, right 14). Scrim `#050612` at 60 %; tapping it closes. Padding 24; bottom = safe area.
- **Text:** title Fraunces 24/1.2. Lead line Roboto 13.5/1.45 `#C9C7D4`. Group labels mono 10, 0.16 em, `#8E8C9B`.
- **Rows:** min-height 40, Roboto 14.5 `#E6E4EE`, 1 pt dividers. Amber check-circle icons for sent, muted minus-circle for not sent.

| | EN | RU |
|---|---|---|
| Title | What exactly is sent | Что именно отправляется |
| Lead | Each time a film is made, from that memory only: | Для каждого создания фильма из воспоминания: |
| Label | SENT | ОТПРАВЛЯЕТСЯ |
| | Small copies of its photos | Уменьшенные копии его фото |
| | Its notes and captions | Его заметки и подписи |
| | Its day titles | Названия его дней |
| | Its places and dates | Его места и даты |
| Label | NOT SENT | НЕ ОТПРАВЛЯЕТСЯ |
| | Your name and email | Ваше имя и почта |
| | Your contacts | Ваши контакты |
| | Your other memories | Другие ваши воспоминания |
| Button | Got it | Понятно |

---

## 5. The Turn on sheet

The same sheet style as §4, with two entry points and two titles:

| Opened from | EN title | RU title | Turn on does |
|---|---|---|---|
| Film button (§3) | Your film needs the Storyni Director | Для фильма нужен режиссёр Storyni | Closes the sheet; the existing balloon "Making your film" screen starts |
| Profile switch off → on (§6) | Turn on the Storyni Director | Включить режиссёра Storyni | Closes the sheet; the switch shows on; no film starts |

| Part | Spec |
|---|---|
| Title | Fraunces 24/1.2 (right padding 52 for the close button) |
| Stage | 150 pt (110 on short screens), 14 pt below; §2.5 |
| Sentence | "It reads your notes…", Roboto 15/1.5 `#C9C7D4`, centred, 12 pt below |
| Facts | 2 rows: the small-copies line and the Claude/Anthropic line, styled as in §1 |
| Link | "What exactly is sent ›", centred; opens §4 on top |
| Turn on | Amber pill, full width, 56 |
| Cancel | `GlassTextButton` secondary, full width, 48 |

**Turn on and Cancel stay pinned** to the bottom of the sheet. If the content is taller than the sheet (iPhone SE, Russian, larger text), it scrolls under them behind a 14 pt fade. The sheet's top stays 50 pt below the top of the screen.

**Cancel, Close × or the scrim:** nothing changes, nothing is sent, and the user is back where they were.

---

## 6. Profile

**Row**
- **Section:** label "FILMS" / «ФИЛЬМЫ».
- **Card:** inset 22, radius 18, padding 16, fill `rgba(19,23,54,.7)`, 1 pt `rgba(29,34,72,.9)`.
- **Title:** amber clapperboard icon (16 pt) + "Storyni Director" / «Режиссёр Storyni», Roboto 600 16.
- **Line under it:** Roboto 13/1.45, `#AEACB7`.
- **Switch:** 51 × 31, amber when on; a real switch control, labelled by the title.

**Switch on → off** opens the confirmation; the switch stays on until the user confirms.
- **Dialog:** centred, max width 320, radius 26, gradient `#1E1A54` → `#16133F`, 1 pt rim muted 18 %, padding 22 / 20 / 16. Scrim 62 %; tapping it means Keep it on.
- **Title:** Fraunces 21/1.2. **Message:** Roboto 14/1.45 `#D6D4E0`.
- **Buttons:** stacked, full width, both 48 pt. "Keep it on" is `GlassTextButton` primary (amber tint); "Turn off" is secondary.

| | EN | RU |
|---|---|---|
| Title | Turn off the Storyni Director? | Выключить режиссёра Storyni? |
| Message | New films need the Storyni Director. Films you already have keep playing. | Для новых фильмов нужен режиссёр Storyni. Уже готовые фильмы продолжат воспроизводиться. |
| Buttons | Keep it on · Turn off | Оставить · Выключить |

**Switch off → on** opens the sheet in §5, titled "Turn on the Storyni Director".

---

## 7. State

```
director {
  enabled:        bool       // per account, on the server; false until the user taps Turn on
  consentVersion: int        // bump if what is sent ever changes; then re-ask with the Turn on sheet
  updatedAt:      timestamp
}
```

- **Turn on** (onboarding, sheet): `enabled = true`, `consentVersion = current`.
- **Not now** (onboarding): `enabled = false`. The onboarding screen is shown **once per account**.
- **Turn off** (Profile confirmation): `enabled = false`.
- **A Film tap that would make a new film,** with the Director off or an outdated `consentVersion`: show the sheet (§5).
- **Films already made keep playing** whatever the setting; they're stored results.
- **Send nothing to Claude unless** `enabled == true` for the current `consentVersion`.
- **Offline:** apply the answer locally and sync it; if two devices conflict, the latest `updatedAt` wins.

---

## 8. Strings

| Key | EN | RU |
|---|---|---|
| kicker | HOW YOUR FILMS GET MADE | КАК СОЗДАЮТСЯ ВАШИ ФИЛЬМЫ |
| headline | Meet the Storyni Director | Знакомьтесь: режиссёр Storyni |
| sentence | It reads your notes and picks your best photos, so your film tells your story. | Он читает ваши заметки и выбирает лучшие фото, чтобы фильм рассказал именно вашу историю. |
| fact_sent | Only small copies of a memory’s photos and its notes are sent, and only to make your film. | Отправляются только уменьшенные копии фото и заметки воспоминания, и только для вашего фильма. |
| fact_training | Never used to train AI. | Никогда не используется для обучения ИИ. |
| fact_provider | Powered by Claude, an AI by Anthropic. Turn it off anytime in Profile. | Использует Claude (ИИ от Anthropic). Можно выключить в любой момент в профиле. |
| link_sent | What exactly is sent | Что именно отправляется |
| turn_on | Turn on | Включить |
| not_now | Not now | Не сейчас |
| cancel | Cancel | Отмена |
| close (VoiceOver) | Close | Закрыть |
| sheet_title_film | Your film needs the Storyni Director | Для фильма нужен режиссёр Storyni |
| sheet_title_profile | Turn on the Storyni Director | Включить режиссёра Storyni |
| film / preview / again | Film / Preview / Watch again (unchanged) | Фильм / Превью / Смотреть снова (unchanged) |
| profile_section | FILMS | ФИЛЬМЫ |
| profile_row | Storyni Director | Режиссёр Storyni |
| profile_row_line | Your AI film director: makes your films from your notes and best photos. Powered by Claude by Anthropic. | Ваш ИИ-режиссёр: создает фильмы из ваших заметок и лучших фото. Использует Claude от Anthropic. |
| off_title | Turn off the Storyni Director? | Выключить режиссёра Storyni? |
| off_message | New films need the Storyni Director. Films you already have keep playing. | Для новых фильмов нужен режиссёр Storyni. Уже готовые фильмы продолжат воспроизводиться. |
| off_turn_off / off_keep | Turn off / Keep it on | Выключить / Оставить |
| sent_sheet_* | see §4 | see §4 |
| sample_* | see §2.4 | see §2.4 |
| a11y_stage | Example: loose photos and a handwritten note come together into a film page, with the note as its title over the best photo. | Пример: разрозненные фото и заметка от руки собираются в страницу фильма — заметка становится заголовком над лучшим фото. |

Your wording is used exactly where you gave it. The rest are my suggestions: the kicker, the Profile sheet title, the off-dialog title, the Russian Profile line and off message (you gave English only), the sheet's lead line and group labels, the sample note, "Close", "FILMS" and the VoiceOver texts.

---

## 9. Accessibility

**Contrast** (on the lightest background, `#1A1648`):

| Text | Ratio |
|---|---|
| Sentence `#C9C7D4` | 10.1 : 1 |
| Facts `#D6D4E0` | 11.5 : 1 |
| Link / kicker `#F2A65A` | 8.3 : 1 |
| Group labels `#8E8C9B` | 5.1 : 1 |
| Navy on amber | 8.2 : 1 |

**Clear choice.** "Not now" and "Cancel" are full width, 48 pt, cream labels, directly under the main button, pinned and never scrolled away (on the sheet too, §5). In the off dialog both buttons are the same size.

**VoiceOver**
- **Order:** headline, sentence, stage (one image with the description in §8), the three facts, link, Turn on, Not now.
- **Hidden:** the balloon, its clapperboard, the stamp and the viewfinder corners are decorative.

**Dynamic Type:** everything scales (×1.15 in the prototype); §1 and §5 for overflow, §3 for the bar.

**Reduce Motion:** the stage shows the finished, framed page; the balloon doesn't bob; the switch changes instantly.

---

## 10. Honesty checklist (confirm before shipping)

| Claim | Must be true |
|---|---|
| Only small copies of a memory's photos and its notes are sent, only to make your film | The upload has downscaled images and only the fields in §4, from the memory being made into a film, used only for that film |
| Not sent: name, email, contacts, other memories | No account identifiers in the payload; no other memory's data |
| Never used to train AI | True of Storyni's agreement and account settings with Anthropic, and of Storyni's own handling. For example, check the account isn't enrolled in anything that allows training on inputs. |
| Powered by Claude, an AI by Anthropic | Anthropic is the only third party that receives the data. It's named on the onboarding screen and the sheet, as the brief requires. |
| Turn it off anytime in Profile | The Profile switch exists and takes effect for the next film |
| Your AI film director | It only makes films: it picks photos, orders them and takes titles from notes. The data isn't used for anything else. |
| Films you already have keep playing | Playing a film never calls Claude |

---

## 11. Test matrix

| Case | Expected |
|---|---|
| New account | Onboarding screen once, then usage & crash reports, then Home |
| Turn on | enabled = true; the first Film tap goes straight to "Making your film" |
| Not now | enabled = false; the Film button still reads Film |
| Film / Preview (off) | The sheet titled "Your film needs the Storyni Director" |
| … → Turn on | The sheet closes; "Making your film" starts |
| … → Cancel, ×, scrim | Back to the journal; nothing sent |
| Watch again (off), film already made | It plays; no sheet |
| Profile on → off | Confirmation; Turn off sets enabled = false; Keep it on and the scrim change nothing |
| Profile off → on | The sheet titled "Turn on the Storyni Director"; on Turn on, the switch is on and no film starts |
| Existing films with the Director off | They play normally |
| `consentVersion` bumped | The next Film tap shows the Turn on sheet |
| RU, iPhone SE, larger text | Every screen fits; the sheet's content scrolls under its pinned buttons; nothing truncated |
| Reduce Motion | The finished page, still |
| VoiceOver | The order in §9; the stage reads its description |
| Offline answer | Stored locally and synced; nothing sent until enabled |
