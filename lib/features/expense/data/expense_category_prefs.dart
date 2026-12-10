import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/expense_category.dart';

/// Device-local memory of the category last saved in Add expense (#516,
/// `expense.lastCategory`), so the next sheet opens on it. Food on first
/// use.
class ExpenseCategoryPrefs {
  const ExpenseCategoryPrefs();

  static const key = 'expense.lastCategory';

  Future<ExpenseCategory> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(key);
      return stored == null
          ? ExpenseCategory.food
          : ExpenseCategory.fromDbValue(stored);
    } catch (_) {
      // Unreadable prefs (or an unknown value) must never block the sheet.
      return ExpenseCategory.food;
    }
  }

  Future<void> write(ExpenseCategory category) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, category.dbValue);
    } catch (_) {
      // Remembering the category is a nicety; saving the expense is not
      // blocked by it.
    }
  }
}
