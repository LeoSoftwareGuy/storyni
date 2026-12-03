import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/intl.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/core/widgets/app_date_picker_sheet.dart';
import 'package:traviato/features/expense/domain/entities/expense_category.dart';
import 'package:traviato/features/expense/domain/entities/expense_summary_entity.dart';
import 'package:traviato/features/expense/presentation/providers/expense_providers.dart';
import 'package:traviato/features/expense/presentation/widgets/add_expense_sheet.dart';

import '../../fakes/fake_expense_repository.dart';

Future<void> _pump(
  WidgetTester tester, {
  required FakeExpenseRepository repo,
  List<ExpenseSummaryEntity>? trips,
  String initialTripId = 't2',
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [expenseRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => AddExpenseSheet.show(
                context,
                trips:
                    trips ??
                    [
                      buildExpenseSummaryEntity(
                        tripId: 't1',
                        tripName: 'Iceland',
                      ),
                      buildExpenseSummaryEntity(
                        tripId: 't2',
                        tripName: 'Santorini',
                      ),
                    ],
                initialTripId: initialTripId,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('validates the title and amount before saving', (tester) async {
    final repo = FakeExpenseRepository();
    await _pump(tester, repo: repo);

    await tester.ensureVisible(find.text('Save expense'));
    await tester.tap(find.text('Save expense'));
    await tester.pumpAndSettle();

    expect(find.text('What was it?'), findsWidgets);
    expect(find.text('Enter an amount greater than 0.'), findsOneWidget);
    expect(repo.lastAddExpenseArgs, isNull);
  });

  testWidgets('defaults to the initial memory, today\'s date, and lets a '
      'category be picked', (tester) async {
    final repo = FakeExpenseRepository();
    await _pump(tester, repo: repo);

    expect(find.text('Santorini'), findsOneWidget); // pre-selected dropdown
    expect(find.textContaining('Today ·'), findsOneWidget);

    await tester.ensureVisible(find.text('Transport'));
    await tester.tap(find.text('Transport'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Sunset dinner'),
      'Fuel fill-up',
    );
    await tester.enterText(find.widgetWithText(TextFormField, '0'), '55');
    await tester.ensureVisible(find.text('Save expense'));
    await tester.tap(find.text('Save expense'));
    await tester.pumpAndSettle();

    expect(repo.lastAddExpenseArgs, isNotNull);
    expect(repo.lastAddExpenseArgs!['tripId'], 't2');
    expect(repo.lastAddExpenseArgs!['category'], ExpenseCategory.transport);
  });

  testWidgets('saves with the selected memory, category, amount and a '
      'picked date', (tester) async {
    final repo = FakeExpenseRepository()
      ..addExpenseResult = Right(
        buildExpenseEntity(tripId: 't2', title: 'Fuel fill-up', amount: 55),
      );
    await _pump(tester, repo: repo);

    await tester.ensureVisible(find.text('Transport'));
    await tester.tap(find.text('Transport'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Sunset dinner'),
      'Fuel fill-up',
    );
    await tester.enterText(find.widgetWithText(TextFormField, '0'), '55');

    // Confirm the pre-filled (today's) date via the app date picker (#163).
    await tester.ensureVisible(find.textContaining('Today ·'));
    await tester.tap(find.textContaining('Today ·'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save expense'));
    await tester.tap(find.text('Save expense'));
    await tester.pumpAndSettle();

    expect(repo.lastAddExpenseArgs, isNotNull);
    expect(repo.lastAddExpenseArgs!['tripId'], 't2');
    expect(repo.lastAddExpenseArgs!['title'], 'Fuel fill-up');
    expect(repo.lastAddExpenseArgs!['amount'], 55.0);
    expect(repo.lastAddExpenseArgs!['category'], ExpenseCategory.transport);
  });

  testWidgets('shows an error snackbar when the mutation fails', (
    tester,
  ) async {
    final repo = FakeExpenseRepository()
      ..addExpenseResult = const Left(NetworkFailure());
    await _pump(tester, repo: repo);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Sunset dinner'),
      'Fuel fill-up',
    );
    await tester.enterText(find.widgetWithText(TextFormField, '0'), '55');

    await tester.ensureVisible(find.text('Save expense'));
    await tester.tap(find.text('Save expense'));
    await tester.pumpAndSettle();

    expect(find.text('Please check your connection.'), findsOneWidget);
  });

  testWidgets('the date row opens the app date picker sheet (#163)', (
    tester,
  ) async {
    await _pump(tester, repo: FakeExpenseRepository());

    await tester.ensureVisible(find.textContaining('Today ·'));
    await tester.tap(find.textContaining('Today ·'));
    await tester.pumpAndSettle();

    expect(find.byType(AppDatePickerSheet), findsOneWidget);
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(find.text('SPENT ON'), findsOneWidget);
  });

  group('default date (#486)', () {
    final today = DateUtils.dateOnly(DateTime.now());
    // Calendar arithmetic, not Durations, so a DST change can't shift days.
    String shown(DateTime d) => DateFormat('MMM d, y', 'en').format(d);

    final pastStart = DateTime(today.year, today.month, today.day - 60);
    final upcomingStart = DateTime(today.year, today.month, today.day + 30);
    List<ExpenseSummaryEntity> trips() => [
      buildExpenseSummaryEntity(
        tripId: 'past',
        tripName: 'Lisbon',
        startDate: pastStart,
        durationDays: 4,
      ),
      buildExpenseSummaryEntity(
        tripId: 'now',
        tripName: 'Rome',
        startDate: DateTime(today.year, today.month, today.day - 1),
        durationDays: 5,
      ),
      buildExpenseSummaryEntity(
        tripId: 'next',
        tripName: 'Oslo',
        startDate: upcomingStart,
        durationDays: 3,
      ),
    ];

    testWidgets('a past memory starts on its first day and saves it', (
      tester,
    ) async {
      final repo = FakeExpenseRepository()
        ..addExpenseResult = Right(buildExpenseEntity(tripId: 'past'));
      await _pump(tester, repo: repo, trips: trips(), initialTripId: 'past');

      expect(find.text(shown(pastStart)), findsOneWidget);
      expect(find.textContaining('Today ·'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Sunset dinner'),
        'Tram',
      );
      await tester.enterText(find.widgetWithText(TextFormField, '0'), '3');
      await tester.ensureVisible(find.text('Save expense'));
      await tester.tap(find.text('Save expense'));
      await tester.pumpAndSettle();

      expect(repo.lastAddExpenseArgs!['spentOn'], pastStart);
    });

    testWidgets('a memory happening now starts on today', (tester) async {
      await _pump(
        tester,
        repo: FakeExpenseRepository(),
        trips: trips(),
        initialTripId: 'now',
      );

      expect(find.textContaining('Today ·'), findsOneWidget);
    });

    testWidgets('an upcoming memory starts on its first day', (tester) async {
      await _pump(
        tester,
        repo: FakeExpenseRepository(),
        trips: trips(),
        initialTripId: 'next',
      );

      expect(find.text(shown(upcomingStart)), findsOneWidget);
    });

    testWidgets('switching memory moves the date until the user picks one', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: FakeExpenseRepository(),
        trips: trips(),
        initialTripId: 'now',
      );
      expect(find.textContaining('Today ·'), findsOneWidget);

      await tester.tap(find.text('Rome'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lisbon').last);
      await tester.pumpAndSettle();
      expect(find.text(shown(pastStart)), findsOneWidget);

      // Picking a date (Done on the picker) keeps it from now on.
      await tester.ensureVisible(find.text(shown(pastStart)));
      await tester.tap(find.text(shown(pastStart)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lisbon'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oslo').last);
      await tester.pumpAndSettle();
      expect(find.text(shown(pastStart)), findsOneWidget);
    });
  });
}
