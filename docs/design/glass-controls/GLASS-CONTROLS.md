# Glass controls: implementation spec

Prototype: `glass-controls.html`, one self-contained file that works offline. It shows the Journal, Kept memory, Profile and Note editor at 390 × 844 and 375 × 667, with switches for EN/RU, pressed states, Reduce Transparency, larger text, the Film button state and pinned vs scrolling top bar. A component sheet sits under the phones. The material is the `--g-*` custom properties at the top of its CSS; the components are `.gib`, `.gtb`, `.topbar` and `.bottombar`.

Where this document and the prototype disagree, **the prototype is correct**.

URL options reproduce any frame:
- `?screen=journal|kept|profile|note`
- `&lang=en|ru`, `&pressed=1`, `&rt=1` (Reduce Transparency), `&type=1` (one Dynamic Type size larger)
- `&film=film|preview|again|making`, `&pin=0` (top bar scrolls away)
- `&scroll=top|bright|brighttop|night|end` (Kept memory: `top|scrolled`), `&focus=1`, `&empty=1` (empty note)
- `&frame=big|small|both`, `&capture=1` (one bare phone), `&capture=1&comp=1` (component sheet only)

## Files

| File | What it is |
|---|---|
| `glass-controls.html` | The interactive prototype |
| `GLASS-CONTROLS.md` | This spec |
| `png/screen-*.png` | Each screen at 390 × 844 (@2x), normal and pressed, over bright sky, night photos and navy, plus Reduce Transparency, Russian and larger text |
| `png/se-*.png` | The same checks at 375 × 667 |
| `png/component-*.png` | Every component over bright sky, sunlit stone, a night photo and plain navy, plus the fallback and the paper surface. Normal, pressed and disabled sit side by side. `-ru` versions too. |

The journal and Kept memory photos and notes in the prototype are crops and text from your screenshots, used as test content only.

---

## 0. Decisions

| Question | Decision | Why |
|---|---|---|
| Arrow or chevron for Back | **Keep the arrow** (← with a long stem) | It's already Storyni's, it reads better at 20 pt on glass, and it doesn't imitate the system chevron |
| Label colour on glass | **Cream**, not amber | Over a white sky, amber text on glass reaches only 3.2:1; cream reaches 7:1 (§2). Amber stays where it passes: icons (3:1 rule), the primary tint, and the solid Film button. |
| Photo / Note labels in the bottom bar | **Cream labels, amber icons** | Today both are amber. Same contrast reason. The icons keep the warm accent. |
| Primary text button | **Amber-tinted glass + cream label** | Solid amber would compete with the Film button. An amber label fails contrast over bright photos. |
| Film button | **Solid amber**, with a glass-style sheen | It must stay the one main action over any photo. "Making…" is the exception (§6.3). |
| Top bar on scroll | **Pinned.** The buttons stay as separate glass circles and capsules. A dark **fade** (no blur) grows behind the status bar and title once content scrolls under. | When the bar scrolls away, the status bar lands on photos and chips and becomes unreadable (see `screen-journal-top-bar-scrolls-away.png`). A full glass slab across the top would double the blur area. The fade costs almost nothing and keeps the status bar, title and buttons readable. |
| Where blur is used | **Only on the controls**: 2 top-bar buttons + the bottom bar per screen | Performance (§10) |
| Note editor on its cream paper sheet | **Same components, paper surface**: same sizes, radius and pressed behaviour, but an ink tint instead of navy glass, and no blur (the sheet is opaque) | Navy glass on cream would look pasted on. Today's labels also fail on paper: Done is 3.5:1 and the amber focus border 2:1 (§8.2). |
| Kept memory hero | **Glass buttons straight over the photo**, a light scrim behind the status bar, and the dark fade + memory title only once the hero has scrolled away | The photo is the point of the page, so the top stays clear until it's gone (§8.1) |
| "Play the film" icon | **Draw the play triangle as a vector**, like the Film button | Today it renders as the blue ▶️ emoji |

---

## 1. Material: Storyni glass

Every glass control is built from the same layers, back to front:

