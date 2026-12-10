import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/expense_category.dart';
import '../widgets/expense_category_style.dart';
import '../widgets/expense_labels.dart';

/// Phones shorter than this (logical px) get the one-row, scrolling grid.
const expenseCompactGridBelow = 800.0;

/// The 7 category tiles (#516): a 4-column grid of 58-tall tiles, or — on a
/// short phone — one horizontally scrolling row. Selected: the category
/// color at .18 as the fill and a 1.5 px border in that color.
class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    required this.selected,
    required this.onSelect,
    required this.popTrigger,
    super.key,
  });

  final ExpenseCategory selected;
  final ValueChanged<ExpenseCategory> onSelect;

  /// Bumps on every pick (a suggestion too), so the chosen tile pops once.
  final int popTrigger;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < expenseCompactGridBelow;
    Widget tile(ExpenseCategory c, {double? width}) => SizedBox(
      width: width,
      height: 58,
      child: _CategoryTile(
        category: c,
        isSelected: c == selected,
        popTrigger: popTrigger,
        onTap: () => onSelect(c),
      ),
    );

    return Semantics(
      container: true,
      label: context.l10n.expense_categoryHeader,
      child: compact
          ? SizedBox(
              height: 58,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ExpenseCategory.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 7),
                itemBuilder: (_, i) =>
                    tile(ExpenseCategory.values[i], width: 84),
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - 3 * 7) / 4;
                return Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final c in ExpenseCategory.values)
                      tile(c, width: width),
                  ],
                );
              },
            ),
    );
  }
}

class _CategoryTile extends StatefulWidget {
  const _CategoryTile({
    required this.category,
    required this.isSelected,
    required this.popTrigger,
    required this.onTap,
  });

  final ExpenseCategory category;
  final bool isSelected;
  final int popTrigger;
  final VoidCallback onTap;

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  // 1 → .93 → 1 over 220 ms.
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: .93), weight: 40),
    TweenSequenceItem(tween: Tween(begin: .93, end: 1), weight: 60),
  ]).animate(CurvedAnimation(parent: _pop, curve: Curves.easeOut));

  @override
  void didUpdateWidget(_CategoryTile old) {
    super.didUpdateWidget(old);
    final picked =
        widget.isSelected &&
        (!old.isSelected || old.popTrigger != widget.popTrigger);
    if (picked && !MediaQuery.disableAnimationsOf(context)) {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = expenseSheetColor(widget.category);
    final label = expenseCategoryLabel(context.l10n, widget.category);
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: widget.isSelected,
      label: label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: ScaleTransition(
        scale: _scale,
        child: Material(
          color: widget.isSelected
              ? AppColors.tint(color, .18)
              : AppColors.tint(AppColors.background, .6),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.cardRadius,
            side: BorderSide(
              color: widget.isSelected ? color : AppColors.hairline,
              width: 1.5,
            ),
          ),
          child: InkWell(
            key: Key('expense-category-${widget.category.dbValue}'),
            onTap: widget.onTap,
            borderRadius: AppRadius.cardRadius,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  expenseCategoryArt(widget.category),
                  width: 22,
                  height: 22,
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: AppTypography.chipLabel.copyWith(
                    fontSize: 10.5,
                    letterSpacing: -.1,
                    color: widget.isSelected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
