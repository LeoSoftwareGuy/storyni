import 'package:equatable/equatable.dart';

/// Strips the time and the zone: a calendar day as a UTC midnight, so day
/// maths never meets a DST off-by-one (create-memory spec § 9).
DateTime dayOnly(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

/// A whole-day count since the epoch — a cheap, DST-proof ordering key.
int dayNumber(DateTime date) =>
    dayOnly(date).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

DateTime addDays(DateTime date, int days) =>
    DateTime.utc(date.year, date.month, date.day + days);

/// A first and last day, inclusive, always in order.
class DayRange extends Equatable {
  DayRange(DateTime a, DateTime b)
    : start = dayNumber(a) <= dayNumber(b) ? dayOnly(a) : dayOnly(b),
      end = dayNumber(a) <= dayNumber(b) ? dayOnly(b) : dayOnly(a);

  final DateTime start;
  final DateTime end;

  int get lengthInDays => dayNumber(end) - dayNumber(start) + 1;

  bool contains(DateTime day) {
    final n = dayNumber(day);
    return n >= dayNumber(start) && n <= dayNumber(end);
  }

  @override
  List<Object?> get props => [start, end];
}

/// What one tap does to the picked days.
class TapResult extends Equatable {
  const TapResult({this.start, this.end, this.swapped = false});

  final DateTime? start;
  final DateTime? end;

  /// The second tap came before the first, so the two traded places.
  final bool swapped;

  @override
  List<Object?> get props => [start, end, swapped];
}

/// Tap, then tap (spec § 3): the first tap is the start, the second the
/// end, the same day twice a one-day memory. A second tap before the first
/// swaps them — never an error. A tap while a range is committed starts a
/// new one.
TapResult applyDayTap({
  required DateTime? start,
  required DateTime? end,
  required DateTime day,
}) {
  final tapped = dayOnly(day);
  if (start == null || end != null) return TapResult(start: tapped);
  if (dayNumber(tapped) < dayNumber(start)) {
    return TapResult(start: tapped, end: dayOnly(start), swapped: true);
  }
  return TapResult(start: dayOnly(start), end: tapped);
}

enum QuickPick { today, thisWeekend, oneWeek, twoWeeks, oneMonth }

/// The range a quick pick gives (spec § 3). [base] is the picked start day,
/// or [today] when nothing is picked yet. `today` always means [today].
DayRange quickPickRange(
  QuickPick pick, {
  required DateTime base,
  required DateTime today,
}) {
  final day = dayOnly(base);
  switch (pick) {
    case QuickPick.today:
      return DayRange(today, today);
    case QuickPick.thisWeekend:
      // Sat–Sun containing the base, else the next one after it.
      final weekday = day.weekday;
      final saturday = switch (weekday) {
        DateTime.sunday => addDays(day, -1),
        DateTime.saturday => day,
        _ => addDays(day, DateTime.saturday - weekday),
      };
      return DayRange(saturday, addDays(saturday, 1));
    case QuickPick.oneWeek:
      return DayRange(day, addDays(day, 6));
    case QuickPick.twoWeeks:
      return DayRange(day, addDays(day, 13));
    case QuickPick.oneMonth:
      // Same date next month, minus a day (Apr 1 → Apr 30). A short next
      // month clamps (Jan 31 → Feb 28/29).
      final lastOfNext = DateTime.utc(day.year, day.month + 2, 0).day;
      final next = DateTime.utc(
        day.year,
        day.month + 1,
        day.day > lastOfNext ? lastOfNext : day.day,
      );
      return DayRange(day, addDays(next, -1));
  }
}

/// Whether [start]…[end] is exactly what [pick] gives from [base], so the
/// chip shows as selected.
bool matchesQuickPick(
  QuickPick pick, {
  required DateTime today,
  required DateTime? start,
  required DateTime? end,
}) {
  if (start == null || end == null) return false;
  // Chips act from the start day, so that is the base to compare against.
  return quickPickRange(pick, base: start, today: today) ==
      DayRange(start, end);
}