| Layer | Value |
|---|---|
| Backdrop filter | Blur σ **20 pt**, then saturate **150 %**, then brightness **55 %** |
| Tint | `#0E1030` at **60 %** |
| Sheen | Vertical gradient: white 10 % at 0 % → white 3 % at 45 % → white 0 % at 100 % |
| Rim | 1 pt border, white **16 %** |
| Top highlight | Inner line along the top, 1 pt, white **22 %** |
| Warm edge | Inner line along the bottom, 1 pt, `#F29520` at **14 %** |
| Shadow | `0 8 24` `#030412` at 40 % + `0 1 2` `#030412` at 35 % |

**Why it's this dark.** The brightness step darkens whatever is behind before tinting, so a white sky never turns the glass pale. That's what keeps cream text at 7:1 even over white (§2). Over navy content the glass looks like slightly lighter navy with a lit edge.

**Variants**

| Token | Value | Used for |
|---|---|---|
| `glass.pressed` | Tint 68 %, plus a white 8 % layer above the sheen; shadow `0 4 12` at 35 % | Any pressed glass control |
| `glass.amber` | Tint 60 % + `#F29520` **26 %** layer, rim `#F29520` 50 % | Primary text button |
| `glass.amber.pressed` | Amber layer **36 %**, plus white 8 % | Pressed primary |
| `glass.fallback` | No backdrop filter; fill `#171A3E` at **94 %**, same sheen, rim, highlights and shadow | Reduce Transparency, Low Power Mode, older phones (§9) |

**Flutter recipe**
```dart
// One glass surface. Draw the shadow outside the clip (it would be clipped away).
DecoratedBox(
  decoration: BoxDecoration(borderRadius: r, boxShadow: glassShadows),
  child: ClipRRect(
    borderRadius: r,
    child: BackdropFilter(
      filter: ImageFilter.compose(
        outer: const ColorFilter.matrix(<double>[
          0.7664, -0.1966, -0.0198, 0, 0,
         -0.0586,  0.6284, -0.0198, 0, 0,
         -0.0586, -0.1966,  0.8052, 0, 0,
          0,       0,       0,      1, 0,
        ]), // saturate 1.5 × brightness 0.55
        inner: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0x990E1030), // tint 60 %
          gradient: sheen,
          border: Border.all(color: const Color(0x29FFFFFF)), // rim 16 %
          borderRadius: r,
        ),
        child: child, // add the 1 pt top highlight and warm bottom edge as inner lines
      ),
    ),
  ),
);
```
The CSS `blur()` value is a standard deviation, the same unit as Flutter's `sigma`, so σ 20 carries over as-is.

---

## 2. Contrast (worst case: pure white behind the glass)

| Pair | Ratio | Needs |
|---|---|---|
| Cream `#FBFAF6` label on glass | 7.0 : 1 | 4.5 (text) ✓ |
| Secondary label `#E6E4EE` on glass | 5.8 : 1 | 4.5 ✓ |
| Amber `#F29520` icon on glass | 3.2 : 1 | 3.0 (icon) ✓ |
| Cream label on amber glass (primary) | 5.2 : 1 | 4.5 ✓ |
| Navy `#0C0F27` label on solid amber (Film) | 8.2 : 1 | 4.5 ✓ |
| Cream on the fallback tint | 10 : 1 | ✓ |
| *For comparison:* amber text on glass | 3.2 : 1 | 4.5 ✗, which is why labels are cream |

These figures include the sheen at its brightest (top edge). Over navy or night photos every ratio is higher.

---

## 3. Colours, type, sizes

| Token | Value |
|---|---|
| amber | `#F29520` |
| amberPressed | `#D9821A` |
| cream | `#FBFAF6` (primary label, icons on glass) |
| cream2 | `#E6E4EE` (secondary label) |
| titleCream | `#FBFAF6` at 72 % (top-bar title) |
| navy (on amber) | `#0C0F27` |
| background | `#14123A` → `#0B0D24` |

| Text | Font |
|---|---|
| Top-bar title | JetBrains Mono 500, 11 pt, tracking 0.2 em, uppercase |
| Text button | Roboto 15 pt: 600 for primary, 500 for secondary |
| Bottom-bar labels | Roboto 600, 11.5 pt |
| Film label | Roboto 600, 16 pt |

