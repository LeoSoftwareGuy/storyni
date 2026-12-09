import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';
import 'calendar_metrics.dart';

/// "April" + a mono "2026" — the month's name above its grid, and (on a
/// background) the sticky one over the scroller.
class CalendarMonthHeader extends StatelessWidget {
  const CalendarMonthHeader({
    required this.month,
    required this.localeName,
    this.background,
    super.key,
  });

  final DateTime month;
  final String localeName;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final name = DateFormat.MMMM(localeName).format(month);
    final label = DateFormat.yMMMM(localeName).format(month);
    return Semantics(
      header: true,
      label: label,
      excludeSemantics: true,
      child: Container(
        height: CalendarMetrics.headerHeight,
        color: background,
        alignment: Alignment.bottomLeft,
        padding: const EdgeInsets.only(left: 6, bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              toBeginningOfSentenceCase(name, localeName),
              style: AppTypography.serif(
                fontSize: 17,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${month.year}',
              style: AppTypography.mono.copyWith(
                fontSize: 10,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
