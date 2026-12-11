import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/features/expense/domain/entities/expense_category.dart';
import 'package:traviato/features/expense/presentation/controllers/expense_sort_mode.dart';
import 'package:traviato/features/expense/presentation/expense_sheet/expense_sheet.dart';
import 'package:traviato/features/expense/presentation/pages/expense_compare_page.dart';
import 'package:traviato/features/expense/presentation/pages/expenses_page.dart';
import 'package:traviato/features/expense/presentation/providers/expense_providers.dart';
import 'package:traviato/features/expense/presentation/widgets/expense_compare_verdict.dart';
import 'package:traviato/features/expense/presentation/widgets/expense_labels.dart';
import 'package:traviato/features/expense/presentation/widgets/expense_money_format.dart';
import 'package:traviato/l10n/app_localizations.dart';

import '../../../helpers/localized_app.dart';
import '../fakes/fake_expense_repository.dart';

final _en = lookupAppLocalizations(const Locale('en'));
final _ru = lookupAppLocalizations(const Locale('ru'));

FakeExpenseRepository _repo() => FakeExpenseRepository()
  ..summariesResult = Right([
    buildExpenseSummaryEntity(
      tripId: 't1',
      tripName: 'Riga',
      place: 'Latvia',
      durationDays: 3,
      totalAmount: 1234.5,
      itemCount: 2,
    ),
    buildExpenseSummaryEntity(
      tripId: 't2',
      tripName: 'Tartu',
      place: null,
      durationDays: 1,
      totalAmount: 80,
      itemCount: 1,
    ),
  ])
  ..expensesForTripResult = Right([
    buildExpenseEntity(id: 'e1', amount: 1200),
    buildExpenseEntity(
      id: 'e2',
      title: 'Bus',
      amount: 34.5,
      category: ExpenseCategory.transport,
    ),
  ]);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('money', () {
    test('English keeps its format; Russian puts the euro last', () {
      expect(formatEuro(1234.5, 'en'), '€1,234.50');
      expect(formatEuro(42, 'en'), '€42');
      expect(formatEuro(1234.5, 'ru'), '1 234,50 €');
    });

    test('typed amounts accept a decimal comma and grouping spaces', () {
      expect(parseEuroAmount('12,50'), 12.5);
      expect(parseEuroAmount('12.50'), 12.5);
      expect(parseEuroAmount(' 1 234,50 '), 1234.5);
      expect(parseEuroAmount('1 234,5'), 1234.5);
      expect(parseEuroAmount(''), isNull);
      expect(parseEuroAmount('abc'), isNull);
    });
  });

  test('every category and sort mode has a distinct label per language', () {
    for (final l10n in [_en, _ru]) {
      expect(
        {for (final c in ExpenseCategory.values) expenseCategoryLabel(l10n, c)},
        hasLength(ExpenseCategory.values.length),
      );
      expect(
        {for (final m in ExpenseSortMode.values) expenseSortLabel(l10n, m)},
        hasLength(ExpenseSortMode.values.length),
      );
    }
    for (final c in ExpenseCategory.values) {
      expect(expenseCategoryLabel(_en, c), c.displayName);
    }
  });

  test('verdict reads in Russian with names quoted and euro last', () {
    final a = buildExpenseSummaryEntity(
      tripId: 'a',
      tripName: 'Рига',
      durationDays: 2,
      totalAmount: 300,
    );
    final b = buildExpenseSummaryEntity(
      tripId: 'b',
      tripName: 'Тарту',
      durationDays: 2,
      totalAmount: 200,
    );
    expect(
      buildCompareVerdict(l10n: _ru, a: a, b: b),
      'Событие «Рига» обошлось на 100 € дороже, и в день тоже уходило '
      'на 50 € больше. «Тарту» — дешевле в пересчёте на день.',
    );
  });

  testWidgets('Expenses overview reads in Russian', (tester) async {
    setScreenSize(tester, height: 2400);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [expenseRepositoryProvider.overrideWithValue(_repo())],
        child: localizedApp(
          locale: const Locale('ru'),
          home: const ExpensesPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('РАСХОДЫ'), findsOneWidget);
    expect(find.text('Сравнить'), findsOneWidget);
    expect(find.text('Сначала новые'), findsOneWidget);
    expect(find.text('2 ИЗ 2'), findsOneWidget);
    expect(find.text('1 234,50 €'), findsWidgets);
    expect(find.text('3 дн. · 2 записи'), findsOneWidget);
    expect(find.text('ПО КАТЕГОРИЯМ'), findsOneWidget);
    expect(find.text('Еда'), findsWidgets);
    expect(find.text('Bus'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final locale in const [Locale('en'), Locale('ru')]) {
    testWidgets('Expenses and Compare lay out without overflow at 360pt in '
        '${locale.languageCode}', (tester) async {
      setScreenSize(tester, height: 2400);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [expenseRepositoryProvider.overrideWithValue(_repo())],
          child: localizedApp(locale: locale, home: const ExpensesPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [expenseRepositoryProvider.overrideWithValue(_repo())],
          child: localizedApp(locale: locale, home: const ExpenseComparePage()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Riga'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tartu'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  // iPhone SE (375 × 667) and Pro Max (430 × 932): the "+ Expense" header
  // pill and the 7 category chips (#486).
  for (final locale in const [Locale('en'), Locale('ru')]) {
    for (final size in const [Size(375, 667), Size(430, 932)]) {
      testWidgets('header pill and add-expense sheet fit at '
          '${size.width.toInt()}pt in ${locale.languageCode} (#486)', (
        tester,
      ) async {
        setScreenSize(tester, width: size.width, height: size.height);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [expenseRepositoryProvider.overrideWithValue(_repo())],
            child: localizedApp(locale: locale, home: const ExpensesPage()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('expenses-add-expense')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('expense-category-drinks')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('expense-category-label')), findsOneWidget);
      });
    }
  }
  testWidgets('add-expense sheet saves an amount typed on the keypad in '
      'Russian (#516)', (tester) async {
    final repo = FakeExpenseRepository()
      ..addExpenseResult = Right(buildExpenseEntity(amount: 12.5));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [expenseRepositoryProvider.overrideWithValue(repo)],
        child: localizedApp(
          locale: const Locale('ru'),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => ExpenseSheet.show(
                  context,
                  trips: [buildExpenseSummaryEntity(tripId: 't1')],
                  initialTripId: 't1',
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

    expect(find.text('Сохранить и добавить ещё'), findsOneWidget);
    for (final key in ['1', '2', '.', '5']) {
      await tester.tap(find.byKey(Key('expense-key-$key')));
    }
    await tester.pump();
    await tester.tap(find.byKey(const Key('expense-save')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    expect(repo.lastAddExpenseArgs?['amountCents'], 1250);
  });
}
