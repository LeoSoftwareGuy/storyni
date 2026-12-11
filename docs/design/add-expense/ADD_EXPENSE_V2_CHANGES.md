# Add expense v2: what changed from v1

v2 is a calmer version of the sheet. An expense is now just **price, name, category and day**; the memory stays as a small switcher. Rebuild only what is listed here. Anything not mentioned stays as in `ADD_EXPENSE_SPEC.md` (v1).

- Prototype: `Add Expense v2.dc.html` (logic in `add-expense-v2.jsx`). The left panel has every state, plus an iPhone 15 Pro / iPhone SE size switch.
- The v1 page (`Add Expense.dc.html`) is kept for comparison.

---

## Removed

| v1 | v2 |
|---|---|
| Running total ("SPENT € 176.40") next to the memory chip | **Removed.** The total appears only in the save toast. |
| Suggestion chips from earlier expenses (and their query) | **Removed**, including "tap fills the description and category". |
| Coin flight + total pulse/count-up + clink sound | **Removed.** Replaced by the light save described below. |
| "€ 24.5**0**" faint placeholder decimals | **Removed.** The price shows exactly what was typed (`€ 8`, `€ 8.5`). Empty shows a faint `0`. |
| Filled key boxes on the keypad | **Removed.** The keys have no background (see Keypad). |
| Category tiles (4 + 3 grid, 58 px tall, icon + label each) | **Replaced** by one row of icon buttons (see Category). |
| Trash icon in the header (edit) | **Removed.** Delete is a text button next to Save. |
| "Save & add another" as a large ghost button | **Replaced** by a small text button under Save. |
| `NEW EXPENSE · 2 ADDED` header counter | **Removed.** Each "add another" shows the same toast as Save, inside the sheet. |

## Changed

### Header
- Grid `64 · 1fr · 64`, 44 tall: **Cancel** on the left (Roboto 500 14, textSecondary), the **memory switcher** in the centre, and nothing on the right.
- The switcher is borderless, with no chip background: a 22 × 22 cover (r6), the name (Roboto 500 14, cream, ellipsised), and a ▼ (9 px, textFaint). Its hit area is at least 44 tall.
- **Edit mode:** a mono `EDIT EXPENSE` label (9.5 px) sits above the switcher, and the switcher shrinks to 32 tall.
- The memory switcher panel itself is unchanged, except that rows no longer show totals (only cover, name, `NOW` badge and dates).

### Price (the hero)
- Centred: `€` in Fraunces 32 (28 on SE) primaryLight, the value in Fraunces 62 (54 on SE), and a 2 px blinking primary caret.
- Error: the € and value turn coral, a 320 ms shake plays, and "Enter an amount above € 0" (11.5, coral) appears in a fixed 16 px line, so nothing shifts.

### Name
- One quiet line, not a field box: 44 tall, centred text Roboto 400 16, placeholder "What was it? (optional)", a 1 px bottom rule in `border` (primary @ .55 while focused).
- **Focus brings up the phone keyboard, which replaces our keypad.** The keypad and Save area unmount while the keyboard is up. Keyboard Done/Return, or a tap on the price, dismisses the keyboard and brings the keypad back.

### Category
- **All 7 in one row**: Food, Drinks, Transport, Accommodation, Activities, Shopping, Other.
- Buttons are 44 × 44, r14, `space-between` across the content width; the icon is 20 px.
- Unselected: no background, opacity .7.
- Selected: category colour @ .18 fill, a 1.5 px inset ring in that colour, opacity 1, icon 22 px.
- **Only the selected one shows its name**: Roboto 500 11 in the category colour, 3 px under its button. It is centred on the button but clamped inside the row (so "Accommodation" never clips), and slides 160 ms when the selection changes.
- The last-used category is preselected, as in v1.

### Day
- One row of compact chips, 36 tall, padding 0 11, r10, Roboto 500 12, `Day 3 · Tue`.
- Unselected: transparent with a 1 px `border`. Selected: primary @ .16 fill and a primary @ .55 border.
- The row bleeds to the sheet edges and scrolls sideways. **The selected chip is always kept centred in view**: on open, on memory switch, and on tap, it scrolls smoothly; with reduce motion, it jumps.
- **Default day rule (changed):**
  - today, if it is inside the memory;
  - the **first day** if the memory is ahead (v1 used the last day);
  - the last day if the memory is behind.

### Keypad
- Digits 1–9, `.`, 0, ⌫. There are **no filled boxes**: transparent keys, r12, with only a pressed state (cream @ .08).
- Keys are 52 tall (44 on SE) with a 2 px row gap, so they are lighter and shorter than v1 (48 + 6 gap with fills). Digits are Fraunces 26; ⌫ is a 24 × 20 outline icon in textSecondary.
- Holding ⌫ for 450 ms still clears.
- Amount rules are unchanged: > 0, ≤ 2 decimals, ≤ 5 integer digits.

