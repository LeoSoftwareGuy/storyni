import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/expense/domain/entities/expense_category.dart';
import 'package:traviato/features/expense/domain/entities/expense_suggestion.dart';

import '../../fakes/fake_expense_repository.dart';

void main() {
  test(
    'unique descriptions, most recent first, with their latest category',
    () {
      final suggestions = ExpenseSuggestion.from([
        buildExpenseEntity(
          id: '1',
          title: 'Coffee',
          category: ExpenseCategory.other,
          createdAt: DateTime(2026, 1, 1),
        ),
        buildExpenseEntity(
          id: '2',
          title: 'Taxi to airport',
          category: ExpenseCategory.transport,
          createdAt: DateTime(2026, 1, 2),
        ),
        buildExpenseEntity(
          id: '3',
          title: ' coffee ',
          category: ExpenseCategory.food,
          createdAt: DateTime(2026, 1, 3),
        ),
      ]);

      expect(suggestions.map((s) => s.description), [
        'coffee',
        'Taxi to airport',
      ]);
      expect(suggestions.first.category, ExpenseCategory.food);
    },
  );

  test('blank descriptions never make a suggestion', () {
    expect(
      ExpenseSuggestion.from([
        buildExpenseEntity(id: '1', title: ''),
        buildExpenseEntity(id: '2', title: '   '),
      ]),
      isEmpty,
    );
  });

  test('at most 5', () {
    final many = [
      for (var i = 0; i < 9; i++)
        buildExpenseEntity(
          id: '$i',
          title: 'Item $i',
          createdAt: DateTime(2026, 1, 1 + i),
        ),
    ];
    final suggestions = ExpenseSuggestion.from(many);
    expect(suggestions, hasLength(5));
    expect(suggestions.first.description, 'Item 8');
  });
}
