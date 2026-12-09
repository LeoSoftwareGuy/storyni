import 'package:flutter/material.dart';

/// A time of day as minutes since midnight (0 … 1439), the unit the sky
/// dial and the big time field both work in.
const minutesPerDay = 1440;

/// Wraps [minutes] into 0 … 1439, so − at 00:00 gives 23:59 and + at 23:59
/// gives 00:00.
int wrapMinutes(int minutes) =>
    ((minutes % minutesPerDay) + minutesPerDay) % minutesPerDay;

int minutesOf(TimeOfDay time) => time.hour * 60 + time.minute;

TimeOfDay timeOfMinutes(int minutes) {
  final m = wrapMinutes(minutes);
  return TimeOfDay(hour: m ~/ 60, minute: m % 60);
}

/// The part of the day a time falls in, for the period line under the big
/// time (spec § 2).
enum TimePeriod { dawn, morning, midday, afternoon, goldenHour, night }

TimePeriod periodOf(int minutes) {
  final h = wrapMinutes(minutes) / 60;
  if (h < 5) return TimePeriod.night;
  if (h < 7) return TimePeriod.dawn;
  if (h < 11.5) return TimePeriod.morning;
  if (h < 14) return TimePeriod.midday;
  if (h < 17.5) return TimePeriod.afternoon;
  if (h < 20) return TimePeriod.goldenHour;
  return TimePeriod.night;
}

/// The hour as the big field shows it: 0–23, or 1–12 on a 12-hour clock.
int displayHour(int minutes, {required bool use24h}) {
  final h = wrapMinutes(minutes) ~/ 60;
  if (use24h) return h;
  return h % 12 == 0 ? 12 : h % 12;
}

bool isPm(int minutes) => wrapMinutes(minutes) ~/ 60 >= 12;

/// The minutes for a typed hour [value] (1–12 on a 12-hour clock, where the
/// current AM/PM is kept) with the minute of [minutes] unchanged.
int withTypedHour(int minutes, int value, {required bool use24h}) {
  final m = wrapMinutes(minutes) % 60;
  final hour = use24h ? value : (value % 12) + (isPm(minutes) ? 12 : 0);
  return hour * 60 + m;
}

int withTypedMinute(int minutes, int value) =>
    (wrapMinutes(minutes) ~/ 60) * 60 + value;

/// AM / PM shifts by 12 h and leaves the clock face alone.
int withMeridiem(int minutes, {required bool pm}) {
  final m = wrapMinutes(minutes);
  if (pm && m < 720) return m + 720;
  if (!pm && m >= 720) return m - 720;
  return m;
}

/// The quick pick tiles (spec § 2). [now] has no fixed time: it is the
/// current minute, exact.
enum TimeQuickPick {
  now(null),
  morning(540),
  noon(720),
  evening(1140),
  night(1320);

  const TimeQuickPick(this.minutes);

  /// Minutes since midnight, or null for [now].
  final int? minutes;
}
