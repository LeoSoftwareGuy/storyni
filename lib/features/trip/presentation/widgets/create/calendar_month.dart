import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:intl/intl.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../controllers/day_range.dart';
import 'calendar_day_cell.dart';
import 'calendar_metrics.dart';
import 'calendar_month_header.dart';
import 'calendar_shown.dart';

/// How many week rows a month needs when its first day sits in column
/// [lead].
int monthRowCount(DateTime month, int lead) {
  final days = DateTime.utc(month.year, month.month + 1, 0).day;
  return (lead + days + 6) ~/ 7;
}

/// The column (0–6) of a month's first day for a week starting on
/// [firstDayOfWeek] (0 = Sunday, as `MaterialLocalizations` counts).
int monthLead(DateTime month, int firstDayOfWeek) =>
    (month.weekday % 7 - firstDayOfWeek + 7) % 7;

/// A month's name and day grid. The grid is plain rows (a month is at most
/// 42 cells), so the calendar can map a pointer to a day by arithmetic on
/// [bodyKey]'s box rather than by hit-testing widgets.
class CalendarMonth extends StatelessWidget {
  const CalendarMonth({
    required this.month,
    required this.firstDayOfWeek,
    required this.bodyKey,
    required this.start,
    required this.end,
    required this.drag,
    required this.today,
    required this.onTapDay,
    required this.onNudge,
    super.key,
  });

  /// The month's first day, UTC.
  final DateTime month;
  final int firstDayOfWeek;
  final GlobalKey bodyKey;

  /// The committed range, or a lone [start] after a first tap.
  final DateTime? start;
  final DateTime? end;
  final ValueListenable<CalendarShown?> drag;
  final DateTime today;
  final ValueChanged<DateTime> onTapDay;
  final void Function(RangeSide side, int days) onNudge;

  String _label(
    BuildContext context,
    DateTime day,
    DayRange? range,
    DateTime? pending,
  ) {
    final l10n = context.l10n;
    final locale = l10n.localeName;
    final n = dayNumber(day);
    final buffer = StringBuffer(DateFormat.yMMMMEEEEd(locale).format(day));
    if (n == dayNumber(today)) buffer.write(l10n.createMemory_dayToday);
    if (range != null) {
      final isStart = n == dayNumber(range.start);
      final isEnd = n == dayNumber(range.end);
      if (isStart && isEnd) {
        buffer.write(l10n.createMemory_daySelectedOne);
      } else if (isStart) {
        buffer.write(l10n.createMemory_dayRangeStart);
      } else if (isEnd) {
        buffer.write(l10n.createMemory_dayRangeEnd);
      } else if (range.contains(day)) {
        buffer.write(l10n.createMemory_dayInRange);
      }
    } else if (pending != null && n == dayNumber(pending)) {
      buffer.write(l10n.createMemory_dayFirstPicked);
    }
    return buffer.toString();
  }

  Map<CustomSemanticsAction, VoidCallback> _actions(
    BuildContext context,
    DateTime day,
    DayRange? range,
  ) {
    if (range == null || drag.value != null) return const {};
    final l10n = context.l10n;
    final n = dayNumber(day);
    return {
      if (n == dayNumber(range.start)) ...{
        CustomSemanticsAction(
          label: l10n.createMemory_actionStartEarlier,
        ): () =>
            onNudge(RangeSide.start, -1),
        CustomSemanticsAction(label: l10n.createMemory_actionStartLater): () =>
            onNudge(RangeSide.start, 1),
      },
      if (n == dayNumber(range.end)) ...{
        CustomSemanticsAction(label: l10n.createMemory_actionEndEarlier): () =>
            onNudge(RangeSide.end, -1),
        CustomSemanticsAction(label: l10n.createMemory_actionEndLater): () =>
            onNudge(RangeSide.end, 1),
      },
    };
  }

  @override
  Widget build(BuildContext context) {
    final lead = monthLead(month, firstDayOfWeek);
    final rows = monthRowCount(month, lead);
    final daysInMonth = DateTime.utc(month.year, month.month + 1, 0).day;
    final committed = start != null && end != null
        ? DayRange(start!, end!)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CalendarMonthHeader(month: month, localeName: context.l10n.localeName),
        ValueListenableBuilder<CalendarShown?>(
          valueListenable: drag,
          builder: (context, shown, _) {
            final range = shown != null ? shown.range : committed;
            final pending = shown != null
                ? null
                : (committed == null ? start : null);
            final handles = shown != null ? shown.showHandles : range != null;
            return Column(
              key: bodyKey,
              children: [
                for (var row = 0; row < rows; row++)
                  Row(
                    children: [
                      for (var col = 0; col < 7; col++)
                        Expanded(
                          child: _cell(
                            context,
                            dayOfMonth: row * 7 + col - lead + 1,
                            daysInMonth: daysInMonth,
                            column: col,
                            range: range,
                            pending: pending,
                            handles: handles,
                            active: shown?.active,
                          ),
                        ),
                    ],
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _cell(
    BuildContext context, {
    required int dayOfMonth,
    required int daysInMonth,
    required int column,
    required DayRange? range,
    required DateTime? pending,
    required bool handles,
    required RangeSide? active,
  }) {
    if (dayOfMonth < 1 || dayOfMonth > daysInMonth) {
      return const SizedBox(height: CalendarMetrics.rowHeight);
    }
    final day = DateTime.utc(month.year, month.month, dayOfMonth);
    return CalendarDayCell(
      day: day,
      column: column,
      isFirstOfMonth: dayOfMonth == 1,
      isLastOfMonth: dayOfMonth == daysInMonth,
      range: range,
      pendingStart: pending,
      showHandles: handles,
      activeHandle: active,
      isToday: dayNumber(day) == dayNumber(today),
      semanticLabel: _label(context, day, range, pending),
      semanticActions: _actions(context, day, range),
      onTap: () => onTapDay(day),
    );
  }
}
