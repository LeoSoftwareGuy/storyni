import 'package:equatable/equatable.dart';

/// The photos and notes that new dates would leave outside a past memory
/// (#484), by the Journal day they show under. The edit sheet won't save
/// such dates: it says how many fall out, and on which days.
class ContentOutsideDates extends Equatable {
  const ContentOutsideDates({
    required this.photos,
    required this.notes,
    required this.days,
  });

  /// Counts [photoDays] and [noteDays] (Journal days, any time of day)
  /// outside [start]–[end]. A photo without a Journal day is skipped.
  factory ContentOutsideDates.of({
    required DateTime start,
    required DateTime end,
    required Iterable<DateTime?> photoDays,
    required Iterable<DateTime> noteDays,
  }) {
    final first = _dateOnly(start);
    final last = _dateOnly(end);
    bool outside(DateTime day) => day.isBefore(first) || day.isAfter(last);

    final days = <DateTime>{};
    var photos = 0;
    for (final day in photoDays) {
      if (day == null) continue;
      final d = _dateOnly(day);
      if (outside(d)) {
        photos++;
        days.add(d);
      }
    }
    var notes = 0;
    for (final day in noteDays) {
      final d = _dateOnly(day);
      if (outside(d)) {
        notes++;
        days.add(d);
      }
    }
    return ContentOutsideDates(
      photos: photos,
      notes: notes,
      days: days.toList()..sort(),
    );
  }

  final int photos;
  final int notes;

  /// The Journal days they're on, earliest first.
  final List<DateTime> days;

  bool get isEmpty => photos == 0 && notes == 0;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  List<Object?> get props => [photos, notes, days];
}
