import 'package:equatable/equatable.dart';

import 'expense_category.dart';
import 'expense_entity.dart';

/// A chip under the description field: something already bought on this
/// memory, with the category it was last logged under (#516).
class ExpenseSuggestion extends Equatable {
  const ExpenseSuggestion({required this.description, required this.category});

  final String description;
  final ExpenseCategory category;

  /// Up to [limit] suggestions from a memory's [expenses]: unique
  /// descriptions (ignoring case and spacing), most recently logged first,
  /// each with the category of its latest use. Blank descriptions never
  /// make a suggestion.
  static List<ExpenseSuggestion> from(
    List<ExpenseEntity> expenses, {
    int limit = 5,
  }) {
    final recentFirst = [...expenses]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final seen = <String>{};
    final out = <ExpenseSuggestion>[];
    for (final expense in recentFirst) {
      final text = expense.title.trim();
      if (text.isEmpty || !seen.add(text.toLowerCase())) continue;
      out.add(ExpenseSuggestion(description: text, category: expense.category));
      if (out.length == limit) break;
    }
    return out;
  }

  @override
  List<Object?> get props => [description, category];
}
