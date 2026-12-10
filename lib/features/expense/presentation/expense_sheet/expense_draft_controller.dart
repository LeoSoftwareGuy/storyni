import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/entities/expense_amount_input.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_suggestion.dart';
import '../../domain/entities/expense_summary_entity.dart';
import 'expense_draft.dart';

part 'expense_draft_controller.g.dart';

/// The Add / Edit expense sheet's draft (#516). Pure state and rules — the
/// widget owns animation, focus and the save flow.
@riverpod
class ExpenseDraftController extends _$ExpenseDraftController {
  @override
  ExpenseDraft build(ExpenseSheetArgs args) {
    final editing = args.editing;
    if (editing != null) {
      return ExpenseDraft(
        amountText: ExpenseAmountInput.textOf(editing.amountCents),
        category: editing.category,
        description: editing.title,
        tripId: editing.tripId,
        day: DateTime(
          editing.spentOn.year,
          editing.spentOn.month,
          editing.spentOn.day,
        ),
        editingId: editing.id,
      );
    }
    final trip =
        _tripById(args.initialTripId) ??
        ExpenseSummaryEntity.defaultTrip(args.trips, args.now);
    return ExpenseDraft(
      amountText: '',
      category: args.lastCategory,
      description: '',
      tripId: trip?.tripId ?? '',
      day: trip?.defaultDay(args.now) ?? _today,
    );
  }

  DateTime get _today => DateTime(args.now.year, args.now.month, args.now.day);

  ExpenseSummaryEntity? _tripById(String? id) {
    if (id == null) return null;
    for (final trip in args.trips) {
      if (trip.tripId == id) return trip;
    }
    return null;
  }

  /// The memory the draft is for.
  ExpenseSummaryEntity? get trip => _tripById(state.tripId);

  /// A keypad or hardware key. Returns false when the press changed
  /// nothing (an extra digit or second point), so the caller skips its
  /// haptic.
  bool pressKey(String key) {
    final next = ExpenseAmountInput.press(state.amountText, key);
    if (next == state.amountText) return false;
    state = state.copyWith(amountText: next);
    return true;
  }

  void clearAmount() {
    if (state.amountText.isEmpty) return;
    state = state.copyWith(amountText: '');
  }

  /// The amount set as text — a screen reader's `onSetText`, run through the
  /// keypad's own rules.
  void setAmountText(String raw) =>
      state = state.copyWith(amountText: ExpenseAmountInput.fromTyped(raw));

  void selectCategory(ExpenseCategory category) =>
      state = state.copyWith(category: category);

  /// Typing in the description clears the suggestion highlight.
  void setDescription(String text) => state = state.copyWith(
    description: text,
    clearUsedSuggestion: text != state.usedSuggestion,
  );

  /// A suggestion fills the description **and** its category.
  void useSuggestion(ExpenseSuggestion suggestion) => state = state.copyWith(
    description: suggestion.description,
    category: suggestion.category,
    usedSuggestion: suggestion.description,
  );

  void selectDay(DateTime day) =>
      state = state.copyWith(day: DateTime(day.year, day.month, day.day));

  /// Switching memory resets the day to that memory's default and drops the
  /// suggestion highlight (the suggestions themselves swap).
  void selectTrip(ExpenseSummaryEntity trip) {
    if (trip.tripId == state.tripId) return;
    state = state.copyWith(
      tripId: trip.tripId,
      day: trip.defaultDay(args.now),
      clearUsedSuggestion: true,
    );
  }

  /// After "Save & add another": the amount and description clear; category,
  /// day and memory stay.
  void resetForNext() => state = state.copyWith(
    amountText: '',
    description: '',
    clearUsedSuggestion: true,
  );
}
