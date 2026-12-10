import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/expense/domain/entities/expense_summary_entity.dart';

import '../../fakes/fake_expense_repository.dart';

void main() {
  // A 3-day memory: 10–12 June 2026.
  final memory = buildExpenseSummaryEntity(
    startDate: DateTime(2026, 6, 10),
    durationDays: 3,
  );

  group('days', () {
    test('endDate is the last day', () {
      expect(memory.endDate, DateTime(2026, 6, 12));
    });

    test('days lists every day of the memory', () {
      expect(memory.days, [
        DateTime(2026, 6, 10),
        DateTime(2026, 6, 11),
        DateTime(2026, 6, 12),
      ]);
    });

    test('an undated memory has no days', () {
      expect(buildExpenseSummaryEntity(durationDays: null).days, isEmpty);
    });

    test('dayNumberOf counts from 1, across a month end', () {
      final long = buildExpenseSummaryEntity(
        startDate: DateTime(2026, 6, 29),
        durationDays: 5,
      );
      expect(long.dayNumberOf(DateTime(2026, 6, 29)), 1);
      expect(long.dayNumberOf(DateTime(2026, 7, 3)), 5);
    });
  });

  group('defaultDay (#516)', () {
    test('happening now → today (time of day dropped)', () {
      expect(
        memory.defaultDay(DateTime(2026, 6, 11, 18, 30)),
        DateTime(2026, 6, 11),
      );
    });

    test('first and last day count as happening now', () {
      expect(
        memory.defaultDay(DateTime(2026, 6, 10, 7)),
        DateTime(2026, 6, 10),
      );
      expect(
        memory.defaultDay(DateTime(2026, 6, 12, 23, 59)),
        DateTime(2026, 6, 12),
      );
    });

    test('a past memory → its last day', () {
      expect(memory.defaultDay(DateTime(2026, 9, 1)), DateTime(2026, 6, 12));
    });

    test('an upcoming memory → its first day', () {
      expect(memory.defaultDay(DateTime(2026, 5, 1)), DateTime(2026, 6, 10));
    });

    test('an undated memory → today', () {
      final undated = buildExpenseSummaryEntity(durationDays: null);
      expect(
        undated.defaultDay(DateTime(2026, 5, 1, 9)),
        DateTime(2026, 5, 1),
      );
    });
  });

  group('defaultTrip (#516)', () {
    final past = buildExpenseSummaryEntity(
      tripId: 'past',
      startDate: DateTime(2026, 1, 1),
      durationDays: 3,
    );
    final now = buildExpenseSummaryEntity(
      tripId: 'now',
      startDate: DateTime(2026, 6, 9),
      durationDays: 5,
    );
    final laterNow = buildExpenseSummaryEntity(
      tripId: 'laterNow',
      startDate: DateTime(2026, 6, 11),
      durationDays: 2,
    );
    final today = DateTime(2026, 6, 11, 12);

    test('the memory happening now wins', () {
      expect(
        ExpenseSummaryEntity.defaultTrip([past, now], today)?.tripId,
        'now',
      );
    });

    test('with several happening, the latest start wins', () {
      expect(
        ExpenseSummaryEntity.defaultTrip([now, laterNow, past], today)?.tripId,
        'laterNow',
      );
    });

    test('none happening → the first (most recent) memory', () {
      expect(
        ExpenseSummaryEntity.defaultTrip([past], DateTime(2027))?.tripId,
        'past',
      );
    });

    test('no memories → null', () {
      expect(ExpenseSummaryEntity.defaultTrip(const [], today), isNull);
    });
  });
}