**Radii:** always fully round for this system: height ÷ 2 (22 for 44, 28 for 56, 36 for 72).

**Motion**
- Press down: 120 ms ease-out to the pressed look and scale.
- Release: 200 ms ease-out back.
- Scroll fade: 200 ms.
- With Reduce Motion on: no scale change; the colour change alone is enough.

---

## 4. `GlassIconButton`

| Property | Value |
|---|---|
| Size | 44 × 44 pt (the visual size equals the tap target) |
| Shape | Circle (radius 22) |
| Material | Storyni glass (§1) |
| Icon | 20 × 20 pt, cream, 2 pt stroke, round caps |
| Pressed | `glass.pressed`, scale 0.94 |
| Disabled | Icon at 38 %, shadow removed, not tappable |

**Icons** (24 × 24 viewBox)

| Icon | Path |
|---|---|
| Back | `M19 12H5.5 M11 6l-6 6 6 6` |
| More ⋯ | Three filled circles, r 1.7, at x 5.5 / 12 / 18.5, y 12 |
| Close × | `M6.5 6.5l11 11 M17.5 6.5l-11 11` |
| Share | `M12 3.5v11 M7.5 8 12 3.5 16.5 8` plus tray `M5.5 12.5v6a1.5 1.5 0 0 0 1.5 1.5h10a1.5 1.5 0 0 0 1.5-1.5v-6` |

Every icon button has an accessibility label: Back / More / Close / Share, or Назад / Ещё / Закрыть / Поделиться.

---

## 5. `GlassTextButton`

