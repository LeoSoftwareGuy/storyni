/// The 7 fixed expense categories (docs/data-model.md,
/// `expenses_category_check`). Order is the category-chip order; Food and
/// Drinks were one "Food & Drinks" category until #486.
enum ExpenseCategory {
  food('food', 'Food'),
  drinks('drinks', 'Drinks'),
  transport('transport', 'Transport'),
  accommodation('accommodation', 'Accommodation'),
  activities('activities', 'Activities'),
  shopping('shopping', 'Shopping'),
  other('other', 'Other');

  const ExpenseCategory(this.dbValue, this.displayName);

  final String dbValue;
  final String displayName;

  /// The old `food_drinks` value (before #486's migration moved it to
  /// `food`) still reads as Food, so a row cached or written by an older
  /// build never fails to load.
  static ExpenseCategory fromDbValue(String value) => value == 'food_drinks'
      ? food
      : values.firstWhere((c) => c.dbValue == value);
}
