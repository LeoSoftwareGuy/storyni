import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/sky_time_picker/sky_dial.dart';
import 'package:traviato/core/widgets/sky_time_picker/sky_palette.dart';
import 'package:traviato/core/l10n/context_l10n.dart';
import 'package:traviato/core/theme/app_colors.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/core/theme/app_typography.dart';
import 'package:traviato/core/widgets/sky_time_picker/sky_time_picker.dart';

import '../../../helpers/localized_app.dart';

/// Opens the picker from a button and records what it completes with.
Future<List<TimePickResult?>> _open(
  WidgetTester tester, {
  TimePickerUse use = TimePickerUse.quest,
  TimeOfDay? initial = const TimeOfDay(hour: 6, minute: 10),
  String? itemTitle,
  bool use24h = true,
  bool reduceMotion = true,
  DateTime? now,
}) async {
  setScreenSize(tester, width: 402, height: 874);
  final results = <TimePickResult?>[];
  AppTypography.useLocale(const Locale('en'));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Above the Navigator, like the phone's settings: the picker route
      // sits over this, not inside `home`.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          alwaysUse24HourFormat: use24h,
          disableAnimations: reduceMotion,
        ),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => results.add(
              await showSkyTimePicker(
                context,
                use: use,
                initial: initial,
                itemTitle: itemTitle,
                now: now == null ? null : () => now,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  // With motion on the stars and balloon loop for ever: never "settled".
  if (reduceMotion) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
  return results;
}

Finder _hours() => find.bySemanticsLabel(RegExp('^Hours'));
Finder _minutes() => find.bySemanticsLabel(RegExp('^Minutes'));

String _period(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('time-picker-period'))).data!;

/// Types [digits] on the sheet's number pad (#537).
Future<void> _type(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(find.byKey(Key('time-pad-$d')));
    await tester.pump();
  }
}

