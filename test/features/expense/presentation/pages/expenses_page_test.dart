import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/core/events/global_event.dart';
import 'package:traviato/core/events/global_event_bus.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/features/expense/domain/entities/expense_category.dart';
import 'package:traviato/features/expense/presentation/pages/expenses_page.dart';
import 'package:traviato/features/expense/presentation/providers/expense_providers.dart';

import '../../fakes/fake_expense_repository.dart';

Future<void> _pump(
  WidgetTester tester, {
  required FakeExpenseRepository repo,
  GlobalEventBus? bus,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        expenseRepositoryProvider.overrideWithValue(repo),
        if (bus != null) globalEventBusProvider.overrideWithValue(bus),
      ],
      child: MaterialApp(theme: AppTheme.dark, home: const ExpensesPage()),
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('renders each memory with its total and item count', (
    tester,
  ) async {
    final repo = FakeExpenseRepository()
      ..summariesResult = Right([
        buildExpenseSummaryEntity(
          tripId: 't1',
          tripName: 'Iceland ring road',
          totalAmount: 2280,
          itemCount: 15,
          durationDays: 11,
        ),
        buildExpenseSummaryEntity(
          tripId: 't2',
          tripName: 'Santorini blues',
          totalAmount: 1341,
          itemCount: 13,
          durationDays: 6,
        ),
      ])
      ..expensesForTripResult = const Right([]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    // latestFirst (default sort) selects whichever summary is first as
    // returned, so Iceland's name/total repeat in the selected-memory
    // detail section below.
    expect(find.text('Iceland ring road'), findsWidgets);
    expect(find.text('€2,280'), findsWidgets);
    expect(find.text('11d · 15 items'), findsOneWidget);
    expect(find.text('Santorini blues'), findsOneWidget);
    expect(find.text('€1,341'), findsOneWidget);
    expect(find.text('6d · 13 items'), findsOneWidget);
  });

  testWidgets('searching filters the visible memories', (tester) async {
    final repo = FakeExpenseRepository()
      ..summariesResult = Right([
        // Never selected (not first) and filtered out by the search below —
        // should vanish from the page entirely, not just the list row.
        buildExpenseSummaryEntity(
          tripId: 't1',
          tripName: 'Iceland ring road',
          totalAmount: 50,
        ),
        buildExpenseSummaryEntity(
          tripId: 't2',
          tripName: 'Santorini blues',
          totalAmount: 500,
        ),
      ])
      ..expensesForTripResult = const Right([]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'santo');
    await tester.pumpAndSettle();

    expect(find.text('Santorini blues'), findsWidgets);
    expect(find.text('Iceland ring road'), findsNothing);
  });

  testWidgets('tapping a row loads and shows its category breakdown', (
    tester,
  ) async {
    final repo = FakeExpenseRepository()
      ..summariesResult = Right([
        buildExpenseSummaryEntity(
          tripId: 't1',
          tripName: 'Iceland ring road',
          totalAmount: 80,
        ),
        buildExpenseSummaryEntity(
          tripId: 't2',
          tripName: 'Santorini blues',
          totalAmount: 200,
        ),
      ])
      ..expensesForTripResult = Right([
        buildExpenseEntity(
          tripId: 't1',
          category: ExpenseCategory.accommodation,
          amount: 200,
        ),
      ]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle(); // default-selects t1 (latestFirst)

    expect(find.textContaining('ICELAND RING ROAD'), findsOneWidget);
    expect(find.text('Iceland ring road'), findsWidgets);
    // "By category" row.
    expect(find.text('Accommodation'), findsOneWidget);
    // "Biggest category" card composes name + amount into one string.
    expect(find.textContaining('Accommodation'), findsWidgets);

    await tester.tap(find.text('Santorini blues'));
    await tester.pumpAndSettle();

    expect(repo.lastExpensesForTripId, 't2');
  });

  testWidgets(
    'shows the empty-selection prompt once the selected memory is deleted',
    (tester) async {
      final repo = FakeExpenseRepository()
        ..summariesResult = Right([
          buildExpenseSummaryEntity(tripId: 't1', tripName: 'Iceland'),
          buildExpenseSummaryEntity(tripId: 't2', tripName: 'Santorini'),
        ])
        ..expensesForTripResult = const Right([]);
      final bus = GlobalEventBus();
      addTearDown(bus.dispose);
      await _pump(tester, repo: repo, bus: bus);
      await tester.pumpAndSettle(); // default-selects t1 (latestFirst)

      expect(find.text('Pick a memory above'), findsNothing);

      bus.add(const TripDeletedDispatched(tripId: 't1'));
      await tester.pumpAndSettle();

      expect(find.text('Pick a memory above'), findsOneWidget);
      expect(find.text('Santorini'), findsOneWidget); // still in the list
    },
  );

  testWidgets('shows the empty state when there are no memories', (
    tester,
  ) async {
    final repo = FakeExpenseRepository()..summariesResult = const Right([]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    expect(find.text('No expenses yet'), findsOneWidget);
    expect(find.text('Create your first memory'), findsOneWidget);
  });

  group('Add expense is secondary (#486)', () {
    testWidgets('a "+ Expense" pill in the header opens the sheet', (
      tester,
    ) async {
      final repo = FakeExpenseRepository()
        ..summariesResult = Right([
          buildExpenseSummaryEntity(tripId: 't1', tripName: 'Iceland'),
        ])
        ..expensesForTripResult = const Right([]);
      await _pump(tester, repo: repo);
      await tester.pumpAndSettle();

      final pill = find.byKey(const Key('expenses-add-expense'));
      expect(pill, findsOneWidget);
      expect(find.text('Expense'), findsOneWidget);
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel('Add expense'), findsOneWidget);
      semantics.dispose();
      // No full-width primary button any more.
      expect(find.widgetWithText(ElevatedButton, 'Add expense'), findsNothing);

      await tester.tap(pill);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('expense-save')), findsOneWidget);
    });

    testWidgets('no pill while there is no memory', (tester) async {
      final repo = FakeExpenseRepository()..summariesResult = const Right([]);
      await _pump(tester, repo: repo);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('expenses-add-expense')), findsNothing);
    });
  });

  group('Edit expense (#516)', () {
    FakeExpenseRepository repo() => FakeExpenseRepository()
      ..summariesResult = Right([
        buildExpenseSummaryEntity(
          tripId: 't1',
          tripName: 'Iceland',
          startDate: DateTime(2026, 1, 1),
          durationDays: 5,
          totalAmount: 16.5,
          itemCount: 2,
        ),
      ])
      ..expensesForTripResult = Right([
        buildExpenseEntity(
          id: 'e1',
          title: 'Bintang ×2',
          amount: 6.5,
          category: ExpenseCategory.drinks,
        ),
        buildExpenseEntity(
          id: 'e2',
          title: '',
          amount: 10,
          category: ExpenseCategory.transport,
        ),
      ]);

    testWidgets('an expense without a description shows its category', (
      tester,
    ) async {
      await _pump(tester, repo: repo());
      await tester.pumpAndSettle();

      expect(find.text('Bintang ×2'), findsOneWidget);
      // The row's title and the By category list both say it.
      expect(find.text('Transport'), findsWidgets);
    });

    testWidgets('tapping a row opens it in the sheet, ready to edit', (
      tester,
    ) async {
      await _pump(tester, repo: repo());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('expense-row-e1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('expense-row-e1')));
      await tester.pumpAndSettle();

      expect(find.text('EDIT EXPENSE'), findsOneWidget);
      expect(find.text('6.50'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
    });
  });
}
