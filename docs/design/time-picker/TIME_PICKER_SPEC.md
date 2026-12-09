# Time picker: the sky dial

> **#515 scope decisions (override the handoff where they differ):** there is **no Day row** — the Journal is already per day, so the picker only sets a time (no `memoryDays`, `initialDayIndex` or `dayIndex`; ignore the day chips in the prototype). **No time** is for **quests only**. Entry points are the three that exist today: the quest add/edit sheet, a note's *Edit time* and a photo's *Edit time*. Data: `quests.time`, `set_journal_note_time` and `set_photo_time` — no migrations. UI languages are EN and RU.

One shared component replaces the system time dialog everywhere a time is set: a **quest's** time, a **journal note's** time and a **photo's** time.

- Prototype: `Time Picker.dc.html` (logic in `time-picker.jsx`). The left panel jumps to every state: quest, note and photo at 06:10, 12:00, 19:45 and 23:30, the No time state, and typing. It also has toggles for the 12-hour clock and reduce motion.
- Artwork: `time-picker-art/` (sun, moon, horizon). The balloon is `create-memory-art/balloon.svg`.
- Look: same tokens as Create memory: background `#0C0F27`, surface `#131736`, primary `#F29520`, primary light `#F2A65A`, coral `#FF6D79`, purple `#8962C5`, cream `#FBFAF6`. Fraunces for the time and titles, Roboto for UI, JetBrains Mono for small labels. Sizes are Flutter logical px on a 402 × 874 screen.

---

## 1. API

```dart
Future<TimePickResult?> showSkyTimePicker(
  BuildContext context, {
  required TimePickerUse use,        // quest | note | photo
  TimeOfDay? initial,                // null = untimed (quests only)
  String? itemTitle,                 // shown in italics under the header
});

class TimePickResult { final TimeOfDay? time; } // time == null → "No time"
```

Cancel or a tap on the scrim returns `null`, which means "no change". **Done** returns the result. An untimed result is valid for quests only; notes and photos always keep a time.

## 2. Layout (bottom sheet)

The sheet style matches the Edit dates sheet: r26 top corners, `surface`, 1 px `border`, 38 × 4 grabber, and a scrim of `#07091A @ .72` with a 7 px blur. Its height fits the content: about 560 px.

| Zone | Spec |
|---|---|
| Header | **Cancel** (Roboto 600 13, textSecondary) · mono label (`QUEST TIME`, `NOTE TIME`, `PHOTO TIME`) · **Done** (600 13, primary). Hit targets ≥ 44 px. |
| Item title | Fraunces italic 14, textSecondary, centred. For example "Sunrise trek, Mount Batur". |
| Big time | `− [HH] : [MM] +`. The hours and minutes are separate 86 px-wide buttons in Fraunces 60, cream. The colon is Fraunces 54 in primaryLight. The − / + buttons are 44 px circles. In 12-hour mode an **AM / PM** pair (40 × 26, r8, mono 600 11) sits before the +. |
| Period line | Mono 10, .14em, textFaint: `DAWN`, `MORNING`, `MIDDAY`, `AFTERNOON`, `GOLDEN HOUR`, `NIGHT`, or `UNTIMED`. It turns coral for typing errors. |
| Sky dial | 358 × 172, r22, 1 px border (see § 3). 12 px below the period line. |
| Quick picks | A 5-column grid with 6 px gaps. Each tile is 48 px tall, r14: label in Roboto 500 12 and time in mono 9.5 (`09:00`). Now shows ◷. Selected tile: primary @ .18 fill, primary @ .55 border, primary text. |
| No time | (Quests only.) A full-width row (r16, 12 × 14 padding): title "No time", a sub-line, and a 38 × 22 switch. When on: purple @ .16 fill and purple @ .5 border. |

## 3. The sky dial

**Horizontal mapping.** x is linear in time across the whole day: `x = 20 + t/1440 · 318`. So the dial works like a slider, and any tap jumps straight to a time.

**Bodies and arcs.** Two arcs share the same horizon (y 126):
- **Sun**, 06:00–20:00: `y = 126 − 100 · sin(π · (t − 360) / 840)`. It is low at dawn, highest around 13:00 and low again at 19:45.
- **Moon**, 20:00–06:00, wrapping across midnight: `y = 126 − 64 · sin(π · ((t − 1200) mod 1440) / 600)`. It is high around midnight at both edges of the dial.
- The two bodies hand over at the horizon at 06:00 and 20:00, so the motion never jumps.

