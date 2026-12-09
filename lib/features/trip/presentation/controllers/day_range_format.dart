import 'package:intl/intl.dart';

import 'day_range.dart';

/// "Apr 1" for one day, "Apr 1 – May 3" otherwise — the floating drag label.
String formatRangeShort(String locale, DayRange range) {
  final format = DateFormat.MMMd(locale);
  final start = format.format(range.start);
  if (range.lengthInDays == 1) return start;
  return '$start – ${format.format(range.end)}';
}

/// "Apr 1 – May 3, 2026" in the Dates field; both years when the range
/// crosses New Year.
String formatRangeFull(String locale, DayRange range) {
  final withYear = DateFormat.yMMMd(locale);
  if (range.lengthInDays == 1) return withYear.format(range.start);
  if (range.start.year != range.end.year) {
    return '${withYear.format(range.start)} – ${withYear.format(range.end)}';
  }
  final monthDay = DateFormat.MMMd(locale);
  return '${monthDay.format(range.start)} – ${withYear.format(range.end)}';
}
