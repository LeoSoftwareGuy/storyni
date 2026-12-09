import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/trip/presentation/controllers/day_range.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

void main() {
  group('DayRange', () {
    test('sorts its ends and counts days inclusively', () {
      final range = DayRange(d(2026, 5, 3), d(2026, 4, 1));
      expect(range.start, d(2026, 4, 1));
      expect(range.end, d(2026, 5, 3));
      expect(range.lengthInDays, 33);
    });

    test('a single day is one day long', () {
      expect(DayRange(d(2026, 4, 1), d(2026, 4, 1)).lengthInDays, 1);
    });

    test('counts across a DST change without drifting', () {
      // Local times either side of a spring-forward weekend.
      final range = DayRange(DateTime(2026, 3, 28), DateTime(2026, 3, 30));
      expect(range.lengthInDays, 3);
    });
  });

  group('applyDayTap', () {
    test('first tap is the start', () {
      final r = applyDayTap(start: null, end: null, day: d(2026, 4, 1));
      expect(r.start, d(2026, 4, 1));
      expect(r.end, isNull);
    });

    test('second tap is the end', () {
      final r = applyDayTap(
        start: d(2026, 4, 1),
        end: null,
        day: d(2026, 4, 9),
      );
      expect(r.end, d(2026, 4, 9));
      expect(r.swapped, isFalse);
    });

    test('the same day twice is a one-day memory', () {
      final r = applyDayTap(
        start: d(2026, 4, 1),
        end: null,
        day: d(2026, 4, 1),
      );
      expect(r.start, d(2026, 4, 1));
      expect(r.end, d(2026, 4, 1));
    });

    test('a second tap before the first swaps the two', () {
      final r = applyDayTap(
        start: d(2026, 4, 10),
        end: null,
        day: d(2026, 4, 2),
      );
      expect(r.start, d(2026, 4, 2));
      expect(r.end, d(2026, 4, 10));
      expect(r.swapped, isTrue);
    });

    test('a tap on a committed range starts a new one', () {
      final r = applyDayTap(
        start: d(2026, 4, 1),
        end: d(2026, 4, 5),
        day: d(2026, 6, 1),
      );
      expect(r.start, d(2026, 6, 1));
      expect(r.end, isNull);
    });
  });

  group('quickPickRange', () {
    final today = d(2026, 4, 8); // a Wednesday

    test('today is today, whatever the base', () {
      final r = quickPickRange(
        QuickPick.today,
        base: d(2026, 7, 1),
        today: today,
      );
      expect(r, DayRange(today, today));
    });

    test('weekend after a weekday base is the coming Sat–Sun', () {
      final r = quickPickRange(
        QuickPick.thisWeekend,
        base: today,
        today: today,
      );
      expect(r, DayRange(d(2026, 4, 11), d(2026, 4, 12)));
    });

    test('weekend containing a Sunday base is that Sat–Sun', () {
      final r = quickPickRange(
        QuickPick.thisWeekend,
        base: d(2026, 4, 12),
        today: today,
      );
      expect(r, DayRange(d(2026, 4, 11), d(2026, 4, 12)));
    });

    test('1 week and 2 weeks run from the base', () {
      expect(
        quickPickRange(QuickPick.oneWeek, base: d(2026, 4, 1), today: today),
        DayRange(d(2026, 4, 1), d(2026, 4, 7)),
      );
      expect(
        quickPickRange(QuickPick.twoWeeks, base: d(2026, 4, 1), today: today),
        DayRange(d(2026, 4, 1), d(2026, 4, 14)),
      );
    });

    test('1 month from Apr 1 ends Apr 30', () {
      expect(
        quickPickRange(QuickPick.oneMonth, base: d(2026, 4, 1), today: today),
        DayRange(d(2026, 4, 1), d(2026, 4, 30)),
      );
    });

    test('1 month from Jan 31 clamps to the end of February', () {
      expect(
        quickPickRange(QuickPick.oneMonth, base: d(2026, 1, 31), today: today),
        DayRange(d(2026, 1, 31), d(2026, 2, 27)),
      );
    });

    test('a quick pick uses the start day when one is picked', () {
      // The caller passes start as base; matches then compares from it.
      expect(
        matchesQuickPick(
          QuickPick.oneWeek,
          today: today,
          start: d(2026, 9, 1),
          end: d(2026, 9, 7),
        ),
        isTrue,
      );
      expect(
        matchesQuickPick(
          QuickPick.oneWeek,
          today: today,
          start: d(2026, 9, 1),
          end: d(2026, 9, 8),
        ),
        isFalse,
      );
    });
  });
}