Both tracks are dotted (dash `0.1 5`, 1.5 px, round caps): the day arc in cream @ .42, the night arcs in `#B89AE8` @ .45.

**Sky.** A two-stop vertical gradient (top → horizon), interpolated from this table by hour:

| h | top | horizon | | h | top | horizon |
|---|---|---|---|---|---|---|
| 0 | `#060918` | `#121638` | | 15.5 | `#3F82CC` | `#E8D7B0` |
| 4.5 | `#0B1030` | `#1E2350` | | 18 | `#5A4C8C` | `#F2A65A` |
| 5.5 | `#1F2D5E` | `#5A5A8C` | | 19.5 | `#3E2F6E` | `#F29520` |
| 6.5 | `#3F64A8` | `#E9B4A0` (dawn blue) | | 20.5 | `#1A1A45` | `#6A3550` |
| 8 | `#3C86CF` | `#BFDDF2` | | 21.5 | `#0E1234` | `#241E4E` |
| 12 | `#2E8EE6` | `#CDEBFF` (noon) | | 24 | = 0 | |

- **Stars**: 22 fixed dots (r 0.9 / 1.4) whose opacity follows "nightness". That is 1 before 04:30 and after 21:00, and it ramps over dawn (04:30–06:30) and dusk (19:30–21:00). Each star twinkles on a 3 s loop.
- **Sun**: `sun.svg`, 48 px with a halo. Its core is tinted from `#F29520` near the horizon to `#FFE9A8` at height.
- **Moon**: `moon.svg`, a cream crescent.
- **Horizon**: `horizon.svg` hills in the background colour, with a 1 px cream @ .14 rim. The sun sinks behind them.
- **Balloon**: 22 × 31, sits on the left hill and bobs 2 px on a 4 s loop.
- **Hour labels**: `00 06 12 18 24`, mono 9, textMuted, in the ground strip.
- **Untimed**: the sky drops to saturate .2 and brightness .55, the body is hidden, and the arcs dim. A centred line reads "Untimed · Drag here or pick a time to set one".

## 4. Gestures and thresholds

