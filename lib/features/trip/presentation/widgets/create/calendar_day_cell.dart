import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../controllers/day_range.dart';
import 'calendar_metrics.dart';
import 'calendar_shown.dart';

/// One day of the range calendar: the soft band, the circle behind the
/// number and — on a committed range — the two grab handles. Pure paint:
/// the calendar's pointer handling does the gestures, so a cell only
/// exposes its semantics.
class CalendarDayCell extends StatelessWidget {
  const CalendarDayCell({
    required this.day,
    required this.column,
    required this.isFirstOfMonth,
    required this.isLastOfMonth,
    required this.range,
    required this.pendingStart,
    required this.showHandles,
    required this.activeHandle,
    required this.isToday,
    required this.semanticLabel,
    required this.onTap,
    this.semanticActions = const {},
    super.key,
  });

  final DateTime day;

  /// 0–6 across the week row, in the locale's week order.
  final int column;
  final bool isFirstOfMonth;
  final bool isLastOfMonth;
  final DayRange? range;

  /// A first tap waiting for its second: a lone cap, no band.
  final DateTime? pendingStart;
  final bool showHandles;
  final RangeSide? activeHandle;
  final bool isToday;
  final String semanticLabel;
  final VoidCallback onTap;
  final Map<CustomSemanticsAction, VoidCallback> semanticActions;

  @override
  Widget build(BuildContext context) {
    final r = range;
    final n = dayNumber(day);
    final isStart = r != null && n == dayNumber(r.start);
    final isEnd = r != null && n == dayNumber(r.end);
    final isPending = pendingStart != null && n == dayNumber(pendingStart!);
    final inRange = r != null && r.contains(day);
    final isCap = isStart || isEnd || isPending;
    final bandLeft = inRange && !isStart;
    final bandRight = inRange && !isEnd;
    final isWeekend =
        day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;

    final Color textColor = isCap
        ? AppColors.background
        : inRange
        ? AppColors.textPrimary
        : isWeekend
        ? AppColors.textMuted
        : AppColors.textSecondary;

    return Semantics(
      button: true,
      selected: inRange || isPending,
      label: semanticLabel,
      onTap: onTap,
      customSemanticsActions: semanticActions,
      excludeSemantics: true,
      child: SizedBox(
        height: CalendarMetrics.rowHeight,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (bandLeft || bandRight)
              Positioned.fill(
                child: Row(
                  children: [
                    Expanded(
                      child: _Band(
                        show: bandLeft,
                        roundOuter: column == 0 || isFirstOfMonth,
                        isLeft: true,
                      ),
                    ),
                    Expanded(
                      child: _Band(
                        show: bandRight,
                        roundOuter: column == 6 || isLastOfMonth,
                        isLeft: false,
                      ),
                    ),
                  ],
                ),
              ),
            _Cap(
              label: '${day.day}',
              textColor: textColor,
              filled: isCap,
              halo:
                  (isStart && activeHandle == RangeSide.start) ||
                  (isEnd && activeHandle == RangeSide.end),
              isToday: isToday,
            ),
            if (showHandles && isStart)
              _Handle(
                dx: -25,
                active: activeHandle == RangeSide.start,
              ),
            if (showHandles && isEnd)
              _Handle(
                dx: 16,
                active: activeHandle == RangeSide.end,
              ),
          ],
        ),
      ),
    );
  }
}

class _Band extends StatelessWidget {
  const _Band({
    required this.show,
    required this.roundOuter,
    required this.isLeft,
  });

  final bool show;
  final bool roundOuter;
  final bool isLeft;

  @override
  Widget build(BuildContext context) {
    if (!show) return const SizedBox.shrink();
    const radius = Radius.circular(CalendarMetrics.bandRadius);
    return Align(
      child: Container(
        height: CalendarMetrics.bandHeight,
        decoration: BoxDecoration(
          color: AppColors.tint(AppColors.accentPurple, .34),
          borderRadius: !roundOuter
              ? BorderRadius.zero
              : isLeft
              ? const BorderRadius.horizontal(left: radius)
              : const BorderRadius.horizontal(right: radius),
        ),
      ),
    );
  }
}

class _Cap extends StatelessWidget {
  const _Cap({
    required this.label,
    required this.textColor,
    required this.filled,
    required this.halo,
    required this.isToday,
  });

  final String label;
  final Color textColor;
  final bool filled;
  final bool halo;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: CalendarMetrics.capSize,
      height: CalendarMetrics.capSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? AppColors.primary : null,
        boxShadow: halo
            ? [
                BoxShadow(
                  color: AppColors.tint(AppColors.primary, .35),
                  spreadRadius: 4,
                ),
              ]
            : null,
      ),
      foregroundDecoration: isToday
          ? BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.tint(AppColors.primaryLight, .75),
                width: 1.5,
              ),
            )
          : null,
      // Day numbers stop growing at 1.3× so they stay inside the circle.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Text(
              label,
              style: AppTypography.chipLabel.copyWith(
                fontSize: 14,
                fontWeight: filled ? FontWeight.w600 : FontWeight.w500,
                color: textColor,
              ),
            ),
            if (isToday)
              Positioned(
                bottom: 3,
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled
                        ? AppColors.background
                        : AppColors.primaryLight,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle({required this.dx, required this.active});

  final double dx;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(dx, 0),
      child: AnimatedScale(
        scale: active ? 1.25 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: 9,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.textPrimary,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.background, width: 2),
            boxShadow: const [
              BoxShadow(
                color: AppColors.paperDropShadow,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 2; i++) ...[
                if (i == 1) const SizedBox(width: 1.5),
                Container(
                  width: 1,
                  height: 10,
                  color: AppColors.tint(AppColors.background, .4),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
