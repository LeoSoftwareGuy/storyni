import 'package:flutter/material.dart';

import '../../l10n/context_l10n.dart';
import '../../l10n/l10n_dates.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import 'time_minutes.dart';

/// Now · Morning · Noon · Evening · Night: a 5-column grid of 48 px tiles
/// (spec § 2). The tile matching the current time shows as selected.
class QuickPicksGrid extends StatelessWidget {
  const QuickPicksGrid({
    required this.selected,
    required this.use24h,
    required this.onPick,
    super.key,
  });

  /// The tile that equals the current time; null while untimed.
  final TimeQuickPick? selected;
  final bool use24h;
  final ValueChanged<TimeQuickPick> onPick;

  String _label(AppLocalizations l10n, TimeQuickPick pick) => switch (pick) {
    TimeQuickPick.now => l10n.timePicker_quickNow,
    TimeQuickPick.morning => l10n.timePicker_quickMorning,
    TimeQuickPick.noon => l10n.timePicker_quickNoon,
    TimeQuickPick.evening => l10n.timePicker_quickEvening,
    TimeQuickPick.night => l10n.timePicker_quickNight,
  };

  /// "09:00", or "9 am" on a 12-hour clock; Now shows ◷.
  String _time(String locale, TimeQuickPick pick) {
    final minutes = pick.minutes;
    if (minutes == null) return '◷';
    final text = L10nDates.clock(
      locale,
      use24h: use24h,
    ).format(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));
    return use24h ? text : text.replaceFirst(':00', '').toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      container: true,
      label: l10n.timePicker_quickGroup,
      child: Row(
        children: [
          for (final pick in TimeQuickPick.values) ...[
            Expanded(
              child: _Tile(
                label: _label(l10n, pick),
                time: _time(l10n.localeName, pick),
                semanticLabel: pick.minutes == null
                    ? _label(l10n, pick)
                    : '${_label(l10n, pick)}, ${_time(l10n.localeName, pick)}',
                selected: pick == selected,
                onTap: () => onPick(pick),
              ),
            ),
            if (pick != TimeQuickPick.values.last) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.time,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String time;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected
                ? AppColors.tint(AppColors.primary, .18)
                : AppColors.tint(AppColors.background, .6),
            border: Border.all(
              color: selected
                  ? AppColors.tint(AppColors.primary, .55)
                  : AppColors.surfaceBorder,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.chipLabel.copyWith(
                  fontSize: 12,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                time,
                maxLines: 1,
                style: AppTypography.mono.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 0,
                  color: AppColors.tint(color, .75),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
