import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/errors/presentation_failure_exception.dart';
import '../../../../core/events/global_event.dart';
import '../../../../core/events/global_event_bus.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/expense_summary_entity.dart';
import '../providers/expense_providers.dart';
import 'expense_list_state.dart';
import 'expense_sort_mode.dart';

part 'expense_list_controller.g.dart';

@riverpod
class ExpenseListController extends _$ExpenseListController {
  @override
  Future<ExpenseListState> build() async {
    final sub = ref.watch(globalEventBusProvider).stream.listen(_onEvent);
    ref.onDispose(() {
      unawaited(sub.cancel());
      _highlightTimer?.cancel();
    });

    final repo = ref.watch(expenseRepositoryProvider);
    final result = await repo.getSummaries();
    final summaries = result.fold(
      (failure) => throw PresentationFailureException(failure),
      (s) => s,
    );

    final initial = ExpenseListState(summaries: summaries);
    final visible = initial.visibleSummaries;
    if (visible.isEmpty) return initial;
    final defaultSelection = visible.first;

    final expensesResult = await repo.getExpensesForTrip(
      defaultSelection.tripId,
    );
    final expenses = expensesResult.fold(
      (failure) => throw PresentationFailureException(failure),
      (e) => e,
    );
    return initial.copyWith(
      selectedTripId: defaultSelection.tripId,
      selectedTripExpenses: expenses,
    );
  }

  void _onEvent(GlobalEvent event) {
    final current = state.value;
    if (current == null) return;
    switch (event) {
      case TripCreatedDispatched(:final trip):
        if (current.summaries.any((s) => s.tripId == trip.id)) return;
        final hadNoSelection = current.selectedTripId == null;
        state = AsyncData(
          current.copyWith(
            summaries: [
              ExpenseSummaryEntity(
                tripId: trip.id,
                tripName: trip.name,
                place: trip.destination,
                startDate: trip.startDate,
                durationDays: trip.durationDays,
                coverImagePath: trip.coverImagePath,
                totalAmount: 0,
                itemCount: 0,
              ),
              ...current.summaries,
            ],
          ),
        );
        // The list was empty (nothing to select yet) — select the new
        // memory so its (empty) detail section renders, matching the
        // always-a-selection behavior of the initial load in build().
        if (hadNoSelection) unawaited(selectTrip(trip.id));
      case TripDeletedDispatched(:final tripId):
        final clearSelection = current.selectedTripId == tripId;
        state = AsyncData(
          current.copyWith(
            summaries: current.summaries
                .where((s) => s.tripId != tripId)
                .toList(),
            clearSelectedTripId: clearSelection,
            clearSelectedTripExpenses: clearSelection,
          ),
        );
      case TripUpdatedDispatched(:final trip):
        state = AsyncData(
          current.copyWith(
            summaries: [
              for (final s in current.summaries)
                if (s.tripId == trip.id)
                  ExpenseSummaryEntity(
                    tripId: trip.id,
                    tripName: trip.name,
                    place: trip.destination,
                    startDate: trip.startDate,
                    durationDays: trip.durationDays,
                    coverImagePath: trip.coverImagePath,
                    totalAmount: s.totalAmount,
                    itemCount: s.itemCount,
                  )
                else
                  s,
            ],
          ),
        );
      case StarsAwardedDispatched():
      case WrapUpPublishedDispatched():
      case EntitlementUpdatedDispatched():
      case ProfileUpdatedDispatched():
      case FilmPhotosChangedDispatched():
      // Not relevant to expenses.
    }
  }

