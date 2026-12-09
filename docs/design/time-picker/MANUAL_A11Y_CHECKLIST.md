# Time picker — manual accessibility checklist (#515)

Automated tests cover labels, order, hit targets (≥ 44 pt), contrast
(computed from the theme colours), text size ×1.35 in English and Russian,
and reduce motion. These need a real phone. Run each on **iPhone
(VoiceOver)** and **Android (TalkBack)**, in English and Russian.

Open the picker from: a quest's Time field (Plan → add a quest), a note's
**Edit time** and a photo's **Edit time** (Journal, long-press).

## Screen reader
- [ ] The sheet announces its title ("Quest time" / "Note time" / "Photo time") when it opens, and focus lands inside it, not on the page behind.
- [ ] Swipe order: Cancel → Done → item title → "One minute earlier" → "Hours, 21. Double-tap to type." → "Minutes, 40…" → "One minute later" → dial → Quick picks → No time (quests only).
- [ ] Double-tap on Hours / Minutes opens the number pad over the dial (#537); each key reads its digit, "Delete a digit" and "Close the number pad"; Done commits what's typed.
- [ ] Dial: swipe up / down (VoiceOver) or volume-style increase / decrease (TalkBack) moves ±5 min; the value reads like "21:40, night".
- [ ] After a **− / +** press or hold, a quick pick, the No time switch, typing, or releasing a dial drag, the new time is announced **once** — not on every step of a hold or drag.
- [ ] A typing error (hours 25) is announced ("Hours go up to 23") and the value clamps.
- [ ] No time: reads as a switch with on / off; announces "No time. This item stays untimed."; ± are disabled while on.
- [ ] The sky art (sun, moon, balloon, stars) is skipped by the reader.
- [ ] Cancel and a scrim tap close the sheet with no change; focus returns to the control that opened it.

## Reduce motion (iOS: Settings → Accessibility → Motion; Android: Remove animations)
- [ ] The sheet fades in; it doesn't slide.
- [ ] Stars don't twinkle, the balloon doesn't bob.
- [ ] Quick picks jump (no glide); the sky colour changes without a fade.
- [ ] A bad hour doesn't shake; the coral message still shows.

## Text size and display
- [ ] Largest regular text size (iOS XXXL / Android 200 %): header, big time, quick picks, No time row all fit; Done and Cancel stay reachable; nothing is cut or overlapping, in both languages.
- [ ] iPhone SE-size screen: the whole sheet is visible with no scroll needed to reach Done.
- [ ] Bold text / high contrast on: labels stay readable over the sky.
- [ ] Dark and bright rooms: the dial's time, period label and quick pick times are readable (contrast checked in code; confirm by eye).

## Switch / keyboard (optional, if you have a keyboard)
- [ ] Tab reaches every control; arrows move the dial ±5 min, Page Up / Down ±1 h, Home / End 00:00 / 23:55; Enter on a focused control activates it.
