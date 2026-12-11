import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/expense_summary_entity.dart';

/// `Day 4 · Wed` chips instead of a calendar (Add expense v2): compact, 36
/// tall, bleeding to the sheet's edges and scrolling sideways. The selected
/// chip is kept centred — on open, on a memory switch and on tap (a jump
/// under reduce motion).
class ExpenseDayRow extends StatefulWidget {
  const ExpenseDayRow({
    required this.trip,
    required this.selected,
    required this.today,
    required this.onSelect,
    this.edgeInset = 0,
    super.key,
  });

  /// The sheet's side padding, so the row can run to the screen edge and
  /// still line up with the rest at rest.
  final double edgeInset;

  final ExpenseSummaryEntity trip;
  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onSelect;

  /// A day as a screen reader says it: "Day 4, Wed, Dec 9, today".
  static String semanticLabel(
    AppLocalizations l10n,
    ExpenseSummaryEntity trip,
    DateTime day,
    DateTime today,
  ) {
    final n = trip.dayNumberOf(day) ?? 1;
    final date = DateFormat.MMMEd(l10n.localeName).format(day);
    final isToday = DateUtils.isSameDay(day, today);
    return [
      l10n.plan_dayN(n),
      date,
      if (isToday) l10n.common_today.toLowerCase(),
    ].join(', ');
  }

  @override
  State<ExpenseDayRow> createState() => _ExpenseDayRowState();
}

class _ExpenseDayRowState extends State<ExpenseDayRow> {
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _centre();
  }

  @override
  void didUpdateWidget(ExpenseDayRow old) {
    super.didUpdateWidget(old);
    if (old.trip.tripId != widget.trip.tripId ||
        !DateUtils.isSameDay(old.selected, widget.selected)) {
      _centre();
    }
  }

  void _centre() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _selectedKey.currentContext;
      if (!mounted || ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: .5,
        curve: Curves.easeOut,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 260),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final days = widget.trip.days;
    return Semantics(
      container: true,
      label: l10n.expense_dayGroup,
      child: SizedBox(
        height: 36,
        // A SingleChildScrollView (not a lazy list) so the selected chip is
        // always built and can be centred.
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // Bleeds past the sheet's side padding; the first and last chip
          // still start inside it.
          padding: EdgeInsets.symmetric(horizontal: widget.edgeInset),
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final day in days) ...[
                if (day != days.first) const SizedBox(width: 6),
                _DayChip(
                  key: DateUtils.isSameDay(day, widget.selected)
                      ? _selectedKey
                      : ValueKey(day),
                  label:
                      '${l10n.plan_dayN(widget.trip.dayNumberOf(day) ?? 1)}'
                      ' · ${DateFormat.E(l10n.localeName).format(day)}',
                  semantic: ExpenseDayRow.semanticLabel(
                    l10n,
                    widget.trip,
                    day,
                    widget.today,
                  ),
                  isSelected: DateUtils.isSameDay(day, widget.selected),
                  onTap: () => widget.onSelect(day),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.semantic,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final String label;
  final String semantic;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        button: true,
        inMutuallyExclusiveGroup: true,
        checked: isSelected,
        label: semantic,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: isSelected
              ? AppColors.tint(AppColors.primary, .16)
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
              color: isSelected
                  ? AppColors.tint(AppColors.primary, .55)
                  : AppColors.hairline,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 36,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 11),
                child: Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTypography.chipLabel.copyWith(
                      fontSize: 12,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
