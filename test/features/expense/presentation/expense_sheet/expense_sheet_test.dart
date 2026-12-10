import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/expense/data/expense_category_prefs.dart';
import 'package:traviato/features/expense/domain/entities/expense_category.dart';
import 'package:traviato/features/expense/domain/entities/expense_entity.dart';
import 'package:traviato/features/expense/domain/entities/expense_summary_entity.dart';
import 'package:traviato/features/expense/presentation/expense_sheet/coin_flight.dart';
import 'package:traviato/features/expense/presentation/expense_sheet/expense_sheet.dart';
import 'package:traviato/features/expense/presentation/providers/expense_providers.dart';

import '../../../../helpers/localized_app.dart';
import '../../fakes/fake_expense_repository.dart';

final _today = DateUtils.dateOnly(DateTime.now());
DateTime _day(int offset) =>
    DateTime(_today.year, _today.month, _today.day + offset);

/// Happening now (3 days ago → 10 days ahead), 14 days.
ExpenseSummaryEntity _bali({double total = 10}) => buildExpenseSummaryEntity(
  tripId: 'bali',
  tripName: 'Long overdue Bali',
  startDate: _day(-3),
  durationDays: 14,
  totalAmount: total,
  itemCount: 2,
);

/// Over (a 4-day memory that ended 60 days ago).
ExpenseSummaryEntity _lisbon() => buildExpenseSummaryEntity(
  tripId: 'lisbon',
  tripName: 'Lisbon, again',
  startDate: _day(-64),
  durationDays: 4,
  totalAmount: 5,
  itemCount: 1,
);

String _eur(String amount) => '€ $amount';

Future<void> _open(
  WidgetTester tester, {
  required FakeExpenseRepository repo,
  List<ExpenseSummaryEntity>? trips,
  String? initialTripId = 'bali',
  ExpenseEntity? editing,
  Locale locale = const Locale('en'),
}) async {
  setScreenSize(tester, width: 402, height: 874);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [expenseRepositoryProvider.overrideWithValue(repo)],
      child: localizedApp(
        locale: locale,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => ExpenseSheet.show(
                context,
                trips: trips ?? [_bali(), _lisbon()],
                initialTripId: initialTripId,
                editing: editing,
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

Future<void> _type(WidgetTester tester, String keys) async {
  for (final key in keys.split(' ')) {
    await tester.tap(find.byKey(Key('expense-key-$key')));
    await tester.pump();
  }
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('expense-save')));
  await _settle(tester);
}

/// A save runs ≈ 1.15 s of timers, which `pumpAndSettle` alone doesn't wait
/// for once no frame is scheduled.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1500));
  await tester.pumpAndSettle();
}

/// Lets the save finish and the sheet close, but stops while the toast is
/// still up (`pumpAndSettle` would run it to its end).
Future<void> _letToastShow(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 1400));
  await tester.pump(const Duration(milliseconds: 600));
}

