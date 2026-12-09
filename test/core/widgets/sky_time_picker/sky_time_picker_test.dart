import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/sky_time_picker/sky_dial.dart';
import 'package:traviato/core/widgets/sky_time_picker/sky_palette.dart';
import 'package:traviato/core/l10n/context_l10n.dart';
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
      await tester.enterText(find.byType(TextField), '21');
      await tester.pump();
      expect(_period(tester), 'TYPE THE MINUTES');
      await tester.enterText(find.byType(TextField), '40');
      await tester.pump();
      expect(_period(tester), 'NIGHT');

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(results.single!.time, const TimeOfDay(hour: 21, minute: 40));
    });

    testWidgets('hours 25 clamp to 23 and say so in coral', (tester) async {
      final results = await _open(tester);

      await tester.tap(_hours());
      await tester.pump();
      await tester.enterText(find.byType(TextField), '25');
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
      await tester.enterText(find.byType(TextField), '4');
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
      await tester.enterText(find.byType(TextField), '3');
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
}
