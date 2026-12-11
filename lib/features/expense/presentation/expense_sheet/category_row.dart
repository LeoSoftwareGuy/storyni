import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/expense_category.dart';
import '../widgets/expense_category_style.dart';
import '../widgets/expense_labels.dart';

/// All seven categories in one row of 44 × 44 icon buttons (Add expense v2).
/// Only the selected one shows its name, 3 px under its button: centred on
/// it, clamped inside the row so "Accommodation" never clips, sliding 160 ms
/// when the choice changes.
class CategoryRow extends StatelessWidget {
  const CategoryRow({
    required this.selected,
    required this.onSelect,
    super.key,
  });

  static const buttonSize = 44.0;
  static const _labelGap = 3.0;
  static const labelHeight = 16.0;

  /// Button row plus the label under it.
  static const height = buttonSize + _labelGap + labelHeight;

  final ExpenseCategory selected;
  final ValueChanged<ExpenseCategory> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = expenseCategoryLabel(l10n, selected);
    final color = expenseSheetColor(selected);
    final style = AppTypography.chipLabel.copyWith(
      fontSize: 11,
      color: color,
      fontWeight: FontWeight.w500,
    );
    final reduce = MediaQuery.disableAnimationsOf(context);
    final scaler = MediaQuery.textScalerOf(context);

    return Semantics(
      container: true,
      label: l10n.expense_categoryHeader,
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final painter = TextPainter(
              text: TextSpan(text: label, style: style),
              textDirection: Directionality.of(context),
              textScaler: scaler,
              maxLines: 1,
            )..layout();
            final labelWidth = painter.width;
            final count = ExpenseCategory.values.length;
            // 44 × 44, shrinking only on a phone narrower than 340 pt.
            final size = (width / count).clamp(0.0, buttonSize);
            final gap = (width - count * size) / (count - 1);
            final index = ExpenseCategory.values.indexOf(selected);
            final centre = index * (size + gap) + size / 2;
            final left = (centre - labelWidth / 2).clamp(
              0.0,
              (width - labelWidth).clamp(0.0, double.infinity),
            );
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final c in ExpenseCategory.values)
                      _CategoryButton(
                        category: c,
                        isSelected: c == selected,
                        size: size,
                        onTap: () => onSelect(c),
                      ),
                  ],
                ),
                AnimatedPositioned(
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  left: left,
                  top: buttonSize + _labelGap,
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      key: const Key('expense-category-label'),
                      maxLines: 1,
                      softWrap: false,
                      style: style,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton({
    required this.category,
    required this.isSelected,
    required this.size,
    required this.onTap,
  });

  final ExpenseCategory category;
  final bool isSelected;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = expenseSheetColor(category);
    final label = expenseCategoryLabel(context.l10n, category);
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Opacity(
        opacity: isSelected ? 1 : .7,
        child: Material(
          color: isSelected ? AppColors.tint(color, .18) : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            // An inset ring: the border is drawn inside the 44 × 44.
            side: isSelected
                ? BorderSide(color: color, width: 1.5, strokeAlign: -1)
                : BorderSide.none,
          ),
          child: InkWell(
            key: Key('expense-category-${category.dbValue}'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: size,
              height: size,
              child: Center(
                child: SvgPicture.asset(
                  expenseCategoryArt(category),
                  width: isSelected ? 22 : 20,
                  height: isSelected ? 22 : 20,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