/// Plays the coin save frame by frame up to the moment the total has
/// counted up (≈ 1.1 s) — one big `pump(duration)` would give the count-up's
/// ticker no frame to start on.
Future<void> _playCoinSave(WidgetTester tester) async {
  await tester.pump();
  for (final ms in const [300, 300, 100, 400]) {
    await tester.pump(Duration(milliseconds: ms));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('an empty amount cannot be saved: it shows the error and writes '
      'nothing', (tester) async {
    final repo = FakeExpenseRepository();
    await _open(tester, repo: repo);

    expect(find.text('0.00'), findsOneWidget);
    await _save(tester);

    expect(find.text('Enter an amount above € 0'), findsOneWidget);
    expect(repo.lastAddExpenseArgs, isNull);
    expect(find.text('NEW EXPENSE'), findsOneWidget);
  });

  testWidgets('a typed 0.00 is still not an amount', (tester) async {
    final repo = FakeExpenseRepository();
    await _open(tester, repo: repo);

    await _type(tester, '0 . 0 0');
    await _save(tester);

    expect(find.text('Enter an amount above € 0'), findsOneWidget);
    expect(repo.lastAddExpenseArgs, isNull);
  });

  testWidgets('an amount and Save is all it takes: Food, today, no '
      'description, no system keyboard', (tester) async {
    final repo = FakeExpenseRepository();
    await _open(tester, repo: repo);

    await _type(tester, '2 4 . 5');
    expect(find.textContaining('24'), findsWidgets);
    await tester.tap(find.byKey(const Key('expense-save')));
    await _letToastShow(tester);

    final args = repo.lastAddExpenseArgs!;
    expect(args['tripId'], 'bali');
    expect(args['amountCents'], 2450);
    expect(args['category'], ExpenseCategory.food);
    expect(args['title'], '');
    expect(args['spentOn'], _today);
    // The sheet closed and said so.
    expect(find.text('✓ Added to Long overdue Bali'), findsOneWidget);
    expect(find.byKey(const Key('expense-save')), findsNothing);
  });

  testWidgets('the last-used category is preselected, and Save remembers the '
      'new one', (tester) async {
    SharedPreferences.setMockInitialValues({
      ExpenseCategoryPrefs.key: 'transport',
    });
    final repo = FakeExpenseRepository();
    await _open(tester, repo: repo);

    await _type(tester, '5');
    await _save(tester);
    expect(repo.lastAddExpenseArgs!['category'], ExpenseCategory.transport);

    // A different pick is stored for next time.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('expense-category-drinks')));
    await tester.pump();
    await _type(tester, '3');
    await _save(tester);
    expect(await const ExpenseCategoryPrefs().read(), ExpenseCategory.drinks);
  });

  testWidgets('a suggestion fills the description and its category', (
    tester,
  ) async {
    final repo = FakeExpenseRepository()
      ..expensesForTripResult = Right([
        buildExpenseEntity(
          id: 'a',
          tripId: 'bali',
          title: 'Taxi to airport',
          category: ExpenseCategory.transport,
          createdAt: DateTime(2026, 1, 2),
        ),
        buildExpenseEntity(
          id: 'b',
          tripId: 'bali',
          title: 'Coffee',
          category: ExpenseCategory.food,
          createdAt: DateTime(2026, 1, 1),
        ),
      ]);
    await _open(tester, repo: repo);

    await tester.tap(find.byKey(const Key('expense-suggestion-0')));
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('expense-description')))
          .controller!
          .text,
      'Taxi to airport',
    );

    await _type(tester, '1 8');
    await _save(tester);
    final args = repo.lastAddExpenseArgs!;
    expect(args['title'], 'Taxi to airport');
    expect(args['category'], ExpenseCategory.transport);
  });

  testWidgets('switching memory resets the day to that memory\'s default', (
    tester,
  ) async {
    final repo = FakeExpenseRepository();
    await _open(tester, repo: repo);

    // Pick an earlier day of Bali first.
    await tester.tap(find.text('Day 1 · ${_weekday(_day(-3))}'));
    await tester.pump();

    await tester.tap(find.byKey(const Key('expense-memory-chip')));
    await tester.pumpAndSettle();
    expect(find.text('ADD TO WHICH MEMORY?'), findsOneWidget);
    expect(find.text('NOW'), findsOneWidget); // only Bali is happening
    await tester.tap(find.byKey(const Key('expense-switch-lisbon')));
    await tester.pumpAndSettle();

    await _type(tester, '9');
    await _save(tester);
    final args = repo.lastAddExpenseArgs!;
    expect(args['tripId'], 'lisbon');
    // Lisbon is over: its last day.
    expect(args['spentOn'], _day(-61));
  });

  testWidgets('holding ⌫ for 450 ms clears the amount; a tap deletes one '
      'digit', (tester) async {
    await _open(tester, repo: FakeExpenseRepository());
    await _type(tester, '1 2 3');
    await tester.tap(find.byKey(const Key('expense-key-del')));
    await tester.pump();
    expect(find.text('12'), findsOneWidget);

    final hold = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('expense-key-del'))),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await hold.up();
    await tester.pump();
    expect(find.text('0.00'), findsOneWidget);
  });

  testWidgets('the hardware keyboard types into the amount; Enter saves', (
    tester,
  ) async {
    final repo = FakeExpenseRepository();
    await _open(tester, repo: repo);

    await simulateKeyDownEvent(LogicalKeyboardKey.digit7, character: '7');
    await simulateKeyDownEvent(LogicalKeyboardKey.comma, character: ',');
    await simulateKeyDownEvent(LogicalKeyboardKey.digit5, character: '5');
    await tester.pump();
    await simulateKeyDownEvent(LogicalKeyboardKey.enter);
    await _settle(tester);

    expect(repo.lastAddExpenseArgs!['amountCents'], 750);
  });

  group('Save & add another', () {
    testWidgets('stays open, counts up, keeps category/day/memory', (
      tester,
    ) async {
      final repo = FakeExpenseRepository();
      await _open(tester, repo: repo);

      await tester.tap(find.byKey(const Key('expense-category-shopping')));
      await tester.pump();
      await _type(tester, '9');
      await tester.tap(find.byKey(const Key('expense-save-another')));
      await _settle(tester);

      expect(find.text('NEW EXPENSE · 1 ADDED'), findsOneWidget);
      expect(find.text('0.00'), findsOneWidget); // amount cleared
      expect(find.text(_eur('19.00')), findsOneWidget); // 10 + 9

      await _type(tester, '1');
      await tester.tap(find.byKey(const Key('expense-save-another')));
      await _settle(tester);
      expect(find.text('NEW EXPENSE · 2 ADDED'), findsOneWidget);
      expect(repo.lastAddExpenseArgs!['category'], ExpenseCategory.shopping);
      expect(repo.lastAddExpenseArgs!['tripId'], 'bali');
    });
  });

  group('the coin save', () {
    testWidgets('a coin flies, the total counts up to the new value', (
      tester,
    ) async {
      await _open(tester, repo: FakeExpenseRepository());
      await _type(tester, '2 4 . 5');
      expect(find.text(_eur('10.00')), findsOneWidget);

      await tester.tap(find.byKey(const Key('expense-save')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(CoinFlight), findsOneWidget);

      for (final ms in const [300, 100, 400]) {
        await tester.pump(Duration(milliseconds: ms));
      }
      expect(find.text(_eur('34.50')), findsOneWidget);
      await _settle(tester);
    });

    testWidgets('both Save buttons are disabled while saving (no double '
        'insert)', (tester) async {
      final repo = FakeExpenseRepository();
      await _open(tester, repo: repo);
      await _type(tester, '5');

      await tester.tap(find.byKey(const Key('expense-save')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('expense-save')));
      await tester.tap(find.byKey(const Key('expense-save-another')));
      await _settle(tester);

      expect(repo.addCallCount, 1);
    });

    testWidgets('reduce motion: no coin, the total crossfades, still saves', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final repo = FakeExpenseRepository();
      await _open(tester, repo: repo);
      await _type(tester, '2 4 . 5');

      await tester.tap(find.byKey(const Key('expense-save')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(CoinFlight), findsNothing);
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text(_eur('34.50')), findsOneWidget);
      await _settle(tester);

      expect(repo.lastAddExpenseArgs!['amountCents'], 2450);
      expect(find.byKey(const Key('expense-save')), findsNothing);
    });

    testWidgets('a failed write keeps the sheet and what was typed, and '
        'puts the total back', (tester) async {
      final repo = FakeExpenseRepository()
        ..addExpenseResult = const Left(NetworkFailure());
      await _open(tester, repo: repo);
      await _type(tester, '2 4');
      await tester.tap(find.byKey(const Key('expense-save')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));

      expect(find.text('Please check your connection.'), findsOneWidget);
      expect(find.byKey(const Key('expense-save')), findsOneWidget);
      expect(find.text('24'), findsOneWidget);
      expect(find.text(_eur('10.00')), findsOneWidget);
    });
  });

  group('editing', () {
    final row = buildExpenseEntity(
      id: 'e5',
      tripId: 'bali',
      title: 'Bintang ×2',
      amount: 6.5,
      category: ExpenseCategory.drinks,
      spentOn: _day(-1),
    );

    testWidgets('opens on the row; the total moves by the difference', (
      tester,
    ) async {
      final repo = FakeExpenseRepository();
      await _open(tester, repo: repo, editing: row);

      expect(find.text('EDIT EXPENSE'), findsOneWidget);
      expect(find.text('Bintang ×2'), findsOneWidget);
      expect(find.text('6.50'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
      expect(find.text('Save & add another'), findsNothing);

      // 6.50 → 9: the €10.00 total becomes 10 − 6.50 + 9 = 12.50.
      final hold = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('expense-key-del'))),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await hold.up();
      await tester.pump();
      await _type(tester, '9');

      await tester.tap(find.byKey(const Key('expense-save')));
      await _playCoinSave(tester);
      expect(find.text(_eur('12.50')), findsOneWidget);
      await _letToastShow(tester);

      expect(repo.lastUpdateExpenseArgs!['id'], 'e5');
      expect(repo.lastUpdateExpenseArgs!['amountCents'], 900);
      expect(find.text('✓ Changes saved'), findsOneWidget);
    });

    testWidgets('delete asks first, inline; Keep cancels', (tester) async {
      final repo = FakeExpenseRepository();
      await _open(tester, repo: repo, editing: row);

      await tester.tap(find.byKey(const Key('expense-delete')));
      await tester.pump();
      expect(find.textContaining('Delete Bintang ×2'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing); // never a system dialog
      expect(repo.deletedExpenseIds, isEmpty);

      await tester.tap(find.byKey(const Key('expense-delete-keep')));
      await tester.pump();
      expect(find.byKey(const Key('expense-delete-confirm')), findsNothing);
      expect(repo.deletedExpenseIds, isEmpty);
    });

    testWidgets('confirming deletes (soft) and offers Undo', (tester) async {
      final repo = FakeExpenseRepository();
      await _open(tester, repo: repo, editing: row);

      await tester.tap(find.byKey(const Key('expense-trash')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('expense-delete-confirm')));
      await _letToastShow(tester);

      expect(repo.deletedExpenseIds, ['e5']);
      expect(find.text('Bintang ×2 deleted'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(repo.restoredExpenseIds, ['e5']);
    });
  });

  group('closing', () {
    testWidgets('Cancel closes without saving, without asking', (tester) async {
      final repo = FakeExpenseRepository();
      await _open(tester, repo: repo);
      await _type(tester, '5');

      await tester.tap(find.byKey(const Key('expense-cancel')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('expense-save')), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(repo.lastAddExpenseArgs, isNull);
    });

    testWidgets('back with an amount typed asks "Discard this expense?"', (
      tester,
    ) async {
      final repo = FakeExpenseRepository();
      await _open(tester, repo: repo);
      await _type(tester, '5');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard this expense?'), findsOneWidget);

      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('expense-save')), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('expense-save')), findsNothing);
      expect(repo.lastAddExpenseArgs, isNull);
    });

    testWidgets('back with nothing typed just closes', (tester) async {
      await _open(tester, repo: FakeExpenseRepository());
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('expense-save')), findsNothing);
    });
  });

  testWidgets('every control is at least 44 × 44 (keys 48, tiles 58)', (
    tester,
  ) async {
    await _open(tester, repo: FakeExpenseRepository());
    for (final key in const [
      'expense-key-1',
      'expense-key-del',
      'expense-category-food',
      'expense-memory-chip',
      'expense-save',
      'expense-save-another',
      'expense-cancel',
    ]) {
      final size = tester.getSize(find.byKey(Key(key)));
      expect(size.width, greaterThanOrEqualTo(44), reason: key);
      expect(size.height, greaterThanOrEqualTo(44), reason: key);
    }
    expect(tester.getSize(find.byKey(const Key('expense-key-5'))).height, 48);
    expect(
      tester.getSize(find.byKey(const Key('expense-category-food'))).height,
      58,
    );
  });

  testWidgets('the amount is exposed to screen readers as an editable text '
      'field', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, repo: FakeExpenseRepository());
    await _type(tester, '2 4');

    expect(
      tester.getSemantics(find.text('24')),
      matchesSemantics(
        isTextField: true,
        hasSetTextAction: true,
        hasTapAction: true,
        label: 'Amount',
        value: _eur('24.00'),
      ),
    );
    handle.dispose();
  });

  testWidgets('RU: the sheet renders without overflow', (tester) async {
    await _open(
      tester,
      repo: FakeExpenseRepository(),
      locale: const Locale('ru'),
    );
    expect(find.text('НОВЫЙ РАСХОД'), findsOneWidget);
    expect(find.text('Сохранить и добавить ещё'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

String _weekday(DateTime day) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day.weekday - 1];