void main() {
  group('the sheet', () {
    testWidgets('shows the use, the item and the time', (tester) async {
      await _open(
        tester,
        use: TimePickerUse.note,
        initial: const TimeOfDay(hour: 19, minute: 45),
        itemTitle: 'Rice terraces before the rain',
      );

      expect(find.text('NOTE TIME'), findsOneWidget);
      expect(find.text('Rice terraces before the rain'), findsOneWidget);
      expect(find.text('19'), findsOneWidget);
      expect(find.text('45'), findsOneWidget);
      expect(_period(tester), 'GOLDEN HOUR');
    });

    testWidgets('Done returns the time; Cancel returns null', (tester) async {
      final results = await _open(tester);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.single!.time, const TimeOfDay(hour: 6, minute: 10));

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(results.last, isNull);
      expect(find.text('Done'), findsNothing);
    });

    testWidgets('a tap on the scrim means no change', (tester) async {
      final results = await _open(tester);

      await tester.tapAt(const Offset(200, 60));
      await tester.pumpAndSettle();

      expect(results, [null]);
    });

    testWidgets('an untimed item opens with dashes and "Untimed"', (
      tester,
    ) async {
      final results = await _open(tester, initial: null);

      expect(find.text('––'), findsNWidgets(2));
      expect(_period(tester), 'UNTIMED');

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.single!.time, isNull);
    });

    testWidgets('animated in and out when motion is on', (tester) async {
      await _open(tester, reduceMotion: false);
      expect(find.text('Done'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Done'), findsOneWidget); // still leaving
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Done'), findsNothing);
    });
  });

  group('typing', () {
    testWidgets('"2140" gives 21:40', (tester) async {
      final results = await _open(tester);

      await tester.tap(_hours());
      await tester.pump();
      await _type(tester, '21');
      await tester.pump();
      expect(_period(tester), 'TYPE THE MINUTES');
      await _type(tester, '40');
      await tester.pumpAndSettle();
      // The pad covered the dial while typing; complete minutes put it
      // away and the dial shows again (#537).
      expect(_period(tester), 'NIGHT');
      expect(find.byKey(const Key('time-pad')), findsNothing);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.single!.time, const TimeOfDay(hour: 21, minute: 40));
    });

    testWidgets('the number pad covers the dial in the sheet: no system '
        'keyboard, nothing moves (#537)', (tester) async {
      await _open(tester);
      final sheetTop = tester.getTopLeft(find.text('Done')).dy;
      final dial = tester.getRect(find.byType(SkyDial));

      await tester.tap(_hours());
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
      final pad = find.byKey(const Key('time-pad'));
      // Under the dial, never over it, and inside the sheet.
      expect(tester.getRect(pad).top, greaterThanOrEqualTo(dial.bottom));
      expect(tester.getRect(find.byType(SkyDial)), dial);
      expect(
        tester.widget<Container>(pad).decoration,
        isA<BoxDecoration>().having(
          (d) => d.color,
          'color',
          AppColors.background,
        ),
      );
      await _type(tester, '21');
      expect(tester.getTopLeft(find.text('Done')).dy, sheetTop);
      expect(_period(tester), 'TYPE THE MINUTES');
    });

    testWidgets('✓ puts the pad away; the picker only closes on Done (#537)', (
      tester,
    ) async {
      final results = await _open(tester);
      await tester.tap(_minutes());
      await tester.pumpAndSettle();
      await _type(tester, '3');
      await tester.tap(find.byKey(const Key('time-pad-done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('time-pad')), findsNothing);
      expect(results, isEmpty); // still open

      await tester.tap(_hours());
      await tester.pumpAndSettle();
      await _type(tester, '1945');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('time-pad')), findsNothing);
      expect(results, isEmpty); // typing a whole time never closes it
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.single!.time, const TimeOfDay(hour: 19, minute: 45));
    });

    testWidgets('tapping the other segment switches and keeps the typed '
        'hour; − / + ends the typing (#537)', (tester) async {
      final results = await _open(tester);
      await tester.tap(_hours());
      await tester.pump();
      await _type(tester, '1');
      await tester.tap(find.byKey(const Key('time-segment-minute')));
      await tester.pump();
      expect(_period(tester), 'TYPE THE MINUTES');
      await _type(tester, '5');

      await tester.tap(find.bySemanticsLabel('One minute later'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('time-pad')), findsNothing);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.single!.time, const TimeOfDay(hour: 1, minute: 6));
    });

    testWidgets('a hardware keyboard types too', (tester) async {
      final results = await _open(tester);
      await tester.tap(_hours());
      await tester.pump();
      for (final key in [
        LogicalKeyboardKey.digit2,
        LogicalKeyboardKey.digit2,
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit5,
      ]) {
        await tester.sendKeyEvent(key);
      }
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.single!.time, const TimeOfDay(hour: 22, minute: 15));
    });

    testWidgets('hours 25 clamp to 23 and say so in coral', (tester) async {
      final results = await _open(tester);

      await tester.tap(_hours());
      await tester.pump();
      await _type(tester, '25');
      await tester.pump();

      expect(_period(tester), 'HOURS GO UP TO 23');
      final text = tester.widget<Text>(
        find.byKey(const Key('time-picker-period')),
      );
      expect(text.style!.color, const Color(0xFFFF6D79));
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.single!.time!.hour, 23);
    });

    testWidgets('Done commits what is still being typed', (tester) async {
      final results = await _open(tester);

      await tester.tap(_minutes());
      await tester.pump();
      await _type(tester, '4');
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(results.single!.time, const TimeOfDay(hour: 6, minute: 4));
    });
  });

  group('− / +', () {
    testWidgets('a press moves one minute', (tester) async {
      final results = await _open(tester);

      await tester.tap(find.bySemanticsLabel('One minute later'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('One minute later'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('One minute earlier'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(results.single!.time, const TimeOfDay(hour: 6, minute: 11));
    });

    testWidgets('+ at 23:59 wraps to 00:00', (tester) async {
      final results = await _open(
        tester,
        initial: const TimeOfDay(hour: 23, minute: 59),
      );

      await tester.tap(find.bySemanticsLabel('One minute later'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(results.single!.time, const TimeOfDay(hour: 0, minute: 0));
    });

    testWidgets('holding + repeats, then jumps by five', (tester) async {
      final results = await _open(tester);

      final gesture = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('One minute later')),
      );
      // 380 ms to start repeating, then 70 ms a repeat: 20 repeats.
      await tester.pump(const Duration(milliseconds: 380));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 70));
      }
      await gesture.up();
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // 1 press + 15 single repeats + 5 repeats of 5 = 41 minutes.
      expect(results.single!.time, const TimeOfDay(hour: 6, minute: 51));
    });

    testWidgets('both are disabled while untimed', (tester) async {
      await _open(tester, initial: null);

      await tester.tap(find.bySemanticsLabel('One minute later'));
      await tester.pump();

      expect(find.text('––'), findsNWidgets(2));
    });
  });

  group('12 / 24 h follows the phone', () {
    testWidgets('12-hour shows AM / PM and a 1–12 hour', (tester) async {
      final results = await _open(
        tester,
        initial: const TimeOfDay(hour: 21, minute: 40),
        use24h: false,
      );

      expect(find.text('9'), findsOneWidget);
      expect(find.text('AM'), findsOneWidget);
      expect(find.text('PM'), findsOneWidget);

      await tester.tap(find.text('AM'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.single!.time, const TimeOfDay(hour: 9, minute: 40));
    });

    testWidgets('24-hour has no AM / PM and pads the hour', (tester) async {
      await _open(tester, initial: const TimeOfDay(hour: 9, minute: 5));

      expect(find.text('09'), findsOneWidget);
      expect(find.text('AM'), findsNothing);
      expect(find.text('PM'), findsNothing);
    });

    testWidgets('typing in 12-hour keeps PM', (tester) async {
      final results = await _open(
        tester,
        initial: const TimeOfDay(hour: 21, minute: 40),
        use24h: false,
      );

      await tester.tap(_hours());
      await tester.pump();
      await _type(tester, '3');
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(results.single!.time, const TimeOfDay(hour: 15, minute: 40));
    });
  });

  group('the sky dial', () {
    /// The screen position of [minutes] on the dial (a 358 px card at 1:1).
    Offset at(WidgetTester tester, num minutes, {double dy = 60}) {
      final origin = tester.getTopLeft(find.byType(SkyDial));
      return origin + Offset(SkyGeometry.xOf(minutes), dy);
    }

    Future<TimeOfDay?> done(
      WidgetTester tester,
      List<TimePickResult?> results,
    ) async {
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      return results.last?.time;
    }

    testWidgets('a press sets the time, snapped to 5 minutes', (
      tester,
    ) async {
      final results = await _open(tester);

      await tester.tapAt(at(tester, 723)); // 12:03 → 12:05
      await tester.pump();

      expect(await done(tester, results), const TimeOfDay(hour: 12, minute: 5));
    });

    testWidgets('dragging follows the finger and releases on the last step', (
      tester,
    ) async {
      final results = await _open(tester);

      final gesture = await tester.startGesture(at(tester, 360));
      await tester.pump();
      await gesture.moveTo(at(tester, 900));
      await tester.pump();
      await gesture.moveTo(at(tester, 1185));
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(
        await done(tester, results),
        const TimeOfDay(hour: 19, minute: 45),
      );
    });

    testWidgets('the dial never goes past 23:55 or before 00:00', (
      tester,
    ) async {
      final results = await _open(tester);

      final gesture = await tester.startGesture(at(tester, 720));
      await gesture.moveTo(at(tester, 720) + const Offset(300, 0));
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(
        await done(tester, results),
        const TimeOfDay(hour: 23, minute: 55),
      );
    });

    testWidgets('dragging from untimed sets a time', (tester) async {
      final results = await _open(tester, initial: null);
      expect(find.text('Drag here or pick a time to set one'), findsOneWidget);

      await tester.tapAt(at(tester, 540));
      await tester.pump();

      expect(find.text('Drag here or pick a time to set one'), findsNothing);
      expect(await done(tester, results), const TimeOfDay(hour: 9, minute: 0));
    });

    testWidgets('typing moves the body too: the dial follows the big time', (
      tester,
    ) async {
      final results = await _open(tester);
      await tester.tap(find.bySemanticsLabel('One minute later'));
      await tester.pump();

      // The slider's value tracks the time.
      final handle = tester.ensureSemantics();
      final node = tester.getSemantics(find.bySemanticsLabel('Time of day'));
      expect(node.value, '06:11, dawn');
      handle.dispose();
      expect(await done(tester, results), const TimeOfDay(hour: 6, minute: 11));
    });

    testWidgets('keys: arrows ±5 min, Page Up / Down ±1 h, Home, End', (
      tester,
    ) async {
      final results = await _open(tester);
      await tester.tapAt(at(tester, 720));
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(await done(tester, results), const TimeOfDay(hour: 12, minute: 5));

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(at(tester, 720));
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pump();
      expect(await done(tester, results), const TimeOfDay(hour: 13, minute: 0));

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(at(tester, 720));
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(await done(tester, results), const TimeOfDay(hour: 0, minute: 0));

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(at(tester, 720));
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(
        await done(tester, results),
        const TimeOfDay(hour: 23, minute: 55),
      );
    });

    testWidgets('a screen reader gets a slider with ±5 min actions', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final results = await _open(
        tester,
        initial: const TimeOfDay(hour: 21, minute: 40),
      );

      final node = tester.getSemantics(find.bySemanticsLabel('Time of day'));
      expect(node.value, '21:40, night');
      expect(node.flagsCollection.isSlider, isTrue);

      tester.semantics.increase(find.semantics.byLabel('Time of day'));
      await tester.pump();
      tester.semantics.increase(find.semantics.byLabel('Time of day'));
      await tester.pump();
      tester.semantics.decrease(find.semantics.byLabel('Time of day'));
      await tester.pump();

      expect(
        await done(tester, results),
        const TimeOfDay(hour: 21, minute: 45),
      );
      handle.dispose();
    });

    testWidgets('untimed reads "No time set"', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, initial: null);

      final node = tester.getSemantics(find.bySemanticsLabel('Time of day'));
      expect(node.value, 'No time set');
      handle.dispose();
    });

    testWidgets('12-hour value text follows the phone', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(
        tester,
        initial: const TimeOfDay(hour: 21, minute: 40),
        use24h: false,
      );

      final node = tester.getSemantics(find.bySemanticsLabel('Time of day'));
      expect(node.value, '9:40 PM, night');
      handle.dispose();
    });

    testWidgets('stars twinkle and the balloon bobs, unless motion is off', (
      tester,
    ) async {
      await _open(tester, reduceMotion: false);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
    });

    testWidgets('reduce motion holds everything still', (tester) async {
      await _open(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.binding.transientCallbackCount, 0);
    });
  });

  group('quick picks', () {
    Future<TimeOfDay?> done(
      WidgetTester tester,
      List<TimePickResult?> results,
    ) async {
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      return results.last?.time;
    }

    testWidgets('each tile sets its time exactly', (tester) async {
      final results = await _open(tester);

      for (final (label, time) in [
        ('Morning', const TimeOfDay(hour: 9, minute: 0)),
        ('Noon', const TimeOfDay(hour: 12, minute: 0)),
        ('Evening', const TimeOfDay(hour: 19, minute: 0)),
        ('Night', const TimeOfDay(hour: 22, minute: 0)),
      ]) {
        await tester.tap(find.bySemanticsLabel(RegExp('^$label')));
        await tester.pump();
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(results.last!.time, time);
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('Now is the current minute, not snapped', (tester) async {
      final results = await _open(tester, now: DateTime(2026, 8, 24, 14, 37));

      await tester.tap(find.bySemanticsLabel('Now'));
      await tester.pump();

      expect(
        await done(tester, results),
        const TimeOfDay(hour: 14, minute: 37),
      );
    });

    testWidgets('the tile that matches the time is selected; Now never', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, initial: const TimeOfDay(hour: 12, minute: 0));

      SemanticsNode tile(String label) =>
          tester.getSemantics(find.bySemanticsLabel(RegExp('^$label')));
      expect(tile('Noon').flagsCollection.isSelected.name, 'isTrue');
      expect(tile('Morning').flagsCollection.isSelected.name, 'isFalse');
      expect(tile('Now').flagsCollection.isSelected.name, 'isFalse');

      await tester.tap(find.bySemanticsLabel(RegExp('^Evening')));
      await tester.pump();
      expect(tile('Evening').flagsCollection.isSelected.name, 'isTrue');
      expect(tile('Noon').flagsCollection.isSelected.name, 'isFalse');
      handle.dispose();
    });

    testWidgets('times read "9 am" on a 12-hour clock', (tester) async {
      await _open(tester, use24h: false);

      expect(find.text('9 am'), findsOneWidget);
      expect(find.text('12 pm'), findsOneWidget);
      expect(find.text('7 pm'), findsOneWidget);
      expect(find.text('10 pm'), findsOneWidget);
    });

    testWidgets('with motion on the time glides over 300 ms', (tester) async {
      final results = await _open(tester, reduceMotion: false);
      final hours = find.bySemanticsLabel(RegExp('^Hours, '));
      final handle = tester.ensureSemantics();

      await tester.tap(find.bySemanticsLabel(RegExp('^Morning')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final mid = tester.getSemantics(hours).label;
      expect(mid, isNot(contains('Hours, 06')));
      expect(mid, isNot(contains('Hours, 09')));

      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.getSemantics(hours).label, contains('Hours, 09'));
      handle.dispose();
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(results.last!.time, const TimeOfDay(hour: 9, minute: 0));
    });

    testWidgets('a drag cancels the glide', (tester) async {
      final results = await _open(tester, reduceMotion: false);
      await tester.tap(find.bySemanticsLabel(RegExp('^Night')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final origin = tester.getTopLeft(find.byType(SkyDial));
      await tester.tapAt(origin + Offset(SkyGeometry.xOf(720), 60));
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(results.last!.time, const TimeOfDay(hour: 12, minute: 0));
    });
  });

  group('No time (quests)', () {
    testWidgets('only a quest has the switch', (tester) async {
      await _open(tester);
      expect(find.text('No time'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    });

    testWidgets('a note has no switch, and without a time starts at noon', (
      tester,
    ) async {
      final results = await _open(
        tester,
        use: TimePickerUse.note,
        initial: null,
      );

      expect(find.text('No time'), findsNothing);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.single!.time, const TimeOfDay(hour: 12, minute: 0));
    });

    testWidgets('on: the result has no time; off: the last time returns', (
      tester,
    ) async {
      final results = await _open(tester);

      await tester.tap(find.text('No time'));
      await tester.pump();
      expect(_period(tester), 'UNTIMED');
      expect(find.text('––'), findsNWidgets(2));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.last!.time, isNull);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No time'));
      await tester.pump();
      await tester.tap(find.text('No time'));
      await tester.pump();
      expect(find.text('––'), findsNothing);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.last!.time, const TimeOfDay(hour: 6, minute: 10));
    });

    testWidgets('any time input turns it off', (tester) async {
      final results = await _open(tester, initial: null);
      expect(find.text('––'), findsNWidgets(2));

      await tester.tap(find.bySemanticsLabel(RegExp('^Noon')));
      await tester.pump();

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.last!.time, const TimeOfDay(hour: 12, minute: 0));
    });

    testWidgets('typing turns it off', (tester) async {
      final results = await _open(tester, initial: null);

      await tester.tap(_hours());
      await tester.pump();
      await _type(tester, '8');
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(results.last!.time!.hour, 8);
    });

    testWidgets('the switch is a toggle for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      SemanticsNode node() =>
          tester.getSemantics(find.bySemanticsLabel(RegExp('^No time')));
      expect(node().flagsCollection.isToggled.name, 'isFalse');
      await tester.tap(find.text('No time'));
      await tester.pump();
      expect(node().flagsCollection.isToggled.name, 'isTrue');
      handle.dispose();
    });
  });

  group('announcements', () {
    final spoken = <String>[];
    setUp(spoken.clear);

    void listen(WidgetTester tester) {
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
            SystemChannels.accessibility,
            (message) async {
              final data = (message as Map?)?['data'];
              if (data is Map && data['message'] is String) {
                spoken.add(data['message'] as String);
              }
              return null;
            },
          );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility,
              null,
            ),
      );
    }

    testWidgets('a quick pick, No time and typing each say it once', (
      tester,
    ) async {
      listen(tester);
      await _open(tester);

      await tester.tap(find.bySemanticsLabel(RegExp('^Morning')));
      await tester.pump();
      await tester.tap(find.text('No time'));
      await tester.pump();
      await tester.tap(find.text('No time'));
      await tester.pump();

      expect(spoken, [
        '09:00',
        'No time. This item stays untimed.',
        '09:00',
      ]);
    });

    testWidgets('a − / + hold says the result once, on release', (
      tester,
    ) async {
      listen(tester);
      await _open(tester);

      final gesture = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('One minute later')),
      );
      await tester.pump(const Duration(milliseconds: 380));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 70));
      }
      expect(spoken, isEmpty);
      await gesture.up();
      await tester.pump();

      expect(spoken.length, 1);
    });

    testWidgets('a drag says the time once, when released', (tester) async {
      listen(tester);
      await _open(tester);
      final origin = tester.getTopLeft(find.byType(SkyDial));

      final gesture = await tester.startGesture(
        origin + Offset(SkyGeometry.xOf(360), 60),
      );
      await gesture.moveTo(origin + Offset(SkyGeometry.xOf(900), 60));
      await gesture.moveTo(origin + Offset(SkyGeometry.xOf(1185), 60));
      expect(spoken, isEmpty);
      await gesture.up();
      await tester.pump();

      expect(spoken, ['19:45']);
    });
  });
}
