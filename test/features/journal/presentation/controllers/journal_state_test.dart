import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/journal/presentation/controllers/journal_state.dart';
import 'package:traviato/features/journal/presentation/widgets/wrap_up_ask_line.dart';
import 'package:traviato/features/wrap_up/domain/wrap_up_limits.dart';
import 'package:traviato/l10n/app_localizations.dart';

import '../../../photo/fakes/fake_photo_repository.dart';
import '../../../quest/fakes/fake_quest_repository.dart';
import '../../../trip/fakes/fake_trip_repository.dart';
import '../../fakes/fake_journal_note_repository.dart';

final _en = lookupAppLocalizations(const Locale('en'));

DateTime get _today {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// [currentDayDate] defaults to the trip's last day — the CTA is scoped to
/// that day only (#107), so most tests here mean to be looking at it.
JournalState _stateWith({
  required DateTime? startDate,
  required DateTime? endDate,
  int photoCount = 0,
  int noteCount = 0,
  int hiddenCount = 0,
  DateTime? currentDayDate,
}) {
  return JournalState(
    trip: buildTripCard(id: 't1', startDate: startDate, endDate: endDate),
    currentDayDate: currentDayDate ?? endDate,
    photos: [
      for (var i = 0; i < photoCount; i++)
        buildPhotoEntity(id: 'p$i', inFilm: i >= hiddenCount),
    ],
    notes: [
      for (var i = 0; i < noteCount; i++)
        buildJournalNoteEntity(
          id: 'n$i',
          dayDate: _today.subtract(Duration(days: i)),
        ),
    ],
  );
}

void main() {
  group('wrapUpAvailability (#103/#140)', () {
    test('is hidden when the trip has no end date', () {
      final state = _stateWith(startDate: null, endDate: null);
      expect(state.wrapUpAvailability, WrapUpAvailability.hidden);
    });

    test('is hidden while the trip has not reached its end date', () {
      final state = _stateWith(
        startDate: _today,
        endDate: _today.add(const Duration(days: 1)),
        photoCount: 15,
        noteCount: 5,
      );
      expect(state.wrapUpAvailability, WrapUpAvailability.hidden);
    });

    test('is locked on the end date itself with too little content', () {
      final state = _stateWith(startDate: _today, endDate: _today);
      expect(state.wrapUpAvailability, WrapUpAvailability.locked);
    });

    // docs/design/M6_MONETIZATION_SPEC.md §8 test matrix, implemented
    // literally (#140).
    test('12 photos, 1 note → locked (photos unmet, notes met)', () {
      final state = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 12,
        noteCount: 1,
      );
      expect(state.wrapUpAvailability, WrapUpAvailability.locked);
      expect(state.wrapUpPhotosMet, isFalse);
      expect(state.wrapUpNotesMet, isTrue);
      expect(state.wrapUpPhotosHave, 12);
      expect(state.wrapUpNotesHave, 1);
      expect(wrapUpAskLine(_en, state), 'Add 3 more photos to unlock it.');
    });

    test(
      '15 photos, 0 notes → locked, ask = "Write one note to unlock it."',
      () {
        final state = _stateWith(
          startDate: _today,
          endDate: _today,
          photoCount: 15,
        );
        expect(state.wrapUpAvailability, WrapUpAvailability.locked);
        expect(wrapUpAskLine(_en, state), 'Write one note to unlock it.');
      },
    );

    test('15 photos, 1 note → unlocked, no explainer (ask line is null)', () {
      final state = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 15,
        noteCount: 1,
      );
      expect(state.wrapUpAvailability, WrapUpAvailability.unlocked);
      expect(wrapUpAskLine(_en, state), isNull);
    });

    test('is unlocked once ended with the trip past its end date too', () {
      final state = _stateWith(
        startDate: _today.subtract(const Duration(days: 5)),
        endDate: _today.subtract(const Duration(days: 1)),
        photoCount: 15,
        noteCount: 1,
      );
      expect(state.wrapUpAvailability, WrapUpAvailability.unlocked);
    });

    test(
      'is hidden on a non-last day even after the trip has ended and meets '
      'the content minimum (#107)',
      () {
        final start = _today.subtract(const Duration(days: 5));
        final end = _today.subtract(const Duration(days: 1));
        final state = _stateWith(
          startDate: start,
          endDate: end,
          photoCount: 15,
          noteCount: 1,
          currentDayDate: start, // first day, not the last
        );
        expect(state.wrapUpAvailability, WrapUpAvailability.hidden);
      },
    );
  });

  group('wrapUpAskLine (#140)', () {
    test('is null unless locked', () {
      final hidden = _stateWith(
        startDate: _today,
        endDate: _today.add(const Duration(days: 1)),
      );
      expect(wrapUpAskLine(_en, hidden), isNull);

      final unlocked = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 15,
        noteCount: 1,
      );
      expect(wrapUpAskLine(_en, unlocked), isNull);
    });

    test('names both missing counts, pluralized correctly', () {
      final state = _stateWith(startDate: _today, endDate: _today);
      expect(
        wrapUpAskLine(_en, state),
        'Add 15 more photos and one note to unlock it.',
      );
    });

    test('singular photo count reads correctly in the "both" variant', () {
      final state = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 14,
      );
      expect(
        wrapUpAskLine(_en, state),
        'Add 1 more photo and one note to unlock it.',
      );
    });

    test('names only the missing photos when notes are already met', () {
      final state = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 14,
        noteCount: 1,
      );
      expect(wrapUpAskLine(_en, state), 'Add 1 more photo to unlock it.');
    });
  });

  group('the #432 minimum: 15 photos and 1 note for the whole memory', () {
    test('14 photos are locked, 15 unlock', () {
      final locked = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 14,
        noteCount: 1,
      );
      expect(locked.wrapUpAvailability, WrapUpAvailability.locked);
      expect(locked.wrapUpMissing?.missingPhotos, 1);

      final unlocked = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 15,
        noteCount: 1,
      );
      expect(unlocked.wrapUpAvailability, WrapUpAvailability.unlocked);
    });

    test('0 notes are locked however many photos', () {
      final state = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 60,
      );
      expect(state.wrapUpAvailability, WrapUpAvailability.locked);
      expect(state.wrapUpMissing?.needsNote, isTrue);
      expect(state.wrapUpMissing?.missingPhotos, 0);
    });

    test('only photos in the film count: "Don\'t show" ones don\'t (#596)', () {
      final state = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 17,
        hiddenCount: 5,
        noteCount: 1,
      );
      expect(state.filmPhotoCount, 12);
      expect(state.wrapReady, isFalse);
      expect(state.wrapUpAvailability, WrapUpAvailability.locked);
      expect(state.wrapUpMissing?.missingPhotos, 3);
      expect(state.wrapUpMissing?.hiddenPhotos, 5);
      expect(state.wrapUpPhotosHave, 12);
      expect(state.wrapUpPhotosMet, isFalse);
      expect(
        wrapUpAskLine(_en, state),
        "Add 3 more photos for the film (5 set to Don't show).",
      );

      final noNote = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 15,
        hiddenCount: 1,
      );
      expect(
        wrapUpAskLine(_en, noNote),
        "Add 1 more photo and one note for the film (1 set to Don't show).",
      );

      final enough = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 20,
        hiddenCount: 5,
        noteCount: 1,
      );
      expect(enough.wrapUpAvailability, WrapUpAvailability.unlocked);
    });

    test('with no hidden photos the ask line is as before', () {
      final state = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 14,
        noteCount: 1,
      );
      expect(wrapUpAskLine(_en, state), 'Add 1 more photo to unlock it.');
    });

    test('reads the shared WrapUpLimits', () {
      expect(JournalState.wrapUpMinPhotos, WrapUpLimits.minPhotos);
      expect(JournalState.wrapUpMinNotes, WrapUpLimits.minNotes);
    });
  });

  group('checklist counters clamp at the requirement (#140)', () {
    test('never shows a count above what is needed', () {
      final state = _stateWith(
        startDate: _today,
        endDate: _today,
        photoCount: 50, // way over the 15 needed; still locked on notes
      );
      expect(state.wrapUpPhotosHave, 15);
      expect(state.wrapUpPhotosMet, isTrue);
    });
  });

  group('isDayEmpty (#140)', () {
    test('true for a day with no photos and no note', () {
      final state = _stateWith(startDate: _today, endDate: _today);
      expect(state.isDayEmpty(_today), isTrue);
    });

    test('false once the day has a photo', () {
      final state = JournalState(
        trip: buildTripCard(id: 't1', startDate: _today, endDate: _today),
        photos: [buildPhotoEntity(id: 'p1', dayDate: _today)],
      );
      expect(state.isDayEmpty(_today), isFalse);
    });

    test('false once the day has a note', () {
      final state = JournalState(
        trip: buildTripCard(id: 't1', startDate: _today, endDate: _today),
        notes: [buildJournalNoteEntity(id: 'n1', dayDate: _today)],
      );
      expect(state.isDayEmpty(_today), isFalse);
    });
  });

  group('isDayLocked (#118)', () {
    final state = _stateWith(
      startDate: _today.subtract(const Duration(days: 5)),
      endDate: _today.add(const Duration(days: 5)),
    );

    test('is false for a past day', () {
      expect(
        state.isDayLocked(_today.subtract(const Duration(days: 1))),
        isFalse,
      );
    });

    test('is false for today', () {
      expect(state.isDayLocked(_today), isFalse);
    });

    test('is true for a future day', () {
      expect(state.isDayLocked(_today.add(const Duration(days: 1))), isTrue);
    });
  });

  group('showsToDo (#164)', () {
    final created = DateTime(2026, 9, 10, 12);
    final pastCreatedTrip = buildTripCard(
      startDate: DateTime(2026, 8, 1),
      endDate: DateTime(2026, 8, 5),
      createdAt: created,
    );

    test('is false for a past-created memory with no quests', () {
      expect(JournalState(trip: pastCreatedTrip).showsToDo, isFalse);
    });

    test('stays true for a past-created memory that already has quests', () {
      final state = JournalState(
        trip: pastCreatedTrip,
        quests: [buildQuestEntity(dayDate: DateTime(2026, 8, 2))],
      );
      expect(state.showsToDo, isTrue);
    });

    test('is true for a memory created mid-trip, even with no quests', () {
      final state = JournalState(
        trip: buildTripCard(
          startDate: DateTime(2026, 9, 8),
          endDate: DateTime(2026, 9, 12),
          createdAt: created,
        ),
      );
      expect(state.showsToDo, isTrue);
    });

    test('is true for an upcoming memory', () {
      final state = JournalState(
        trip: buildTripCard(
          startDate: DateTime(2026, 10, 1),
          endDate: DateTime(2026, 10, 5),
          createdAt: created,
        ),
      );
      expect(state.showsToDo, isTrue);
    });
  });

  group('photosForDay (#291)', () {
    test('lists a day of photos oldest first, whatever the load order', () {
      final day = DateTime(2026, 6, 1);
      final state = JournalState(
        trip: buildTripCard(id: 't1', startDate: day, endDate: day),
        currentDayDate: day,
        // Newest first, as a gallery picker hands them over.
        photos: [
          buildPhotoEntity(
            id: 'evening',
            dayDate: day,
            takenAt: DateTime(2026, 6, 1, 18),
          ),
          buildPhotoEntity(
            id: 'noon',
            dayDate: day,
            takenAt: DateTime(2026, 6, 1, 12),
          ),
          buildPhotoEntity(
            id: 'morning',
            dayDate: day,
            takenAt: DateTime(2026, 6, 1, 9),
          ),
          buildPhotoEntity(
            id: 'other-day',
            dayDate: DateTime(2026, 6, 2),
            takenAt: DateTime(2026, 6, 2, 7),
          ),
        ],
      );

      expect(state.photosForCurrentDay.map((p) => p.id), [
        'morning',
        'noon',
        'evening',
      ]);
      expect(state.thumbnailForDay(day)?.id, 'morning');
    });
  });
}
