import '../../domain/entities/expense_entity.dart';

/// How the Add / Edit expense sheet closed (#516), so the screen below can
/// say so: "✓ Added to Long overdue Bali", or "Bintang ×2 deleted · Undo".
sealed class ExpenseSheetResult {
  const ExpenseSheetResult();
}

/// "Save" or "Save changes". The row flashes in the Expenses list.
final class ExpenseSheetSaved extends ExpenseSheetResult {
  const ExpenseSheetSaved({
    required this.expense,
    required this.tripName,
    required this.wasEdit,
    required this.totalCents,
  });

  final ExpenseEntity expense;
  final String tripName;
  final bool wasEdit;

  /// The memory's total after this save, in cents — the toast's "total €126.88".
  final int totalCents;
}

/// The row was deleted.
final class ExpenseSheetDeleted extends ExpenseSheetResult {
  const ExpenseSheetDeleted({required this.expense});

  final ExpenseEntity expense;
}
