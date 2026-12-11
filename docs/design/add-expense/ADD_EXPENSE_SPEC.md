> **Superseded by v2** — see [`ADD_EXPENSE_V2_CHANGES.md`](ADD_EXPENSE_V2_CHANGES.md).
> v2 removes the running total, suggestion chips and coin save, and replaces
> the category grid and layout. Anything v2 does not mention still follows
> this v1 spec. The v2 prototype (`Add Expense v2.dc.html`) was not in the
> repo handoff and is not copied here.
>
> Deviation from v2's text: delete stays a **real delete with an in-memory
> Undo** (as in `docs/data-model.md`), not a `deleted_at` soft delete.

# Add expense: quick at the till

This redesigns the **New expense** sheet so that adding an expense takes an amount and one tap, and edits and deletes use the same sheet.

- Prototype: `Add Expense.dc.html` (logic in `add-expense.jsx`). The left panel jumps to every state: empty, typing, category picked, suggestion used, switching memory, editing, delete confirm, the save animation and amount 0. Toggles cover reduce motion and the coin sound. Your computer keyboard also types into the amount.
- Artwork: `expense-art/` (7 category icons + `coin.svg`).
- Look: same tokens as Create memory (background `#0C0F27`, surface `#131736`, primary `#F29520`, primary light `#F2A65A`, coral `#FF6D79`, purple `#8962C5`, cream `#FBFAF6`). Fraunces for the amount and titles, Roboto for UI, JetBrains Mono for labels. Currency is **EUR only** for now.

---

## 1. Fields and defaults

| Field | Required | Default |
|---|---|---|
| Amount | **yes, > 0**, ≤ 99 999.99, at most 2 decimals | empty |
| Category | yes (always set) | the **last-used** category (Food on first use) |
| Description | no | empty |
| Memory | yes (always set) | the memory the sheet was opened from. From Home's FAB, it is the memory **happening now**, else the most recent one. |
| Day | yes (always set) | **today** if it falls inside the memory's dates, else the memory's **last day** |

Categories (7, as today): **Food, Drinks, Transport, Accommodation, Activities, Shopping, Other**.

## 2. Layout

The sheet is phone-height, starting at top 46, with r26 top corners, `surface`, a grabber and the same scrim as the Edit dates sheet. Content padding is 22. From top to bottom:

| Zone | Spec |
|---|---|
| Header (34) | **Cancel** · mono `NEW EXPENSE` (after a "Save & add another": `NEW EXPENSE · 2 ADDED`) or `EDIT EXPENSE` · on the right, a coral trash icon (34 px; edit only). |
| Memory + total (44) | A memory chip (r14, min-height 44, max-width 220): 32 px cover (r9), name in Roboto 500 13, and a ▼ in primaryLight. On the right, a mono `SPENT` label over the running total in Fraunces 19. |
| Amount (66) | Centred: `€` in Fraunces 30, primaryLight. The value is Fraunces 56: cream when set, textFaint for `0.00`. A blinking 2 px primary caret follows the value. Decimals not yet typed show faint (`24.5` + a faint `0`). |
| Error line (16) | "Enter an amount above € 0" in coral, 11.5, assertive live region. |
| Description (44) | r14 field, placeholder "What was it? (optional)". |
| Suggestions | A horizontal row of chips (r999, 15 px category icon + label). They come from this memory's earlier expenses: unique descriptions, most recent first, up to 5. |
| Category | Mono `CATEGORY` label, then a 4-column grid with 7 gaps. Tiles are 58 tall, r14, with a 22 px icon over a Roboto 500 10.5 label. Selected: the category colour @ .18 fill and a 1.5 px border in that colour. |
| Day row | Chips `Day 4 · Wed` (r12). Today has a 4 px primaryLight dot. It opens scrolled to centre the selected day. |
| Keypad | 3 × 4 keys, 48 tall, 6 gaps, r14: digits in Fraunces 24, plus `.` and ⌫. It is hidden while the description field has the system keyboard. |
| Actions (52) | New: **Save & add another** (ghost) + **Save** (primary, flex). Edit: **Delete** (coral outline) + **Save changes**. Bottom inset 28. |