| Input | Behaviour |
|---|---|
| Press or drag anywhere on the dial | Sets the time from x, snapped to **5-minute steps** (0 … 23:55). The dial captures the pointer (`touch-action: none`), so dragging never scrolls the sheet. The body scales to 1.18 and shows a ring while held. Dragging from the untimed state sets a time. |
| Tap hours or minutes | Highlights that segment and lays the sheet's own **number pad** over the sky dial, the dial's size (#537): `1 2 3 4 5` · `6 7 8 9 0` · `⌫ ✓`, on the app background, every key ≥ 44 pt (on a narrow phone the dial's area grows to fit them). No system keyboard, so the sheet never moves. When the hour is complete (2 digits, or 1 digit greater than 2 — greater than 1 in 12-hour mode), it commits and moves on to minutes. Minutes commit at 2 digits, or 1 digit greater than 5, and the pad goes. ⌫ drops a digit; on empty minutes it goes back to the hours. ✓ puts the pad away. Tapping the other segment switches, keeping a half-typed value; − / +, AM/PM, a quick pick or No time end the typing (what was typed counts). The picker never closes by itself — only Done. A hardware keyboard types too: digits, Backspace, Enter commits, Escape cancels. Out-of-range values are clamped (hours to 23 or 1–12, minutes to 59). The period line then shows "Hours go up to 23" in coral, with a 300 ms shake. Typed minutes are exact, not snapped. |
| − / + | ±1 minute, wrapping past midnight. Holding repeats after **380 ms**, every **70 ms**, and switches to ±5 minutes after 15 repeats (about 1 s). |
| Quick picks | Now = the current minute, exact. Morning 09:00 · Noon 12:00 · Evening 19:00 · Night 22:00. The body glides to the new time (see § 6). |
| AM / PM | Shifts by 12 h without changing the clock face. |
| No time | Toggles untimed. The last time is kept, so turning it off restores it. Any time input (drag, type, quick pick) turns untimed off. |

**12 / 24 h** follows `MediaQuery.alwaysUse24HourFormatOf(context)`. There is no in-app setting; the prototype's toggle only simulates the phone setting.

## 5. Haptics

| Moment | Flutter |
|---|---|
| Each new 5-minute step while dragging | `HapticFeedback.selectionClick()` (rate-limited to 1 per 16 ms) |
| Drag released | `HapticFeedback.lightImpact()` |
| Quick pick, No time toggled | `lightImpact()` / `selectionClick()` |
| − / + press, and each repeat | `selectionClick()` |
| Typed value clamped | `HapticFeedback.heavyImpact()` once |
| Done | `mediumImpact()` |

## 6. Motion

| Animation | Duration | Curve |
|---|---|---|
| Sheet in / out | 320 / 240 ms | `Cubic(.2, .8, .2, 1)` / ease-in |
| Scrim | 200 ms | linear |
| Quick pick glide (the time value tweens, so the body travels along its arc and the sky shifts with it) | 300 ms | `Curves.easeOutCubic` |
| Sky colour on discrete changes (±, typing) | 300 ms | linear |
| Sky and body while dragging | 0 ms (follows the finger) | — |
| Star opacity | 300 ms | linear |
| Body press scale | 120 ms | ease |
| Error shake | 300 ms | — |

## 7. Reduce motion

When `MediaQuery.disableAnimationsOf` is on:
- The sky changes colour **without animation**.
- Quick picks jump instead of gliding.
- Stars don't twinkle and the balloon doesn't bob.
- The sheet fades in (200 ms) instead of sliding.
- The shake is dropped; the error text stays.

## 8. Accessibility

- **Everything works without dragging**: typing, − / +, quick picks and No time. The dial is also keyboard and switch accessible.
- The dial is a `Semantics(slider: true)` with value text "21:40, night" and increase/decrease actions of ±5 min. Arrow keys move ±5 min, Page Up / Down ±1 h, Home / End go to 00:00 / 23:55.
- Hour and minute buttons are labelled "Hours, 21. Double-tap to type." The ± buttons are "One minute earlier" and "One minute later".
- A polite live region announces each committed change: "21:40", or "No time. This item stays untimed." On iOS, `SemanticsService.announce` fires once per gesture end, not on every step.
- The No time row (quests) is a switch.
- Contrast: the cream time on `surface` is 16.7:1; the textSecondary labels are 7.8:1.
- The dial artwork is excluded from semantics.

## 9. Where it opens

| Use | Opener | Done writes |
|---|---|---|
| Quest | The Time field in the Add / Edit quest sheet. The picker opens on top of that sheet. | `quests.time` (nullable) |
| Journal note | The note's *Edit time* (long-press on the timeline) | `set_journal_note_time`, on the note's own day |
| Photo | The photo's *Edit time* (long-press on the timeline) | `set_photo_time`, on the photo's own day |

## 10. Flutter implementation notes

- `lib/core/widgets/sky_time_picker/`: `sky_time_picker_sheet.dart`, `sky_dial.dart` (a `CustomPainter` for the sky, stars, tracks and body, plus an `SvgPicture` for the hills and balloon), `big_time_field.dart` and `sky_palette.dart` (the table above + `Color.lerp`).
- Hold the time as minutes (`int?`) in a `ValueNotifier`. Paint the dial with `RepaintBoundary` + `CustomPaint(painter: SkyDialPainter(listenable))`, so dragging repaints only the dial.
- Drag with a `GestureDetector` using `onPanDown` / `onPanUpdate`, plus `HorizontalDragGestureRecognizer` so the sheet's vertical drag-to-dismiss still works outside the dial. Use `x → minutes → (m / 5).round() * 5`.
- The quick pick glide is a 300 ms `AnimationController` tweening the minutes. A drag cancels it.
- Repeat on hold: a `Timer` (380 ms) followed by `Timer.periodic(70 ms)`. Cancel it on pointer up or cancel.
- Typing: no `TextField` (#537). `TimeDigitPad` over the dial calls `TimeEntryController.typeDigit` / `backspace` / `finishTyping`; a `Focus` around it takes a hardware keyboard's keys while typing.
- Use `DateFormat.Hm` / `DateFormat.jm` for labels and announcements so 12 / 24 h follows the locale.
- Replace every `showTimePicker(...)` call: `add_edit_quest_sheet.dart` and the two *Edit time* actions in `journal_page.dart`.
