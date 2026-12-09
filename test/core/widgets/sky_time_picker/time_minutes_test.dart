import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/sky_time_picker/time_minutes.dart';

void main() {
  test('minutes wrap past midnight both ways', () {
    expect(wrapMinutes(1440), 0);
    expect(wrapMinutes(-1), 1439);
    expect(wrapMinutes(1439 + 5), 4);
  });

  test('TimeOfDay round-trips', () {
    expect(minutesOf(const TimeOfDay(hour: 21, minute: 40)), 1300);
    expect(timeOfMinutes(1300), const TimeOfDay(hour: 21, minute: 40));
    expect(timeOfMinutes(-1), const TimeOfDay(hour: 23, minute: 59));
  });

  test('periods follow the spec\'s thresholds', () {
    expect(periodOf(0), TimePeriod.night);
    expect(periodOf(4 * 60 + 59), TimePeriod.night);
    expect(periodOf(5 * 60), TimePeriod.dawn);
    expect(periodOf(7 * 60), TimePeriod.morning);
    expect(periodOf(11 * 60 + 30), TimePeriod.midday);
    expect(periodOf(14 * 60), TimePeriod.afternoon);
    expect(periodOf(17 * 60 + 30), TimePeriod.goldenHour);
    expect(periodOf(20 * 60), TimePeriod.night);
  });

  test('the 12-hour clock shows 12 for midnight and noon', () {
    expect(displayHour(0, use24h: false), 12);
    expect(displayHour(12 * 60, use24h: false), 12);
    expect(displayHour(13 * 60, use24h: false), 1);
    expect(displayHour(13 * 60, use24h: true), 13);
  });

  test('a typed 12-hour hour keeps AM / PM', () {
    // 9:30 PM, type 12 → 12:30 PM; type 3 → 3:30 PM.
    final nine = 21 * 60 + 30;
    expect(withTypedHour(nine, 12, use24h: false), 12 * 60 + 30);
    expect(withTypedHour(nine, 3, use24h: false), 15 * 60 + 30);
    // 9:30 AM, type 12 → 00:30.
    expect(withTypedHour(9 * 60 + 30, 12, use24h: false), 30);
  });

  test('AM / PM shifts by 12 h and nothing else', () {
    expect(withMeridiem(9 * 60 + 15, pm: true), 21 * 60 + 15);
    expect(withMeridiem(21 * 60 + 15, pm: false), 9 * 60 + 15);
    expect(withMeridiem(9 * 60 + 15, pm: false), 9 * 60 + 15);
  });
}
