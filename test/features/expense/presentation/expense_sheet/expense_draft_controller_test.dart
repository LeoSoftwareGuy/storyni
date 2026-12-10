import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/expense/domain/entities/expense_category.dart';
import 'package:traviato/features/expense/domain/entities/expense_suggestion.dart';
import 'package:traviato/features/expense/presentation/expense_sheet/expense_draft.dart';
import 'package:traviato/features/expense/presentation/expense_sheet/expense_draft_controller.dart';

import '../../fakes/fake_expense_repository.dart';

void main() {
  final now = DateTime(2026, 6, 11, 14);
  // Happening now: 9–13 June.
  final bali = buildExpenseSummaryEntity(
    tripId: 'bali',
    tripName: 'Bali',
    startDate: DateTime(2026, 6, 9),
    durationDays: 5,
    totalAmount: 100,
  );
  // Over: 1–3 March.
  final lisbon = buildExpenseSummaryEntity(
    tripId: 'lisbon',
    tripName: 'Lisbon',
    startDate: DateTime(2026, 3, 1),
    durationDays: 3,
  );

  ProviderContainer containerFor(ExpenseSheetArgs args) {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(expenseDraftControllerProvider(args), (_, _) {});
    return container;
  }

  ExpenseSheetArgs args({
    String? initialTripId,
    ExpenseCategory lastCategory = ExpenseCategory.food,
  }) => ExpenseSheetArgs(
    trips: [lisbon, bali],
    initialTripId: initialTripId,
    lastCategory: lastCategory,
    now: now,
  );

  group('a new expense starts with defaults (#516)', () {
    test('the memory it was opened from, its default day, last category', () {
      final a = args(
        initialTripId: 'lisbon',
        lastCategory: ExpenseCategory.transport,
      );
      final draft = containerFor(a).read(expenseDraftControllerProvider(a));
      expect(draft.tripId, 'lisbon');
      expect(draft.day, DateTime(2026, 3, 3)); // a past memory → last day
      expect(draft.category, ExpenseCategory.transport);
      expect(draft.amountText, '');
      expect(draft.isValid, isFalse);
    });

    test('with no memory given, the one happening now, and today', () {
      final a = args();
      final draft = containerFor(a).read(expenseDraftControllerProvider(a));
      expect(draft.tripId, 'bali');
      expect(draft.day, DateTime(2026, 6, 11));
    });
  });

  test('amount 0 is not valid; an amount above 0 is', () {
    final a = args();
    final container = containerFor(a);
    final notifier = container.read(expenseDraftControllerProvider(a).notifier);
    for (final k in ['0', '.', '0', '0']) {
      notifier.pressKey(k);
    }
    expect(
      container.read(expenseDraftControllerProvider(a)).isValid,
      isFalse,
    );
    notifier.pressKey('1');
    final draft = container.read(expenseDraftControllerProvider(a));
    expect(draft.amountText, '0.00'); // a 3rd decimal is ignored
    notifier.clearAmount();
    notifier
      ..pressKey('2')
      ..pressKey('.')
      ..pressKey('5');
    expect(container.read(expenseDraftControllerProvider(a)).amountCents, 250);
  });

  test('pressKey says when nothing changed (no haptic)', () {
    final a = args();
    final notifier = containerFor(
      a,
    ).read(expenseDraftControllerProvider(a).notifier);
    expect(notifier.pressKey('.'), isTrue);
    expect(notifier.pressKey('.'), isFalse);
    expect(notifier.pressKey('5'), isTrue);
    expect(notifier.pressKey('5'), isTrue);
    expect(notifier.pressKey('5'), isFalse);
  });

  test('a suggestion fills the description and its category', () {
    final a = args();
    final container = containerFor(a);
    container
        .read(expenseDraftControllerProvider(a).notifier)
        .useSuggestion(
          const ExpenseSuggestion(
            description: 'Taxi to airport',
            category: ExpenseCategory.transport,
          ),
        );
    final draft = container.read(expenseDraftControllerProvider(a));
    expect(draft.description, 'Taxi to airport');
    expect(draft.category, ExpenseCategory.transport);
    expect(draft.usedSuggestion, 'Taxi to airport');
  });

  test('typing in the description clears the suggestion highlight', () {
    final a = args();
    final container = containerFor(a);
    final notifier = container.read(expenseDraftControllerProvider(a).notifier)
      ..useSuggestion(
        const ExpenseSuggestion(
          description: 'Coffee',
          category: ExpenseCategory.food,
        ),
      );
    notifier.setDescription('Coffee x2');
    expect(
      container.read(expenseDraftControllerProvider(a)).usedSuggestion,
      isNull,
    );
  });

  test('switching memory resets the day to that memory\'s default', () {
    final a = args(initialTripId: 'bali');
    final container = containerFor(a);
    final notifier = container.read(expenseDraftControllerProvider(a).notifier)
      ..selectDay(DateTime(2026, 6, 9));
    expect(
      container.read(expenseDraftControllerProvider(a)).day,
      DateTime(2026, 6, 9),
    );

    notifier.selectTrip(lisbon);
    final draft = container.read(expenseDraftControllerProvider(a));
    expect(draft.tripId, 'lisbon');
    expect(draft.day, DateTime(2026, 3, 3));

    notifier.selectTrip(bali);
    expect(
      container.read(expenseDraftControllerProvider(a)).day,
      DateTime(2026, 6, 11),
    );
  });

  test('after Save & add another only the amount and description clear', () {
    final a = args(initialTripId: 'bali');
    final container = containerFor(a);
    container.read(expenseDraftControllerProvider(a).notifier)
      ..pressKey('7')
      ..selectCategory(ExpenseCategory.drinks)
      ..selectDay(DateTime(2026, 6, 10))
      ..setDescription('Bintang')
      ..resetForNext();
    final draft = container.read(expenseDraftControllerProvider(a));
    expect(draft.amountText, '');
    expect(draft.description, '');
    expect(draft.category, ExpenseCategory.drinks);
    expect(draft.day, DateTime(2026, 6, 10));
    expect(draft.tripId, 'bali');
  });

  test('editing starts from the row', () {
    final a = ExpenseSheetArgs(
      trips: [bali],
      lastCategory: ExpenseCategory.food,
      now: now,
      editing: buildExpenseEntity(
        id: 'e5',
        tripId: 'bali',
        title: 'Bintang ×2',
        amount: 6.5,
        category: ExpenseCategory.drinks,
        spentOn: DateTime(2026, 6, 10),
      ),
    );
    final draft = containerFor(a).read(expenseDraftControllerProvider(a));
    expect(draft.editingId, 'e5');
    expect(draft.amountText, '6.50');
    expect(draft.amountCents, 650);
    expect(draft.description, 'Bintang ×2');
    expect(draft.category, ExpenseCategory.drinks);
    expect(draft.day, DateTime(2026, 6, 10));
  });
}
