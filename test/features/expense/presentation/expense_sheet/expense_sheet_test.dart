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
import 'package:traviato/features/expense/presentation/expense_sheet/expense_sheet.dart';
import 'package:traviato/features/expense/presentation/expense_sheet/memory_switcher.dart';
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
  double width = 402,
  double height = 874,
}) async {
  setScreenSize(tester, width: width, height: height);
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

String? _price(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('expense-amount'))).data;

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
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('an empty amount cannot be saved: it shows the error and writes '
      'nothing', (tester) async {
    final repo = FakeExpenseRepository();
    await _open(tester, repo: repo);

    expect(_price(tester), '0');
    await _save(tester);

    expect(find.text('Enter an amount above € 0'), findsOneWidget);
    expect(repo.lastAddExpenseArgs, isNull);
    expect(find.byKey(const Key('expense-save')), findsOneWidget);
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
    expect(
      find.text('✓ Added to Long overdue Bali · total €34.50'),
      findsOneWidget,
    );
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
    expect(
      find.descendant(
        of: find.byType(MemorySwitcher),
        matching: find.textContaining('€'),
      ),
      findsNothing,
    ); // v2: no totals
    expect(
      find.descendant(
        of: find.byType(MemorySwitcher),
        matching: find.textContaining('€'),
      ),
      findsNothing,
    ); // v2: no totals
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
    expect(_price(tester), '0');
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
    testWidgets('stays open, toasts inside, keeps category/day/memory', (
      tester,
    ) async {
      final repo = FakeExpenseRepository();
      await _open(tester, repo: repo);

      await tester.tap(find.byKey(const Key('expense-category-shopping')));
      await tester.pump();
      await _type(tester, '9');
      await tester.tap(find.byKey(const Key('expense-save-another')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(_price(tester), '0'); // price cleared
      expect(
        find.text('✓ Added to Long overdue Bali · total €19'),
        findsOneWidget,
      ); // 10 + 9
      expect(find.byKey(const Key('expense-save')), findsOneWidget);

      await _type(tester, '1');
      await tester.tap(find.byKey(const Key('expense-save-another')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text('✓ Added to Long overdue Bali · total €20'),
        findsOneWidget,
      );
      expect(repo.lastAddExpenseArgs!['category'], ExpenseCategory.shopping);
      expect(repo.lastAddExpenseArgs!['tripId'], 'bali');

      // The toast leaves after 2.4 s (no timer is left running).
      await tester.pump(const Duration(milliseconds: 2600));
      await tester.pumpAndSettle();
    });
  });

  group('the light save', () {
    testWidgets('the price drops away, then the sheet closes with the toast', (
      tester,
    ) async {
      await _open(tester, repo: FakeExpenseRepository());
      await _type(tester, '2 4 . 5');
      expect(find.text('24.5'), findsOneWidget); // exactly as typed

      await tester.tap(find.byKey(const Key('expense-save')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      final fading = tester.widget<Opacity>(
        find
            .ancestor(of: find.text('24.5'), matching: find.byType(Opacity))
            .first,
      );
      expect(fading.opacity, lessThan(1));
      await _letToastShow(tester);
      expect(
        find.text('✓ Added to Long overdue Bali · total €34.50'),
        findsOneWidget,
      );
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

    testWidgets('reduce motion: fades, still saves', (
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
      await _settle(tester);

      expect(repo.lastAddExpenseArgs!['amountCents'], 2450);
      expect(find.byKey(const Key('expense-save')), findsNothing);
    });

    testWidgets('a failed write keeps the sheet and what was typed', (
      tester,
    ) async {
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

    testWidgets('opens on the row and saves the change', (
      tester,
    ) async {
      final repo = FakeExpenseRepository();
      await _open(tester, repo: repo, editing: row);

      expect(find.text('EDIT EXPENSE'), findsOneWidget);
      expect(find.byKey(const Key('expense-trash')), findsNothing);
      expect(find.text('Bintang ×2'), findsOneWidget);
      expect(find.text('6.50'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
      expect(find.text('Save & add another'), findsNothing);

      // 6.50 → 9.
      final hold = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('expense-key-del'))),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await hold.up();
      await tester.pump();
      await _type(tester, '9');

      await tester.tap(find.byKey(const Key('expense-save')));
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

    testWidgets('confirming deletes and offers Undo', (tester) async {
      final repo = FakeExpenseRepository();
      await _open(tester, repo: repo, editing: row);

      await tester.tap(find.byKey(const Key('expense-delete')));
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

  testWidgets('every control is at least 44 × 44 (keys 52, save 50)', (
    tester,
  ) async {
    await _open(tester, repo: FakeExpenseRepository());
    for (final key in const [
      'expense-key-1',
      'expense-key-del',
      'expense-category-food',
      'expense-category-other',
      'expense-memory-chip',
      'expense-save',
      'expense-save-another',
      'expense-cancel',
    ]) {
      final size = tester.getSize(find.byKey(Key(key)));
      expect(size.width, greaterThanOrEqualTo(44), reason: key);
      expect(size.height, greaterThanOrEqualTo(44), reason: key);
    }
    expect(tester.getSize(find.byKey(const Key('expense-key-5'))).height, 52);
    expect(tester.getSize(find.byKey(const Key('expense-save'))).height, 50);
  });

  testWidgets('only the selected category shows its name', (tester) async {
    await _open(tester, repo: FakeExpenseRepository());
    final label = find.byKey(const Key('expense-category-label'));
    expect(label, findsOneWidget);
    expect(tester.widget<Text>(label).data, 'Food');
    await tester.tap(find.byKey(const Key('expense-category-accommodation')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(label).data, 'Accommodation');
    // Clamped inside the row, never clipped by the screen.
    final box = tester.getRect(label);
    expect(box.left, greaterThanOrEqualTo(0));
    expect(box.right, lessThanOrEqualTo(402));
  });

  testWidgets('the name field swaps the keypad for the phone keyboard', (
    tester,
  ) async {
    await _open(tester, repo: FakeExpenseRepository());
    expect(find.byKey(const Key('expense-key-1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('expense-description')));
    await tester.pump();
    expect(find.byKey(const Key('expense-key-1')), findsNothing);
    expect(find.byKey(const Key('expense-save')), findsNothing);

    // Done on the keyboard brings them back.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('expense-key-1')), findsOneWidget);
    expect(find.byKey(const Key('expense-save')), findsOneWidget);
  });

  testWidgets('a short phone (375 × 667) fits with no overflow', (
    tester,
  ) async {
    await _open(
      tester,
      repo: FakeExpenseRepository(),
      width: 375,
      height: 667,
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(const Key('expense-key-5'))).height, 44);
    final save = tester.getRect(find.byKey(const Key('expense-save')));
    expect(save.bottom, lessThanOrEqualTo(667));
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
    expect(find.text('Сохранить и добавить ещё'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

String _weekday(DateTime day) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day.weekday - 1];
