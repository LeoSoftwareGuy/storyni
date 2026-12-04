import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/expense_category.dart';
import 'expense_category_style.dart';
import 'expense_labels.dart';
import 'expense_money_format.dart';

/// "By category" section: one bar row per category, sorted descending. The
/// bar is proportional to the largest category (`docs/design/README.md`
/// § 8); the label is the category's share of the memory's total, so the
/// labels add up to about 100 % (#482: "Transport 89 %, Food 11 %", not
/// "100 %, 13 %").
class ExpenseCategoryBreakdown extends StatelessWidget {
  const ExpenseCategoryBreakdown({required this.totals, super.key});

  /// Category → total, descending (see `ExpenseListState.categoryTotalsSorted`).
  final List<MapEntry<ExpenseCategory, double>> totals;

  @override
  Widget build(BuildContext context) {
    final maxTotal = totals.isEmpty
        ? 0.0
        : totals.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final sum = totals.fold(0.0, (total, e) => total + e.value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in totals) ...[
          _CategoryRow(
            category: entry.key,
            amount: entry.value,
            maxTotal: maxTotal,
            sum: sum,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.amount,
    required this.maxTotal,
    required this.sum,
  });

  final ExpenseCategory category;
  final double amount;
  final double maxTotal;

  /// Every category's total together — the memory's total spent.
  final double sum;

  @override
  Widget build(BuildContext context) {
    final proportion = maxTotal <= 0 ? 0.0 : (amount / maxTotal).clamp(0, 1);
    final percent = sum <= 0 ? 0 : (amount / sum * 100).round();
    final color = expenseCategoryColor(category);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: expenseCategoryTint(category),
                borderRadius: BorderRadius.circular(7),
              ),
              child: Icon(
                expenseCategoryIcon(category),
                size: 12,
                color: color,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                expenseCategoryLabel(context.l10n, category),
                style: AppTypography.chipLabel,
              ),
            ),
            Text('$percent%', style: AppTypography.mono),
            // An amount is never cut off; it scales down to fit the column
            // ("1 234,50 €" in RU/ET, spec 4t).
            SizedBox(
              width: 50,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  formatEuro(amount, context.l10n.localeName),
                  textAlign: TextAlign.right,
                  style: AppTypography.headlineSerif.copyWith(fontSize: 15),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Padding(
          padding: const EdgeInsets.only(left: 31),
          child: ClipRRect(
            borderRadius: AppRadius.pillRadius,
            child: LinearProgressIndicator(
              value: proportion.toDouble(),
              minHeight: 5,
              backgroundColor: AppColors.surfaceBorder,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
      ],
    );
  }
}
