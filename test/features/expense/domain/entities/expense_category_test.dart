import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/expense/domain/entities/expense_category.dart';

void main() {
  group('ExpenseCategory (#486)', () {
    test('Food and Drinks are separate categories', () {
      expect(ExpenseCategory.fromDbValue('food'), ExpenseCategory.food);
      expect(ExpenseCategory.fromDbValue('drinks'), ExpenseCategory.drinks);
      expect(ExpenseCategory.values.take(2), [
        ExpenseCategory.food,
        ExpenseCategory.drinks,
      ]);
    });

    test('the old food_drinks value reads as Food', () {
      expect(ExpenseCategory.fromDbValue('food_drinks'), ExpenseCategory.food);
    });

    test('every category round-trips through its DB value', () {
      for (final category in ExpenseCategory.values) {
        expect(ExpenseCategory.fromDbValue(category.dbValue), category);
      }
    });
  });
}