**Memory switcher**: a panel over the top of the sheet (r18, `#1A1F45`, shadow), titled "Add to which memory?". Each row shows a 42 px cover, the name, a `NOW` badge if the memory is happening, and its dates and total in mono. The current memory has a ✓. Picking one resets the day to that memory's default day and swaps the suggestions.

**Delete confirmation**: inline, replacing the action row. A coral @ .1 bar reads "Delete **Bintang ×2** · € 6.50?" with **Keep** (ghost) and **Delete** (coral fill). There is no system dialog.

### Category colours (icons and selected tiles)

| Food | Drinks | Transport | Accommodation | Activities | Shopping | Other |
|---|---|---|---|---|---|---|
| `#FF6D79` coral | `#B89AE8` purple tint | `#F2A65A` primary light | `#A98BE0` purple | `#F29520` primary | `#FF9AA3` coral tint | `#AEACB7` text secondary |

Every icon is ≥ 3:1 against `surface`.

## 3. Gestures and input rules

- **Keypad**: each digit appends. A leading `0` is replaced (`0` → `5`), but `0.` is kept. `.` is accepted once, and on an empty amount it gives `0.`. At most 5 integer digits and 2 decimals; extra presses are ignored with no haptic. ⌫ deletes one character, and **holding ⌫ for 450 ms clears** the amount.
- **Hardware keyboard / desktop**: 0–9, `.` or `,`, Backspace and Enter (= Save) work while the description isn't focused.
- **Category**: a single tap selects.
- **Suggestion**: a tap fills the description **and** its category, then highlights the chip and the field. Typing in the description clears the highlight.
- **Memory chip**: a tap opens or closes the switcher.
- **Scrim tap / Cancel / drag down**: closes without saving. If an amount was typed, a drag down asks first ("Discard this expense?"); a tap on Cancel is explicit and doesn't.
- Every hit target is at least 44 × 44 (keys 48, tiles 58, action buttons 52).

## 4. Save

1. **Validate**: if the amount is ≤ 0, the amount shakes (320 ms), turns coral, the error line appears and an error haptic fires. Nothing else changes.
2. **Write** the expense (optimistic insert into `expenses`, then sync).
3. **Coin motion**, about 1.15 s in total:

| t (ms) | What happens | Curve |
|---|---|---|
| 0–220 | The amount text shrinks (.82) and fades up 6 px. `coin.svg` (36 px) appears at the amount's centre at scale 1.1. A soft "clink" plays if system sounds are on. | ease-in |
| 0–540 | The coin arcs to a point 44 px above the total. X uses `Cubic(.35, .1, .3, 1)`. Y uses `Cubic(.3, −.55, .6, 1)`, so it lifts first and then flies. It spins 360° and scales to .8. | — |
| 560–740 | The coin **drops into the total** (`Cubic(.55, 0, 1, .45)`), shrinking to .35 and fading. Medium haptic. | — |
| 560–940 | The total pulses (1 → 1.16 → 1), turns primary, and counts up from the old to the new value (easeOutCubic). | `Cubic(.2, .8, .2, 1)` |

4. Then, depending on the button:
- **Save**: the sheet slides out (260 ms). On the Expenses screen, the new row flashes (primary @ .28 → surface over 1.4 s), and a toast reads "✓ Added to Long overdue Bali".
- **Save & add another**: the sheet stays open. Amount and description clear; category, day and memory stay. The header counts up (`· 2 ADDED`), a light haptic fires, and the keypad is ready for the next receipt.
- **Save changes** (edit): the same coin motion, using the **difference** for the total.

## 5. Haptics

| Moment | Flutter |
|---|---|
| Key press | `HapticFeedback.selectionClick()` |
| Hold ⌫ clears | `mediumImpact()` |
| Category, suggestion, day chip | `lightImpact()` |
| Memory switched | `mediumImpact()` |
| Amount 0 on Save | `HapticFeedback.heavyImpact()`, or on Android `REJECT` (API 30+) |
| Coin lands in the total | `mediumImpact()` |
| Deleted | `heavyImpact()` |