  void setSearchQuery(String query) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        searchQuery: query,
        visibleSummaryCount: kExpenseSummaryPageSize,
      ),
    );
  }

  void setSortMode(ExpenseSortMode mode) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        sortMode: mode,
        visibleSummaryCount: kExpenseSummaryPageSize,
      ),
    );
  }

  void loadMoreSummaries() {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        visibleSummaryCount:
            current.visibleSummaryCount + kExpenseSummaryPageSize,
      ),
    );
  }

  Future<void> selectTrip(String tripId) async {
    final current = state.value;
    if (current == null || current.selectedTripId == tripId) return;
    state = AsyncData(
      current.copyWith(
        selectedTripId: tripId,
        clearSelectedTripExpenses: true,
        visibleExpenseCount: kExpenseListPageSize,
      ),
    );
    await _loadSelectedTripExpenses(tripId);
  }

  Future<void> _loadSelectedTripExpenses(String tripId) async {
    final repo = ref.read(expenseRepositoryProvider);
    final result = await repo.getExpensesForTrip(tripId);
    final current = state.value;
    // The selection may have moved on (or the controller disposed) while
    // this fetch was in flight.
    if (current == null || current.selectedTripId != tripId) return;
    final expenses = result.fold(
      (failure) => throw PresentationFailureException(failure),
      (e) => e,
    );
    state = AsyncData(current.copyWith(selectedTripExpenses: expenses));
  }

  void loadMoreExpenses() {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        visibleExpenseCount: current.visibleExpenseCount + kExpenseListPageSize,
      ),
    );
  }

  /// Called by the add-expense mutation after a successful insert.
  void applyExpenseAdded(ExpenseEntity expense) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      _withExpenseAdded(current, expense).copyWith(
        highlightedExpenseId: expense.id,
      ),
    );
    _clearHighlightLater(expense.id);
  }

  /// Called by the edit mutation: the totals move by the difference — or
  /// from one memory to the other when the memory changed (#516).
  void applyExpenseUpdated(ExpenseEntity before, ExpenseEntity after) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      _withExpenseAdded(
        _withExpenseRemoved(current, before),
        after,
      ).copyWith(highlightedExpenseId: after.id),
    );
    _clearHighlightLater(after.id);
  }

  /// Called by the delete mutation (soft delete, #516).
  void applyExpenseDeleted(ExpenseEntity expense) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(_withExpenseRemoved(current, expense));
  }

  /// Undo of a delete: the row is back.
  void applyExpenseRestored(ExpenseEntity expense) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(_withExpenseAdded(current, expense));
  }

  Timer? _highlightTimer;

  /// The new row's flash lasts 1.4 s (#516); reduce motion shows it static
  /// for the same time.
  void _clearHighlightLater(String id) {
    _highlightTimer?.cancel();
    _highlightTimer = Timer(const Duration(milliseconds: 1400), () {
      final current = state.value;
      if (current == null || current.highlightedExpenseId != id) return;
      state = AsyncData(current.copyWith(clearHighlightedExpenseId: true));
    });
  }

  static int _cents(double amount) => (amount * 100).round();

  /// [expense] counted into its memory's total and, when that memory's list
  /// is the open one, into the list. Whole cents, so no float drift.
  static ExpenseListState _withExpenseAdded(
    ExpenseListState current,
    ExpenseEntity expense,
  ) {
    final summaries = [
      for (final s in current.summaries)
        if (s.tripId == expense.tripId)
          s.copyWith(
            totalAmount: (_cents(s.totalAmount) + expense.amountCents) / 100,
            // An edit keeps the item count: the removal half already
            // dropped one, so the add half puts it back.
            itemCount: s.itemCount + 1,
          )
        else
          s,
    ];
    final selectedExpenses = current.selectedTripId == expense.tripId
        ? ([expense, ...?current.selectedTripExpenses]..sort(
            (a, b) => b.spentOn.compareTo(a.spentOn),
          ))
        : current.selectedTripExpenses;
    return current.copyWith(
      summaries: summaries,
      selectedTripExpenses: selectedExpenses,
    );
  }

  static ExpenseListState _withExpenseRemoved(
    ExpenseListState current,
    ExpenseEntity expense,
  ) {
    final summaries = [
      for (final s in current.summaries)
        if (s.tripId == expense.tripId)
          s.copyWith(
            totalAmount: (_cents(s.totalAmount) - expense.amountCents) / 100,
            itemCount: s.itemCount > 0 ? s.itemCount - 1 : 0,
          )
        else
          s,
    ];
    final selectedExpenses = current.selectedTripId == expense.tripId
        ? current.selectedTripExpenses
              ?.where((e) => e.id != expense.id)
              .toList()
        : current.selectedTripExpenses;
    return current.copyWith(
      summaries: summaries,
      selectedTripExpenses: selectedExpenses,
    );
  }
}
