import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_photo_repository.dart';

void main() {
  group('PhotoEntity.isAddedLater (#483)', () {
    final day = DateTime(2026, 7, 13);

    test('taken on its Journal day: no', () {
      final photo = buildPhotoEntity(
        dayDate: day,
        takenAt: DateTime.utc(2026, 7, 13, 9),
        utcOffsetMinutes: 60,
      );
      expect(photo.isAddedLater, isFalse);
    });

    test('a November photo on a July day: yes', () {
      final photo = buildPhotoEntity(
        dayDate: day,
        takenAt: DateTime.utc(2026, 11, 2, 12),
        utcOffsetMinutes: 0,
      );
      expect(photo.isAddedLater, isTrue);
    });

    test('read on the clock where it was taken', () {
      // 23:30 UTC on the 12th is 01:30 on the 13th in Tallinn (+2).
      final photo = buildPhotoEntity(
        dayDate: day,
        takenAt: DateTime.utc(2026, 7, 12, 23, 30),
        utcOffsetMinutes: 120,
      );
      expect(photo.isAddedLater, isFalse);
    });

    test('no capture time: its upload time decides', () {
      expect(
        buildPhotoEntity(
          dayDate: day,
          createdAt: DateTime(2026, 7, 13, 18),
        ).isAddedLater,
        isFalse,
      );
      expect(
        buildPhotoEntity(
          dayDate: day,
          createdAt: DateTime(2026, 12, 1, 18),
        ).isAddedLater,
        isTrue,
      );
    });

    test('a photo on no day: no', () {
      expect(
        buildPhotoEntity(takenAt: DateTime.utc(2026, 11, 2)).isAddedLater,
        isFalse,
      );
    });
  });
}