## 6. Motion summary

| Animation | Duration | Curve |
|---|---|---|
| Sheet in / out | 320 / 260 ms | `Cubic(.2, .8, .2, 1)` / `Cubic(.5, 0, .75, 0)` |
| Category tile pop | 220 ms | 1 → .93 → 1 |
| Error shake | 320 ms | — |
| Coin save | ≈ 1.15 s (table above) | — |
| Switcher in | 160 ms fade | linear |
| New row flash | 1.4 s | ease-out |
| Toast | 2.6 s | — |

Input is never blocked, except that the Save buttons are disabled while their own save is running, to avoid double inserts.

## 7. Reduce motion

- No coin and no pulse: the total **crossfades** to the new value, and the amount clears with a 200 ms fade.
- The sheet fades in and out instead of sliding.
- No tile pop or shake; the error colour and message stay.
- The row flash becomes a static highlight that clears after 1.4 s.
- Haptics are unchanged.

## 8. Accessibility

- The amount is announced via a live region, for example "€ 24.50, Food, Sunset dinner, Day 4, Wednesday 9 Dec, today". Errors use an assertive region.
- Keypad keys are labelled "1" … "9", "0", "Decimal point", and "Delete digit. Hold to clear". In Flutter, also add a custom semantics action "Clear amount" to ⌫ for screen-reader users who can't hold.
- Screen-reader users can also edit the amount as a text field: give the amount display `Semantics(textField: true)` with an `onSetText` handler that runs the same rules.
- Categories and days are radio groups; suggestion chips are toggle buttons ("Use Taxi to airport, Transport").
- The memory chip is labelled "Memory: Long overdue Bali. Change memory", with `expanded` state.
- The delete confirmation is an `alertdialog` that takes focus.
- Contrast: cream on `surface` is 16.7:1; the coral error text on `surface` is 6.4:1.

## 9. Flutter implementation notes

- `lib/features/expense/presentation/expense_sheet/`: `expense_sheet.dart`, `amount_display.dart`, `expense_keypad.dart`, `category_grid.dart`, `memory_switcher.dart`, `coin_flight.dart`.
- **State**: `ExpenseDraft {String amountText; String categoryId; String? description; String memoryId; DateTime day; String? editingId}` in a Riverpod `Notifier`. Store the amount as **integer cents** (`int`) once parsed; never use `double` in the database.
- **Last-used category**: `SharedPreferences` key `expense.lastCategory`, updated on each save.
- **Suggestions**: a query on `expenses` for the memory, grouped by lower-cased description, ordered by `max(created_at)` desc, limit 5. Return the category of the most recent use.
- **Default memory**: `trips` where `start ≤ today ≤ end`. If there is more than one, take the latest start; otherwise the most recently updated trip.
- **Keypad vs keyboard**: the amount is not a `TextField`, so no system keyboard appears. When the description field has focus, hide the keypad (`AnimatedSize`) and let the system keyboard take over (`MediaQuery.viewInsets`).
- **Coin flight**: an `OverlayEntry` inside the sheet's `Stack`. Measure the start and end with `GlobalKey`s on the amount and the total. Use separate `CurvedAnimation`s for x and y on one 740 ms controller, and an `IntTween` (in cents) for the total's count-up.
- Expose the total as `AnimatedSwitcher` (reduce motion) or `TweenAnimationBuilder<int>`.
- **Delete**: a soft delete with an undo toast is recommended (`deleted_at`). The design shows the confirm bar, then "Bintang ×2 deleted".
- Format money with `NumberFormat.currency(locale: …, symbol: '€')`. Keep the `€ 24.50` layout, with the symbol separate and a thin space.
- Sheet height: `DraggableScrollableSheet(initialChildSize: 0.95)`. On short phones (< 800 px), the category grid becomes a single horizontally scrolling row of tiles.
