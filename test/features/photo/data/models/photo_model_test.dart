import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/photo/data/models/photo_model.dart';

Map<String, dynamic> _row({Object? useInWrapUp, String? setAt}) => {
  'id': 'p1',
  'trip_id': 't1',
  'day_date': '2026-06-01',
  'storage_path': 'u1/t1/p1.jpg',
  'created_at': '2026-06-01T09:00:00Z',
  'use_in_wrap_up': useInWrapUp,
  'use_in_wrap_up_set_at': setAt,
};

void main() {
  group('PhotoModel in-film flag (#294, #577)', () {
    test('only false leaves a photo out of the film', () {
      expect(PhotoModel.fromJson(_row()).inFilm, isTrue);
      expect(PhotoModel.fromJson(_row(useInWrapUp: true)).inFilm, isTrue);
      expect(PhotoModel.fromJson(_row(useInWrapUp: false)).inFilm, isFalse);
    });

    test('a row without the columns reads as shown, never stamped', () {
      final photo = PhotoModel.fromJson(
        _row()
          ..remove('use_in_wrap_up')
          ..remove('use_in_wrap_up_set_at'),
      );
      expect(photo.inFilm, isTrue);
      expect(photo.filmPickSetAt, isNull);
    });

    test('parses the stamp and keeps the flag through withImageUrl', () {
      final photo = PhotoModel.fromJson(
        _row(useInWrapUp: true, setAt: '2026-06-02T10:00:00Z'),
      ).withImageUrl('https://signed');
      expect(photo.inFilm, isTrue);
      expect(photo.filmPickSetAt, DateTime.utc(2026, 6, 2, 10));
    });
  });

  test('a wall-clock photo (#468) shows its taken_at as read', () {
    final photo = PhotoModel.fromJson({
      ..._row(),
      'taken_at': '2026-04-13T21:57:00+00:00',
      'utc_offset_source': 'wall',
    });
    expect(photo.utcOffsetMinutes, 0);
    expect(photo.localTime.hour, 21);
    expect(photo.localTime.minute, 57);
    // Once the film resolved it: the instant at its own offset.
    final resolved = PhotoModel.fromJson({
      ..._row(),
      'taken_at': '2026-04-13T17:57:00+00:00',
      'utc_offset_minutes': 240,
      'utc_offset_source': 'gps',
    });
    expect(resolved.localTime.hour, 21);
  });
}
