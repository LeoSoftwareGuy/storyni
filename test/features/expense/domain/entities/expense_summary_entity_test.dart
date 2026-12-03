import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_expense_repository.dart';

void main() {
  group('defaultSpentOn (#486)', () {
    // A 3-day memory: 10–12 June 2026.
    final memory = buildExpenseSummaryEntity(
      startDate: DateTime(2026, 6, 10),
      durationDays: 3,
    );

    test('endDate is the last day', () {
      expect(memory.endDate, DateTime(2026, 6, 12));
    });

    test('happening now → today (time of day dropped)', () {
      expect(
        memory.defaultSpentOn(DateTime(2026, 6, 11, 18, 30)),
        DateTime(2026, 6, 11),
      );
    });

    test('first and last day count as happening now', () {
      expect(
        memory.defaultSpentOn(DateTime(2026, 6, 10, 7)),
        DateTime(2026, 6, 10),
      );
      expect(
        memory.defaultSpentOn(DateTime(2026, 6, 12, 23, 59)),
        DateTime(2026, 6, 12),
      );
    });

    test('a past memory → its first day', () {
      expect(
        memory.defaultSpentOn(DateTime(2026, 9, 1)),
        DateTime(2026, 6, 10),
      );
    });

    test('an upcoming memory → its first day', () {
      expect(
        memory.defaultSpentOn(DateTime(2026, 5, 1)),
        DateTime(2026, 6, 10),
      );
    });

    test('an undated memory → today', () {
      final undated = buildExpenseSummaryEntity(durationDays: null);
      expect(
        undated.defaultSpentOn(DateTime(2026, 5, 1, 9)),
        DateTime(2026, 5, 1),
      );
    });
  });
}