### Save area
- **Save**: full width, 50 tall, r14, primary, `#0C0F27` 600 15.
- **Save & add another**: a small text button under it (Roboto 500 13, textSecondary, 36 tall). New expense only.
- **Edit**: a small coral **Delete** text button (600 14, 50 tall) to the left of **Save changes**. There is no "add another".
- **Delete confirm**: the same inline bar as v1, now 50 tall: "Delete **Pad thai**?" · Keep · **Delete** (coral fill).
- **After delete (new):** the sheet closes and an **Undo snackbar** shows on the Expenses screen for 4 s: "Pad thai deleted · Undo". Undo restores the row. **Implemented as a real delete with an in-memory Undo** (the row is re-inserted with its original id), not a soft delete — no `deleted_at` column.

### On save (lighter reward)
1. Medium haptic at once.
2. The price **drops away**: translateY 28, scale .92, fade, 260 ms `Cubic(.5, 0, .75, 0)`.
3. Then, depending on the button:
   - **Save**: the sheet slides out (240 ms). On the Expenses screen, a toast reads **"✓ Added to Thailand escape · total €126.88"** for 2.6 s, and the new row flashes once (1.4 s).
   - **Save & add another**: the sheet stays. Price and name clear; category, day and memory stay. The same toast shows at the top of the sheet for 2.4 s.
4. Total format: `€` with no space, 2 decimals only when there are cents (`€126.88`, `€8`).

**Reduce motion:** no drop and no slide. The price and sheet fade out (200 ms) and the toast fades in. Haptics are unchanged.

### Sheet
- Top inset: 54 on large phones, 28 on SE (status bar + 8). It runs to the bottom edge, so it **fully covers the bottom navigation bar and FAB**.
- The sheet has r24 top corners, 22 px side padding (18 on SE), and a 36 × 4 grabber. The scrim has no blur.
- **No scrolling:** every element fits on a 375 × 667 screen. Vertical slack goes into two flexible spacers: one above the price and one above the keypad. Minimums are 8 / 6 on SE and 16 / 14 on large phones.

| Zone | iPhone 15 Pro (874) | iPhone SE (667) |
|---|---|---|
| Header | 44 | 44 |
| Price + error line | 76 + 16 | 64 + 16 |
| Name | 44 (+8) | 44 (+4) |
| Category + label | 62 (+16) | 62 (+10) |
| Day row | 36 (+8) | 36 (+4) |
| Keypad (4 rows) | 4 × 52 + 6 | 4 × 44 + 6 |
| Save + add another | 50 + 36 (+10 / 26) | 50 + 36 (+6 / 8) |

## Unchanged from v1
- Palette, fonts and category colours/icons (`expense-art/`).
- Amount rules, hold-⌫-to-clear, and hardware keyboard input on desktop/iPad.
- Last-used category preselected; memory switcher list and behaviour (the day resets to the new memory's default).
- Validation (amount must be > 0) and the error haptic.
- Accessibility:
  - Price: label "Amount, € 8. Use the keypad", plus an `onSetText` semantics action.
  - Keys are labelled; category and day are radio groups; the switcher has `expanded` state.
  - Delete confirm is an `alertdialog`; a polite live region carries the summary and the toast.
  - Every target is at least 44 pt.

## Flutter notes for the delta
- Delete `suggestions_query.dart`, `coin_flight.dart` and the total widget from `expense_sheet.dart`.
- `category_grid.dart` becomes `category_row.dart`: a `Row(mainAxisAlignment: spaceBetween)` of 7 `IconButton.filledTonal`-style 44 × 44 buttons. Put a `Stack` with an `AnimatedPositioned` label under it, and clamp its x to `[w/2, rowWidth − w/2]` using `TextPainter` for the width.
- Day row: a `ListView.separated(scrollDirection: horizontal)` with a `ScrollController`. After layout, `animateTo` the selected chip's centre (`Scrollable.ensureVisible(alignment: .5)`).
- Keyboard swap: `Focus(onFocusChange:)` on the name field toggles `showKeypad`. Wrap the keypad + Save area in `Offstage`/`AnimatedSwitcher`. The sheet body is a `Column` with two `Spacer(flex: 1)`s and no `SingleChildScrollView`.
- Save toast and Undo: `ScaffoldMessenger.showSnackBar` on the Expenses route after `Navigator.pop(result)`. The in-sheet toast for "add another" is an `OverlayEntry` inside the sheet.
- Default day: `today < start ? start : today > end ? end : today`.
