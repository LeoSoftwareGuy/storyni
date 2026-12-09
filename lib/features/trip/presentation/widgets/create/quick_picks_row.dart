import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_radius.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../controllers/day_range.dart';

/// Today · This weekend · 1 week · 2 weeks · 1 month. Scrolls sideways when
/// a language makes the labels longer.
class QuickPicksRow extends StatelessWidget {
  const QuickPicksRow({
    required this.start,
    required this.end,
    required this.today,
    required this.onPick,
    super.key,
  });

  final DateTime? start;
  final DateTime? end;
  final DateTime today;
  final ValueChanged<QuickPick> onPick;

  String _label(AppLocalizations l10n, QuickPick pick) => switch (pick) {
    QuickPick.today => l10n.createMemory_quickToday,
    QuickPick.thisWeekend => l10n.createMemory_quickWeekend,
    QuickPick.oneWeek => l10n.createMemory_quickWeek,
    QuickPick.twoWeeks => l10n.createMemory_quickTwoWeeks,
    QuickPick.oneMonth => l10n.createMemory_quickMonth,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final pick in QuickPick.values) ...[
            _QuickChip(
              label: _label(l10n, pick),
              selected: matchesQuickPick(
                pick,
                today: today,
                start: start,
                end: end,
              ),
              onTap: () => onPick(pick),
            ),
            if (pick != QuickPick.values.last)
              const SizedBox(width: AppSpacing.xs + 2),
          ],
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: label,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillRadius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10.5, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.surfaceBorder,
            ),
            borderRadius: AppRadius.pillRadius,
          ),
          child: Text(
            label,
            style: AppTypography.chipLabel.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: selected ? AppColors.background : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
