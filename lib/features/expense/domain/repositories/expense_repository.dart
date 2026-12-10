import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/expense_category.dart';
import '../entities/expense_entity.dart';
import '../entities/expense_summary_entity.dart';

abstract interface class ExpenseRepository {
  /// One row per memory (trip_card_view + expense_summary_view), for the
  /// "Your spending" list.
  Future<Either<Failure, List<ExpenseSummaryEntity>>> getSummaries();

  /// Every expense of one trip, for the tapped-row detail drill-down, the
  /// memory selector's validation and the sheet's suggestions.
  Future<Either<Failure, List<ExpenseEntity>>> getExpensesForTrip(
    String tripId,
  );

  /// [title] may be empty (the description is optional since #516);
  /// [amountCents] is integer cents, converted to `numeric(10,2)` only at
  /// the database edge.
  Future<Either<Failure, ExpenseEntity>> addExpense({
    required String tripId,
    required String title,
    required int amountCents,
    required ExpenseCategory category,
    required DateTime spentOn,
  });

  /// Edit expense (#516) — may also move it to another memory.
  Future<Either<Failure, ExpenseEntity>> updateExpense({
    required String id,
    required String tripId,
    required String title,
    required int amountCents,
    required ExpenseCategory category,
    required DateTime spentOn,
  });

  /// A real delete (#516). The sheet holds the deleted expense in memory so
  /// its Undo can [restoreExpense] it.
  Future<Either<Failure, void>> deleteExpense(String id);

  /// Undo of [deleteExpense]: re-inserts [expense] with its original id.
  Future<Either<Failure, ExpenseEntity>> restoreExpense(ExpenseEntity expense);
}
