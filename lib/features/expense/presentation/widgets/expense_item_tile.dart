import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/expense_entity.dart';
import 'expense_category_style.dart';
import 'expense_labels.dart';
import 'expense_money_format.dart';

/// One row of the selected memory's itemized expense list — zebra striped,
/// "DAY N · CATEGORY" subtitle (`docs/design/README.md` § 8, "ALL EXPENSES").
/// A tap opens it in the Edit expense sheet (#516); a row just saved flashes
/// primary at .28 back to its own fill over 1.4 s (a static highlight under
/// reduce motion).
class ExpenseItemTile extends StatelessWidget {
  const ExpenseItemTile({
    required this.expense,
    required this.dayNumber,
    required this.isEven,
    this.onTap,
    this.isHighlighted = false,
    super.key,
  });

  final ExpenseEntity expense;

  /// 1-based day-of-trip for [expense.spentOn]; null when the memory has no
  /// start date to compute it from.
  final int? dayNumber;
  final bool isEven;
  final VoidCallback? onTap;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final category = expenseCategoryLabel(l10n, expense.category);
    final title = expense.title.trim().isEmpty ? category : expense.title;
    final baseFill = isEven ? AppColors.tint(AppColors.surface, .55) : null;
    final flash = AppColors.tint(AppColors.primary, .28);

    Widget row(Color? fill) => Container(
      color: fill,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: expenseCategoryTint(expense.category),
              borderRadius: AppRadius.badgeRadius,
            ),
            child: Icon(
              expenseCategoryIcon(expense.category),
              size: 14,
              color: expenseCategoryColor(expense.category),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyEmphasis,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  (dayNumber == null
                          ? category
                          : '${l10n.plan_dayN(dayNumber!)} · $category')
                      .toUpperCase(),
                  style: AppTypography.mono,
                ),
              ],
            ),
          ),
          Text(
            formatEuro(expense.amount, l10n.localeName),
            style: AppTypography.headlineSerif.copyWith(fontSize: 16),
          ),
        ],
      ),
    );

    final Widget body;
    if (!isHighlighted) {
      body = row(baseFill);
    } else if (MediaQuery.disableAnimationsOf(context)) {
      body = row(flash);
    } else {
      body = TweenAnimationBuilder<Color?>(
        tween: ColorTween(begin: flash, end: baseFill ?? Colors.transparent),
        duration: const Duration(milliseconds: 1400),
        curve: Curves.easeOut,
        builder: (context, color, _) => row(color),
      );
    }

    if (onTap == null) return body;
    return Semantics(
      button: true,
      label: l10n.expense_rowSemantic(
        title,
        formatEuro(expense.amount, l10n.localeName),
      ),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: Key('expense-row-${expense.id}'),
        onTap: onTap,
        child: body,
      ),
    );
  }
}
