import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/presentation_failure_exception.dart';
import '../../../analytics/domain/analytics_event.dart';
import '../../../analytics/presentation/controllers/analytics_consent_controller.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import '../controllers/expense_list_controller.dart';
import '../providers/expense_providers.dart';

final addExpenseMutation = Mutation<ExpenseEntity>();
final updateExpenseMutation = Mutation<ExpenseEntity>();
final deleteExpenseMutation = Mutation<void>();

Future<ExpenseEntity> runAddExpense({
  required WidgetRef ref,
  required String tripId,
  required String title,
  required int amountCents,
  required ExpenseCategory category,
  required DateTime spentOn,
}) {
  return addExpenseMutation.run(ref, (tsx) async {
    final repo = tsx.get(expenseRepositoryProvider);
    final controller = tsx.get(expenseListControllerProvider.notifier);
    final result = await repo.addExpense(
      tripId: tripId,
      title: title,
      amountCents: amountCents,
      category: category,
      spentOn: spentOn,
    );
    return result.fold(
      (failure) => throw PresentationFailureException(failure),
      (expense) {
        controller.applyExpenseAdded(expense);
        tsx
            .get(analyticsConsentControllerProvider.notifier)
            .track(AnalyticsEvent.expenseAdded);
        return expense;
      },
    );
  });
}

/// Edit expense (#516): [before] is the row as it was, so the totals move by
/// the difference (or between memories when the memory changed).
Future<ExpenseEntity> runUpdateExpense({
  required WidgetRef ref,
  required ExpenseEntity before,
  required String tripId,
  required String title,
  required int amountCents,
  required ExpenseCategory category,
  required DateTime spentOn,
}) {
  return updateExpenseMutation.run(ref, (tsx) async {
    final repo = tsx.get(expenseRepositoryProvider);
    final controller = tsx.get(expenseListControllerProvider.notifier);
    final result = await repo.updateExpense(
      id: before.id,
      tripId: tripId,
      title: title,
      amountCents: amountCents,
      category: category,
      spentOn: spentOn,
    );
    return result.fold(
      (failure) => throw PresentationFailureException(failure),
      (after) {
        controller.applyExpenseUpdated(before, after);
        return after;
      },
    );
  });
}

/// Real delete (#516) — the toast can offer Undo, which re-inserts it.
Future<void> runDeleteExpense({
  required WidgetRef ref,
  required ExpenseEntity expense,
}) {
  return deleteExpenseMutation.run(ref, (tsx) async {
    final repo = tsx.get(expenseRepositoryProvider);
    final controller = tsx.get(expenseListControllerProvider.notifier);
    final result = await repo.deleteExpense(expense.id);
    result.fold(
      (failure) => throw PresentationFailureException(failure),
      (_) => controller.applyExpenseDeleted(expense),
    );
  });
}
