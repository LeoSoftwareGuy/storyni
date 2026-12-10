import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/async_error_retry_scaffold.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/expense_summary_entity.dart';
import '../controllers/expense_list_controller.dart';
import '../controllers/expense_list_state.dart';
import '../expense_sheet/expense_sheet.dart';
import '../widgets/expense_biggest_category_card.dart';
import '../widgets/expense_category_breakdown.dart';
import '../widgets/expense_empty_selection_panel.dart';
import '../widgets/expense_item_tile.dart';
import '../widgets/expense_load_more_row.dart';
import '../widgets/expense_sort_toggle.dart';
import '../widgets/expense_stats_strip.dart';
import '../widgets/expense_summary_tile.dart';

class ExpensesPage extends ConsumerWidget {
  const ExpensesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(expenseListControllerProvider);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.background50),
        child: SafeArea(
          child: expensesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => AsyncErrorRetryScaffold(
              message: presentationFailureMessage(error, context.l10n),
              onRetry: () => ref.invalidate(expenseListControllerProvider),
            ),
            data: (state) => _ExpensesContent(state: state),
          ),
        ),
      ),
    );
  }
}

class _ExpensesContent extends ConsumerWidget {
  const _ExpensesContent({required this.state});

  final ExpenseListState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(expenseListControllerProvider.notifier);
    final visible = state.visibleSummaries;
    final maxTotal = state.maxTotalAmount;
    final selected = state.selectedSummary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.base,
        AppSpacing.sm,
        AppSpacing.base,
        AppSpacing.xxl,
      ),
      children: [
        _ExpensesHeader(
          onCompareTap: () => context.pushNamed(RouteNames.expensesCompare),
          // Secondary on purpose (#486): the nav's balloon is the screen's
          // one primary action (create a memory).
          onAddExpenseTap: state.isEmpty
              ? null
              : () => ExpenseSheet.show(
                  context,
                  trips: state.summaries,
                  initialTripId: state.selectedTripId,
                ),
        ),
        if (state.isEmpty) ...[
          const SizedBox(height: AppSpacing.xxl),
          _NoExpensesYet(
            onCreateTap: () => context.pushNamed(RouteNames.createMemory),
          ),
        ] else ...[
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: notifier.setSearchQuery,
                  style: AppTypography.bodyInput,
                  decoration: InputDecoration(
                    hintText: context.l10n.expense_searchHint,
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ExpenseSortToggle(
                value: state.sortMode,
                onChanged: notifier.setSortMode,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n.expense_memoriesHeader.toUpperCase(),
                style: AppTypography.mono,
              ),
              Text(
                context.l10n
                    .expense_visibleOf(
                      visible.length,
                      state.matchingSummaries.length,
                    )
                    .toUpperCase(),
                style: AppTypography.mono,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                context.l10n.expense_noSearchMatch,
                style: AppTypography.chipLabel,
              ),
            )
          else
            for (final summary in visible) ...[
              ExpenseSummaryTile(
                summary: summary,
                maxTotal: maxTotal,
                isSelected: summary.tripId == state.selectedTripId,
                onTap: () => notifier.selectTrip(summary.tripId),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          if (state.hasMoreSummaries) ...[
            const SizedBox(height: AppSpacing.xs),
            ExpenseLoadMoreRow(
              label: context.l10n.expense_loadThreeMore,
              onTap: notifier.loadMoreSummaries,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          if (selected == null)
            const ExpenseEmptySelectionPanel()
          else
            _SelectedMemoryDetail(state: state, selected: selected),
        ],
      ],
    );
  }
}

class _ExpensesHeader extends StatelessWidget {
  const _ExpensesHeader({
    required this.onCompareTap,
    required this.onAddExpenseTap,
  });

  final VoidCallback onCompareTap;

  /// Null while there's no memory to add an expense to.
  final VoidCallback? onAddExpenseTap;

  @override
  Widget build(BuildContext context) {
    final onAddExpenseTap = this.onAddExpenseTap;
    return Row(
      children: [
        Expanded(
          child: Text(
            context.l10n.expense_eyebrow.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.mono,
          ),
        ),
        InkWell(
          onTap: onCompareTap,
          child: Text(
            context.l10n.expense_compareLink,
            style: AppTypography.chipLabel.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (onAddExpenseTap != null) ...[
          const SizedBox(width: AppSpacing.base),
          _AddExpensePill(onTap: onAddExpenseTap),
        ],
      ],
    );
  }
}

/// "+ Expense": a small tinted pill, so Add expense never competes with the
/// nav's balloon (#486).
class _AddExpensePill extends StatelessWidget {
  const _AddExpensePill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: context.l10n.expense_addExpense,
      excludeSemantics: true,
      child: InkWell(
        key: const Key('expenses-add-expense'),
        onTap: onTap,
        borderRadius: AppRadius.pillRadius,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            border: Border.all(color: AppColors.tint(AppColors.primary, .4)),
            borderRadius: AppRadius.pillRadius,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add, size: 16, color: AppColors.primary),
              const SizedBox(width: AppSpacing.xs),
              Text(
                context.l10n.expense_addShort,
                style: AppTypography.chipLabel.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoExpensesYet extends StatelessWidget {
  const _NoExpensesYet({required this.onCreateTap});

  final VoidCallback onCreateTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(
          Icons.receipt_long_outlined,
          color: AppColors.textTertiary,
          size: 40,
        ),
        const SizedBox(height: AppSpacing.base),
        Text(
          context.l10n.expense_emptyTitle,
          style: AppTypography.headlineSerif,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          context.l10n.expense_emptyBody,
          textAlign: TextAlign.center,
          style: AppTypography.chipLabel.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.lg),
        ElevatedButton(
          onPressed: onCreateTap,
          child: Text(context.l10n.home_emptyCta),
        ),
      ],
    );
  }
}

class _SelectedMemoryDetail extends ConsumerWidget {
  const _SelectedMemoryDetail({required this.state, required this.selected});

  final ExpenseListState state;
  final ExpenseSummaryEntity selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = selected.place == null
        ? selected.tripName.toUpperCase()
        : '${selected.tripName} · ${selected.place}'.toUpperCase();
    final dayCount = _distinctDayCount(state.selectedTripExpenses);

    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.surfaceBorder)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTypography.mono.copyWith(color: AppColors.primary),
            ),
            const SizedBox(height: AppSpacing.base),
            if (state.isLoadingSelectedTripExpenses)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: CircularProgressIndicator(),
                ),
              )
            else ...[
              ExpenseStatsStrip(
                totalAmount: selected.totalAmount,
                perDay: selected.perDay,
                durationDays: selected.durationDays,
              ),
              if (state.biggestCategory case final category?) ...[
                const SizedBox(height: AppSpacing.sm),
                ExpenseBiggestCategoryCard(
                  category: category,
                  amount: state.categoryTotals[category] ?? 0,
                  totalAmount: selected.totalAmount,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Text(
                context.l10n.expense_byCategory.toUpperCase(),
                style: AppTypography.mono,
              ),
              const SizedBox(height: AppSpacing.sm),
              ExpenseCategoryBreakdown(totals: state.categoryTotalsSorted),
              const SizedBox(height: AppSpacing.xl),
              // The heading gives way on narrow phones (iPhone SE, #486).
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.expense_allExpenses.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '${context.l10n.expense_itemCount(selected.itemCount)} · '
                            '${context.l10n.common_dayCount(dayCount)}'
                        .toUpperCase(),
                    style: AppTypography.mono,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: AppRadius.cardRadius,
                child: Column(
                  children: [
                    for (final (index, expense)
                        in state.visibleSelectedExpenses.indexed)
                      ExpenseItemTile(
                        expense: expense,
                        dayNumber: state.dayNumberFor(expense.spentOn),
                        isEven: index.isEven,
                        isHighlighted: state.highlightedExpenseId == expense.id,
                        onTap: () => ExpenseSheet.show(
                          context,
                          trips: state.summaries,
                          initialTripId: expense.tripId,
                          editing: expense,
                        ),
                      ),
                  ],
                ),
              ),
              if (state.hasMoreSelectedExpenses) ...[
                const SizedBox(height: AppSpacing.sm),
                ExpenseLoadMoreRow(
                  label: context.l10n.expense_loadMoreRemaining(
                    (state.selectedTripExpenses?.length ?? 0) -
                        state.visibleExpenseCount,
                  ),
                  onTap: ref
                      .read(expenseListControllerProvider.notifier)
                      .loadMoreExpenses,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  static int _distinctDayCount(List<ExpenseEntity>? expenses) =>
      expenses == null ? 0 : expenses.map((e) => e.spentOn).toSet().length;
}
