import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/sky_time_picker/time_entry_controller.dart';

TimeEntryController _entry({int? minutes = 600, bool use24h = true}) =>
    TimeEntryController(initialMinutes: minutes, use24h: use24h);

void main() {
  group('typing', () {
    test('"2140" gives 21:40', () {
      final e = _entry()..startEditing(TimeSegment.hour);
      e.changeDraft('2');
      expect(e.editing, TimeSegment.hour); // 2 could still be 20–23
      e.changeDraft('21');
      expect(e.editing, TimeSegment.minute); // committed, moved on
      e.changeDraft('4');
      expect(e.editing, TimeSegment.minute); // 4 could still be 40–49
      e.changeDraft('40');
      // Complete minutes end the typing: the number pad goes (#537).
      expect(e.editing, isNull);
      expect(e.minutes, 21 * 60 + 40);
      expect(e.error, isNull);
    });

    test('the pad types digit by digit (#537)', () {
      final e = _entry()..startEditing(TimeSegment.hour);
      for (final d in [1, 9, 4, 5]) {
        e.typeDigit(d);
      }
      expect(e.minutes, 19 * 60 + 45);
      expect(e.editing, isNull);
      e.typeDigit(3); // not typing: nothing happens
      expect(e.minutes, 19 * 60 + 45);
    });

    test('⌫ drops a digit, then goes back to the hours (#537)', () {
      final e = _entry()..startEditing(TimeSegment.hour);
      e.typeDigit(2);
      e.backspace();
      expect(e.draft, '');
      expect(e.editing, TimeSegment.hour);
      e.backspace(); // nothing typed in the hours: stays
      expect(e.editing, TimeSegment.hour);
      e
        ..typeDigit(2)
        ..typeDigit(1);
      expect(e.editing, TimeSegment.minute);
      e.backspace();
      expect(e.editing, TimeSegment.hour);
      expect(e.minutes ~/ 60, 21); // the typed hour is kept
    });

    test('− / + and AM / PM end the typing, keeping a draft (#537)', () {
      final e = _entry()..startEditing(TimeSegment.minute);
      e.typeDigit(4);
      e.step(1);
      expect(e.editing, isNull);
      expect(e.minutes, 10 * 60 + 5);
      final twelve = _entry(use24h: false)..startEditing(TimeSegment.hour);
      twelve.typeDigit(1);
      twelve.setPm(pm: true);
      expect(twelve.editing, isNull);
      expect(twelve.minutes ~/ 60, 13);
    });

    test('switching segment keeps what was half typed (#531, #537)', () {
      final e = _entry()..startEditing(TimeSegment.hour);
      e.changeDraft('1');
      e.startEditing(TimeSegment.minute);
      expect(e.minutes ~/ 60, 1);
      expect(e.editing, TimeSegment.minute);
      expect(e.draft, '');
    });

    test('finishTyping keeps a draft and ends the typing (#531, #537)', () {
      final e = _entry()..startEditing(TimeSegment.minute);
      e.changeDraft('4');
      e.finishTyping();
      expect(e.minutes % 60, 4);
      expect(e.editing, isNull);
      e.startEditing(TimeSegment.hour);
      e.finishTyping(); // nothing typed: nothing changes
      expect(e.minutes, 10 * 60 + 4);
      expect(e.editing, isNull);
    });

    test('a first digit above 2 commits the hour at once', () {
      final e = _entry()..startEditing(TimeSegment.hour);
      e.changeDraft('7');
      expect(e.minutes ~/ 60, 7);
      expect(e.editing, TimeSegment.minute);
    });

    test('a first minute digit above 5 commits at once', () {
      final e = _entry()..startEditing(TimeSegment.minute);
      e.changeDraft('7');
      expect(e.minutes % 60, 7);
      expect(e.editing, isNull);
    });

    test('hours 25 clamp to 23 with an error', () {
      final e = _entry()..startEditing(TimeSegment.hour);
      e.changeDraft('25');
      expect(e.minutes ~/ 60, 23);
      expect(e.error, TimeEntryError.hoursMax24);
      expect(e.errorCount, 1);
      expect(e.clampedCount, 1);
    });

    test('minutes 75 clamp to 59 with an error', () {
      final e = _entry()..startEditing(TimeSegment.minute);
      e.changeDraft('75');
      expect(e.minutes % 60, 59);
      expect(e.error, TimeEntryError.minutesMax);
    });

    test('typed minutes are exact, not snapped to 5', () {
      final e = _entry()..startEditing(TimeSegment.minute);
      e.changeDraft('43');
      expect(e.minutes % 60, 43);
    });

    test('non-digits are ignored and at most two digits are kept', () {
      final e = _entry()..startEditing(TimeSegment.minute);
      e.changeDraft('a1');
      expect(e.draft, '1');
      e.changeDraft('1x23');
      expect(e.minutes % 60, 12);
    });

    test('Enter commits a single digit; an empty draft just closes', () {
      final e = _entry()..startEditing(TimeSegment.hour);
      e.changeDraft('1');
      e.commit();
      expect(e.minutes ~/ 60, 1);
      expect(e.editing, TimeSegment.minute);
      e.commit(); // nothing typed in the minutes
      expect(e.editing, isNull);
      expect(e.minutes, 60 + 0);
    });

    test('typing clears an earlier error', () {
      final e = _entry()..startEditing(TimeSegment.hour);
      e.changeDraft('25');
      expect(e.error, isNotNull);
      e.startEditing(TimeSegment.minute);
      expect(e.error, isNull);
    });
  });

  group('12-hour clock', () {
    test('hours go from 1 to 12; 0 and 13 clamp with an error', () {
      final e = _entry(use24h: false)..startEditing(TimeSegment.hour);
      e.changeDraft('13');
      expect(e.error, TimeEntryError.hoursRange12);
      expect(e.minutes ~/ 60 % 12, 0); // 12
      e.startEditing(TimeSegment.hour);
      e.changeDraft('00');
      expect(e.error, TimeEntryError.hoursRange12);
      expect(e.minutes ~/ 60 % 12, 1);
    });

    test('a first hour digit above 1 commits at once', () {
      final e = _entry(use24h: false)..startEditing(TimeSegment.hour);
      e.changeDraft('2');
      expect(e.editing, TimeSegment.minute);
      e.cancelEditing();
      e.startEditing(TimeSegment.hour);
      e.changeDraft('1');
      expect(e.editing, TimeSegment.hour); // 1 could be 10–12
    });

    test('AM / PM shifts 12 h and keeps the face', () {
      final e = _entry(minutes: 9 * 60 + 15, use24h: false);
      e.setPm(pm: true);
      expect(e.minutes, 21 * 60 + 15);
      e.setPm(pm: false);
      expect(e.minutes, 9 * 60 + 15);
    });
  });

  group('− / +', () {
    test('+ at 23:59 wraps to 00:00', () {
      final e = _entry(minutes: 23 * 60 + 59);
      e.step(1);
      expect(e.minutes, 0);
    });

    test('− at 00:00 wraps to 23:59', () {
      final e = _entry(minutes: 0);
      e.step(-1);
      expect(e.minutes, 23 * 60 + 59);
    });

    test('a ±5 step moves five minutes', () {
      final e = _entry(minutes: 600);
      e.step(5);
      expect(e.minutes, 605);
    });
  });

  group('untimed', () {
    test('starts untimed, steps do nothing, any time input sets a time', () {
      final e = _entry(minutes: null);
      expect(e.isNone, isTrue);
      expect(e.result, isNull);
      expect(e.step(1), isFalse);
      e.setMinutes(555);
      expect(e.isNone, isFalse);
      expect(e.result, 555);
    });

    test('typing into an untimed time sets it', () {
      final e = _entry(minutes: null)..startEditing(TimeSegment.hour);
      e.changeDraft('9');
      expect(e.isNone, isFalse);
    });

    test('turning untimed on and off restores the last time', () {
      final e = _entry(minutes: 777);
      e.isNone = true;
      expect(e.result, isNull);
      e.isNone = false;
      expect(e.result, 777);
    });
  });
}
