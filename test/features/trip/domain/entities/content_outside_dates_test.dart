import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/trip/domain/entities/content_outside_dates.dart';

void main() {
  group('ContentOutsideDates (#484)', () {
    final start = DateTime(2026, 4, 10);
    final end = DateTime(2026, 4, 14);

    test('nothing outside when every Journal day fits', () {
      final c = ContentOutsideDates.of(
        start: start,
        end: end,
        photoDays: [DateTime(2026, 4, 10), DateTime(2026, 4, 14, 23)],
        noteDays: [DateTime(2026, 4, 12)],
      );
      expect(c.isEmpty, isTrue);
      expect(c.days, isEmpty);
    });

    test('counts photos and notes outside, with their days in order', () {
      final c = ContentOutsideDates.of(
        start: start,
        end: end,
        photoDays: [
          DateTime(2026, 4, 9),
          DateTime(2026, 4, 9),
          DateTime(2026, 4, 11),
          DateTime(2026, 4, 15),
        ],
        noteDays: [DateTime(2026, 4, 15), DateTime(2026, 4, 12)],
      );
      expect(c.photos, 3);
      expect(c.notes, 1);
      expect(c.days, [DateTime(2026, 4, 9), DateTime(2026, 4, 15)]);
      expect(c.isEmpty, isFalse);
    });

    test('a photo without a Journal day is skipped', () {
      final c = ContentOutsideDates.of(
        start: start,
        end: end,
        photoDays: [null],
        noteDays: const [],
      );
      expect(c.isEmpty, isTrue);
    });
  });
}