| Property | Value |
|---|---|
| Height | 44 pt, radius 22 |
| Padding | 0 × 18 pt; minimum width 64 pt; width hugs the label |
| Label | No wrap, no truncation |
| Primary (Done, Save, Edit) | `glass.amber`, label cream, Roboto 600 15 |
| Secondary (Cancel) | Storyni glass, label `#E6E4EE`, Roboto 500 15 |
| Pressed | `glass.pressed` or `glass.amber.pressed`, scale 0.94 |
| Disabled | Material unchanged, label at 38 %, no shadow. Example: Done while the note is empty. |
| Sizes | **Regular** 44 (top bar). **Large** 56, radius 28, padding 0 22 (Slideshow on Kept memory). **Small** 36 visual / 44 tap area, padding 0 14, mono 13 (language pill in the note editor). |
| Surfaces | **Glass** (default, over photos and navy) or **paper** (on the note editor's cream sheet, §8.2). Same geometry and states. |

---

## 6. `GlassBottomBar` (Journal)

### 6.1 Bar

| Property | Value |
|---|---|
| Size | Height 72, radius 36, padding 8, gap 4 between items |
| Width | Hugs its content, max = screen width − 32, centred |
| Position | bottom = max(safe area bottom − 8, 16). That's 26 pt on Face ID iPhones and 16 on iPhone SE. |
| Material | Storyni glass, with a bigger shadow: `0 14 40` `#030412` at 50 % + `0 1 2` at 35 % |
| Content | Give the scroll view bottom padding of 72 + bottom inset + 24, so the last photo can scroll clear of the bar |

### 6.2 Photo and Note items

| Property | Value |
|---|---|
| Size | 72 × 56, radius 28, no fill at rest |
| Icon | 24 pt, amber, 1.9 pt stroke |
| Label | Roboto 600 11.5, cream; 3 pt gap from the icon |
| Pressed | White 10 % fill, scale 0.95 |
| Compact | If the bar would be wider than the maximum (long Film label + larger text + small phone), Photo and Note shrink to 56 wide and show **icons only**. Their accessibility labels stay. |

### 6.3 Film button

| Property | Value |
|---|---|
| Size | Height 56, radius 28, padding 0 22 0 18, gap 8, width hugs content |
| Fill | `#F29520`, with a sheen of white 22 % → 0 % at 50 % height |
| Edges | Inner top line white 40 %; inner bottom line `rgba(120,60,0,.25)` |
| Shadow | `0 6 18` `#F29520` at 30 % |
| Label | Roboto 600 16, navy `#0C0F27`; icon 15 pt |
| Pressed | Fill `#D9821A`, sheen 14 %, scale 0.96, shadow `0 3 10` at 25 % |

| State | Icon | EN | RU |
|---|---|---|---|
| Film | ▶ (filled triangle) | Film | Фильм |
| Preview | ▶ | Preview | Превью |
| Watch again | ↻ (replay) | Watch again | Смотреть снова |
| Making… | Inline balloon 22 × 28 (from BALLOON-LOADING), bobbing 1.2 pt every 3.6 s | Making… | Собираем… |

**Making… looks different on purpose.** It's Storyni glass with a 1.5 pt amber rim at 60 % and a cream label, instead of solid amber: an amber balloon can't be seen on an amber pill. It's still tappable and reopens the build screen.

---

## 7. `GlassTopBar`

### 7.1 Layout (identical on every screen)

| Property | Value |
|---|---|
| Row | Top = safe area top + **6**; height 44; left and right insets **16** |
| Left / right | One `GlassIconButton` or `GlassTextButton` each |
| Title | Centred on the **screen**, not between the buttons. JetBrains Mono 11, 0.2 em tracking, cream 72 %. |
| Title width | Max = W − 2 × (16 + widest side button + 8). If it doesn't fit, it ellipsizes; below 40 pt it hides. |

| Device | Safe area top | Row top |
|---|---|---|
| iPhone with Dynamic Island | 59 | 65 |
| iPhone with notch (390 × 844) | 47 | 53 |
| iPhone SE | 20 | 26 |

This fixes today's drift: Profile's back button sat lower and further in than Journal's.

### 7.2 Pinned, with the scroll-edge fade

- **Fade area:** full width, from y 0 to safe area top + 6 + 44 + 28. It sits behind the top-bar buttons and above the content.
- **Gradient:** `#0B0D24` at 97 % at 0 % height → 94 % at 78 % (just below the buttons) → 0 % at 100 %. **No blur.**
- **Opacity:** clamp(scrollOffset / 24, 0, 1), animated 200 ms. At the top of a page it's invisible, so nothing changes from today until you scroll.

### 7.3 Which screens use what

| Screen | Left | Title | Right |
|---|---|---|---|
| Journal | Back | JOURNAL / ЖУРНАЛ | More ⋯ |
| Profile | Back | PROFILE / ПРОФИЛЬ | **Edit** / **Изменить** (primary) |
| Kept memory | Back | None over the hero; the memory name in caps once the hero has scrolled away | More ⋯ |
| Note / caption editor (on paper) | **Cancel** / **Отмена** (secondary, paper) | None: the memory name is the heading under the buttons | **Done** / **Готово** (primary, paper; disabled while the text is empty) |
| Modal sheets, film player | Close × (icon button) | — | Share (icon button), where it applies |

---

## 8. Screens with their own surface

### 8.1 Kept memory (photo hero)

| Part | Spec |
|---|---|
| Hero | Full width, height 0.46 × screen height, photo `cover`, focus 50 % / 30 % |
| Top scrim | 140 pt, `#07091A` 45 % → 0 %. It keeps the status bar and buttons legible over bright sky; it isn't the scroll fade. |
| Bottom scrim | Bottom 62 % of the hero: transparent → `#0B0D24` 75 % at 55 % → `#0B0E27` |
| Text | 22 pt side inset, 18 from the bottom, 8 gap. Kicker mono 10, 0.18 em, `#F2A65A`; title Fraunces 40/1.05; meta mono 10.5, 0.16 em, `#AEACB7`. |
| Top bar | Pinned. Back and More are standard `GlassIconButton`s at the standard position (§7.1); no title over the hero. |
| Scroll fade and title | Both stay hidden until the hero has scrolled up to the top bar: `past = scrollOffset − (heroHeight − safeTop − 80)`. Fade opacity = clamp(past / 24); title opacity = clamp((past − 20) / 30). The title is the memory name in caps, in the standard top-bar title style. |
| Play the film | Height 56, radius 28, flexible width, solid amber with the Film button's sheen, edges and pressed state (§6.3). **Vector** play icon 15 pt, label Roboto 600 16 navy, duration mono 11 at 70 %. |
| Slideshow | `GlassTextButton`, secondary, **large**: height 56, radius 28, padding 0 22 (it replaces today's outlined button) |

### 8.2 Note / caption editor (paper sheet)

**Sheet**
- Top = safe area top + 9. Left edge flush with the screen; right inset 10, with two page edges peeking out (`#E2DCCB`, `#D6CFBC`).
- Radius 28 on the right corners. Paper `#F1EDE1`, ruled every 28 pt at ink 7 %. A 26 pt spine shade on the left: ink 14 % → 0.
- Height = screen − keyboard − top − 22.

**Top-bar row (on the sheet)**
- Row top = sheet top + 12, insets **20** from the sheet's edges, so the buttons line up with the heading and the card. This is the one deliberate difference from §7.1: the row belongs to the sheet, not the screen.
- Cancel and Done are the **paper surface** of `GlassTextButton`:

| Variant | Fill | Rim | Label | Contrast |
|---|---|---|---|---|
| Paper, secondary | White 55 % → 0 sheen over ink `#1F1C31` at 5 % | Ink 14 % | `#4A4762` | 6.9 : 1 |
| Paper, primary | Amber 16 % with the same sheen at 45 % | `#D9821A` at 55 % | `#7A4004` | 6.3 : 1 |
| Paper, pressed | Ink 10 % (primary: amber 26 %), scale 0.94 | — | — | — |
| Paper, disabled | Primary: amber 8 %, rim 25 % | — | Label at 38 % | — |
| Paper icon button (Aa) | Same as paper secondary, 44 × 44 circle | — | Ink `#1F1C31` | — |

Both variants also have an inner top highlight (white 70 %) and a shadow of `0 1 2` ink 10 %. For comparison, today's labels: Cancel grey is 4.4:1 and Done amber-brown is 3.5:1.

**Heading:** the memory name, Fraunces 32/1.15, ink `#1F1C31`, 8 pt under the row, inset 24.

**Writing card.** This is the only border.
- Inset 20 from the sheet edges, radius 20, fill `#F6F3EA`. At rest: 1 pt border, ink 16 %.
- **Focused:** 1.5 pt `#C46F0E` (3.2 : 1 on paper; today's `#F29520` is only 2.0 : 1) plus an outer ring 3 pt amber at 16 %.
- **Text field:** no border, no fill, no outline of its own. In Flutter use `InputDecoration.collapsed`, or `border: InputBorder.none`. The inner padding is 12 / 16, so the caret no longer touches the card's edge, as it does today.
- **Text:** Fraunces italic 20 / **28**, ink; caret `#C46F0E`; placeholder `#77748A` (3.9 : 1).
- **Ruled lines inside the card** follow the text: one every 28 pt (it scales with Dynamic Type), starting 7 pt down, ink 9 %, scrolling with the text. The sheet's own lines run behind the card and never through it.

**Tool row**
- Bottom of the sheet: 150 pt tall (118 on SE), fill `#EAE5D8`, top line ink 10 %.
- **Aa:** paper icon button.
- **Mic:** 60 pt circle, gradient `#E8963A` → `#EC6E7C`, ink icon, label "Tap to talk" Roboto 500 13 `#4A4762`.
- **Language pill:** paper text button, **small** (36 pt visual with a 44 pt tap area), mono 13 "EN ▾". Under it, the word count in mono 10, `#5A5770`.

## 9. Reduce Transparency and the fallback

| Use the fallback when | How to detect |
|---|---|
| Reduce Transparency is on | iOS `UIAccessibility.isReduceTransparencyEnabled`, plus its change notification (a small platform channel; Flutter's `MediaQuery` doesn't expose it) |
| Low Power Mode is on | `ProcessInfo.isLowPowerModeEnabled` (recommendation) |
| Older phones | Below an A13 chip, i.e. older than iPhone 11. Recommendation: confirm on a real device with the raster thread under 8 ms while scrolling the journal. |

The fallback (`glass.fallback`, §1) drops only the backdrop filter. The tint becomes `#171A3E` at 94 %; the sheen, rim, highlights, shadows, sizes and labels all stay. The scroll-edge fade is unchanged (it never blurs). See `screen-journal-reduce-transparency*.png` and `component-*-rt.png`.

---

## 10. Performance

- **Blur only on the few controls:** at most 2 top-bar buttons + 1 bottom bar per screen. Never blur the scroll-edge fade, cards or photo tiles.
- **Share one backdrop.** On Flutter versions that have `BackdropGroup` / `BackdropFilter.grouped`, wrap the top-bar buttons and the bottom bar in one group so they share a single backdrop read.
- **Keep each `BackdropFilter` tightly clipped** to its control's rounded rect.
- **Photos under the bars** should be decoded at display size (`cacheWidth`), so the blur samples small images.

---

## 11. Dynamic Type and small screens

- **Labels scale with text size.** The prototype's "Larger text" multiplies them by 1.15: one step up.
- **Button heights stay at 44 / 56 / 72.** Labels fit inside because the bars hug their content.
- **Overflow order** at larger sizes or on narrow screens:
  1. The bottom bar goes compact (§6.2).
  2. The top-bar title ellipsizes, then hides.
  3. Text buttons never truncate.
- **Checked:** iPhone SE, Russian, larger text, "Смотреть снова". It fits without compacting (`se-journal-ru-larger-text.png`).

---

## 12. Strings

| Key | EN | RU |
|---|---|---|
| journal_title | JOURNAL | ЖУРНАЛ |
| profile_title | PROFILE | ПРОФИЛЬ |
| note_title | NOTE | ЗАМЕТКА |
| edit | Edit | Изменить |
| cancel | Cancel | Отмена |
| done | Done | Готово |
| save | Save | Сохранить |
| photo | Photo | Фото |
| note | Note | Заметка |
| film | Film | Фильм |
| film_preview | Preview | Превью |
| film_watch_again | Watch again | Смотреть снова |
| film_making | Making… | Собираем… |
| a11y_back / more / close / share | Back / More / Close / Share | Назад / Ещё / Закрыть / Поделиться |
| note_placeholder | Keep going: type, or tap the mic and just talk. | Продолжайте: печатайте или нажмите на микрофон и просто говорите. |
| note_tap_to_talk | Tap to talk | Нажмите и говорите |
| note_words | {n} W | {n} сл. |
| a11y_text_style | Text style | Стиль текста |
| kept_kicker | KEPT FOREVER · {dates} | СОХРАНЕНО НАВСЕГДА · {dates} |
| kept_play | Play the film | Смотреть фильм |
| kept_slideshow | Slideshow | Слайд-шоу |
| kept_added_later | ADDED LATER | ДОБАВЛЕНО ПОЗЖЕ |

The RU for Preview, Watch again and the note and Kept memory strings is my suggestion; check it against your existing translations. The rest of the journal and profile copy in the prototype is mock content.

---

## 13. Test matrix

| Case | Expected |
|---|---|
| Journal at the top | No fade; glass buttons over the navy header |
| Scroll 24 pt | Fade fully in; status bar and title readable over photos |
| Bright sky under the bottom bar | Photo/Note labels and icons readable; Film unchanged |
| Night photo under the bottom bar | Same |
| End of page | Bar over plain navy; last row fully visible above it |
| Press each control | Scale and tint change in 120 ms; release in 200 ms |
| Reduce Transparency on | No blur anywhere; solid tint; nothing else moves |
| Film button: Preview / Watch again / Making… | Width adapts; bar stays centred; Making… is glass with an amber rim |
| RU + larger text on iPhone SE | Everything fits; the bar compacts only if needed |
| Note editor (paper) | One border; dark amber when focused; caret inset from the edge; lines under each text line; Done disabled while empty |
| Kept memory at the top | Glass buttons over the photo, status bar legible; no fade, no title |
| Kept memory scrolled past the hero | Fade and the memory title appear in the top bar |
| Play the film | Vector play icon, not the ▶️ emoji |
| Profile vs Journal vs Kept memory | Back button in exactly the same place |
| VoiceOver | Icon buttons announce their labels; compact Photo/Note still announce theirs |
