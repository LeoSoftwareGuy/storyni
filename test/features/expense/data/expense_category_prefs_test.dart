import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/features/expense/data/expense_category_prefs.dart';
import 'package:traviato/features/expense/domain/entities/expense_category.dart';

void main() {
  test('first use opens on Food', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await const ExpenseCategoryPrefs().read(), ExpenseCategory.food);
  });

  test('an old saved food_drinks reads as Food', () async {
    SharedPreferences.setMockInitialValues({
      ExpenseCategoryPrefs.key: 'food_drinks',
    });
    expect(await const ExpenseCategoryPrefs().read(), ExpenseCategory.food);
  });

  test('every category survives being remembered', () async {
    for (final category in ExpenseCategory.values) {
      SharedPreferences.setMockInitialValues({
        ExpenseCategoryPrefs.key: category.dbValue,
      });
      expect(await const ExpenseCategoryPrefs().read(), category);
    }
  });
}
