import 'package:equatable/equatable.dart';

import 'expense_category.dart';

/// One expense row for a memory (Figma "expenses" / "add expenses").
class ExpenseEntity extends Equatable {
  const ExpenseEntity({
    required this.id,
    required this.tripId,
    required this.title,
    required this.amount,
    required this.category,
    required this.spentOn,
    required this.createdAt,
  });

  final String id;
  final String tripId;

  /// The description — empty when the user left it out (#516).
  final String title;
  final double amount;
  final ExpenseCategory category;
  final DateTime spentOn;
  final DateTime createdAt;

  /// [amount] as integer cents (#516) — totals' deltas never add doubles.
  int get amountCents => (amount * 100).round();

  /// A row with the edited fields replaced (Edit expense, #516).
  ExpenseEntity copyWith({
    String? tripId,
    String? title,
    double? amount,
    ExpenseCategory? category,
    DateTime? spentOn,
  }) => ExpenseEntity(
    id: id,
    tripId: tripId ?? this.tripId,
    title: title ?? this.title,
    amount: amount ?? this.amount,
    category: category ?? this.category,
    spentOn: spentOn ?? this.spentOn,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => [
    id,
    tripId,
    title,
    amount,
    category,
    spentOn,
    createdAt,
  ];
}
