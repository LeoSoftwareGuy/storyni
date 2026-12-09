import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/trip/presentation/journey/journey_balloon_layer.dart';
import 'package:traviato/features/trip/presentation/pages/create_memory_page.dart';
import 'package:traviato/features/trip/presentation/widgets/create/create_footer.dart';
import 'package:traviato/features/trip/presentation/widgets/create/sky_band.dart';
import 'package:traviato/features/trip/presentation/journey/journey_choreography.dart';
import 'package:traviato/features/trip/presentation/widgets/create/sky_stations.dart';

import '../../../../helpers/localized_app.dart';
import 'journey_test_host.dart';

Future<(JourneyChoreography, FakeWhoosh, List<String>)> _pump(
  WidgetTester tester,
) async {
  setScreenSize(tester, width: 402, height: 874);
  final whoosh = FakeWhoosh();
  final choreography = JourneyChoreography(whoosh: whoosh);
  final log = <String>[];
  await tester.pumpWidget(
    localizedApp(
      locale: const Locale('en'),
      home: JourneyTestHost(choreography, log: log),
    ),
  );
  return (choreography, whoosh, log);
}

void main() {
  group('unattached', () {
    test('every animation reads settled', () {
      final choreography = JourneyChoreography(whoosh: FakeWhoosh());
      expect(choreography.isAttached, isFalse);
      expect(choreography.takeoffValue, 1);
      expect(choreography.finishValue, 0);
      expect(choreography.homeSink, 0);
      expect(choreography.buttonOpacity, 1);
      expect(choreography.buttonScale, 1);
      expect(choreography.landingProgress('any'), isNull);
    });
  });

  group('take-off', () {
    testWidgets('lifts off, sinks Home and returns to the journey at 1 s', (
      tester,
    ) async {
      final (choreography, whoosh, _) = await _pump(tester);

      choreography.startTakeoff(reduced: false);
      await tester.pump();
      expect(choreography.phase, JourneyPhase.takeoff);
      expect(whoosh.plays, 1);
      expect(find.byType(JourneyBalloonLayer), findsOneWidget);
      expect(choreography.buttonOpacity, 1);
      expect(choreography.homeSink, 0);

      await tester.pump(const Duration(milliseconds: 300));
      // The button's balloon is away, Home is part-way sunk.
      expect(choreography.buttonOpacity, closeTo(.22, .02));
      expect(choreography.homeSink, greaterThan(0));

      await tester.pump(const Duration(milliseconds: 750));
      expect(choreography.phase, JourneyPhase.journey);
      expect(choreography.homeSink, 1);
      expect(choreography.buttonOpacity, .22);
      expect(find.byType(JourneyBalloonLayer), findsNothing);
    });

    testWidgets('the balloon lands on station 0 when it hands over', (
      tester,
    ) async {
      final (choreography, _, _) = await _pump(tester);
      choreography.startTakeoff(reduced: false);
      await tester.pump();

      await tester.pump(const Duration(milliseconds: 990));
      final balloon = find.descendant(
        of: find.byType(JourneyBalloonLayer),
        matching: find.byType(Positioned),
      );
      final at = tester.getTopLeft(balloon.first);
      final station = SkyMetrics.balloonTopLeft(0, 402);
      expect((at - station).distance, lessThan(4));
    });

    testWidgets('a tap (skip) jumps to the end', (tester) async {
      final (choreography, _, _) = await _pump(tester);
      choreography.startTakeoff(reduced: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      choreography.skip();
      await tester.pump();

      expect(choreography.phase, JourneyPhase.journey);
      expect(find.byType(JourneyBalloonLayer), findsNothing);
    });

    testWidgets('reduced motion is a 200 ms crossfade with no flight', (
      tester,
    ) async {
      final (choreography, _, _) = await _pump(tester);

      choreography.startTakeoff(reduced: true);
      await tester.pump();
      expect(find.byType(JourneyBalloonLayer), findsNothing);
      expect(choreography.homeSink, 0);

      await tester.pump(const Duration(milliseconds: 210));
      expect(choreography.phase, JourneyPhase.journey);
      expect(choreography.homeSink, 0);
      expect(choreography.buttonScale, 1);
    });
  });

  group('finish', () {
    testWidgets('plays the 2.3 s timeline and reports its moments', (
      tester,
    ) async {
      final (choreography, whoosh, log) = await _pump(tester);
      choreography.startTakeoff(reduced: false);
      await tester.pump();
      choreography.skip();
      await tester.pump();
      choreography.expectLanding();

      var pageGone = false;
      final future = choreography.startFinish().then((_) => pageGone = true);
      await tester.pump();
      expect(choreography.phase, JourneyPhase.finish);
      expect(whoosh.plays, 2);
      expect(find.byType(JourneyBalloonLayer), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 600));
      expect(pageGone, isFalse);
      await tester.pump(const Duration(milliseconds: 150));
      await future;
      expect(pageGone, isTrue);

      // Home has risen again by 1 s; the toast is not due until 1.5 s.
      await tester.pump(const Duration(milliseconds: 300));
      expect(choreography.homeSink, 0);
      expect(log, isEmpty);
      await tester.pump(const Duration(milliseconds: 500));
      expect(log, ['toast']);

      // The catch, then done.
      await tester.pump(const Duration(milliseconds: 900));
      expect(choreography.phase, JourneyPhase.idle);
      expect(log, ['toast', 'finished']);
      expect(find.byType(JourneyBalloonLayer), findsNothing);
      expect(choreography.buttonOpacity, 1);
    });

    testWidgets('the new card is hidden, then lands between .8 and 1.2 s', (
      tester,
    ) async {
      final (choreography, _, _) = await _pump(tester);
      choreography.startTakeoff(reduced: false);
      await tester.pump();
      choreography.skip();
      await tester.pump();
      choreography.expectLanding();

      // Before the finish: only the card Home doesn't have yet waits.
      expect(choreography.landingProgress('new'), 0);
      expect(choreography.landingProgress('old'), isNull);

      unawaited(choreography.startFinish());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(choreography.landingProgress('new'), 0);
      await tester.pump(const Duration(milliseconds: 300));
      expect(choreography.landingProgress('new'), greaterThan(0));
      await tester.pump(const Duration(milliseconds: 300));
      expect(choreography.landingProgress('new'), 1);
      expect(choreography.landingProgress('old'), isNull);

      await tester.pump(const Duration(seconds: 2));
      expect(choreography.landingProgress('new'), isNull);
    });

    testWidgets('a cancelled create leaves no card waiting', (tester) async {
      final (choreography, _, _) = await _pump(tester);
      choreography.expectLanding();
      choreography.cancelLanding();
      expect(choreography.landingProgress('new'), isNull);
    });

    testWidgets('a tap during the finish jumps to the end, still toasting', (
      tester,
    ) async {
      final (choreography, _, log) = await _pump(tester);
      choreography.startTakeoff(reduced: false);
      await tester.pump();
      choreography.skip();
      await tester.pump();
      unawaited(choreography.startFinish());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      choreography.skip();
      await tester.pump();

      expect(choreography.phase, JourneyPhase.idle);
      expect(log, ['toast', 'finished']);
    });

    testWidgets('reduced motion: no sink, no flight back, a quick fade', (
      tester,
    ) async {
      final (choreography, _, log) = await _pump(tester);
      choreography.startTakeoff(reduced: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 210));
      choreography.expectLanding();

      final future = choreography.startFinish();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 210));
      await future;
      expect(choreography.homeSink, 0);
      await tester.pump(const Duration(milliseconds: 250));
      expect(choreography.phase, JourneyPhase.idle);
      expect(log, ['toast', 'finished']);
    });
  });

  group('cancel', () {
    testWidgets('lifts Home out of its sink and brings the balloon back', (
      tester,
    ) async {
      final (choreography, _, _) = await _pump(tester);
      choreography.startTakeoff(reduced: false);
      choreography.skip();
      await tester.pump();
      expect(choreography.homeSink, 1);

      choreography.cancelJourney();
      await tester.pump();
      expect(choreography.phase, JourneyPhase.cancel);
      await tester.pump(const Duration(milliseconds: 150));
      expect(choreography.homeSink, inExclusiveRange(0, 1));
      expect(choreography.buttonOpacity, inExclusiveRange(.22, 1));

      await tester.pump(const Duration(milliseconds: 250));
      expect(choreography.phase, JourneyPhase.idle);
      expect(choreography.homeSink, 0);
      expect(choreography.buttonOpacity, 1);
    });

    testWidgets('mid take-off: the flying balloon goes, Home rises', (
      tester,
    ) async {
      final (choreography, _, _) = await _pump(tester);
      choreography.startTakeoff(reduced: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      choreography.cancelJourney();
      await tester.pump();
      expect(find.byType(JourneyBalloonLayer), findsNothing);
      await tester.pump(const Duration(milliseconds: 400));
      expect(choreography.phase, JourneyPhase.idle);
      expect(choreography.homeSink, 0);
    });

    testWidgets('reduced motion: back to idle at once', (tester) async {
      final (choreography, _, _) = await _pump(tester);
      choreography.startTakeoff(reduced: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 210));

      choreography.cancelJourney();
      expect(choreography.phase, JourneyPhase.idle);
      expect(choreography.buttonOpacity, 1);
    });

    testWidgets('does nothing during the finish', (tester) async {
      final (choreography, _, _) = await _pump(tester);
      choreography.startTakeoff(reduced: false);
      choreography.skip();
      await tester.pump();
      unawaited(choreography.startFinish());
      await tester.pump();

      choreography.cancelJourney();
      expect(choreography.phase, JourneyPhase.finish);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('leaving the journey screen by back lifts Home', (
      tester,
    ) async {
      setScreenSize(tester, width: 402, height: 874);
      final choreography = JourneyChoreography(whoosh: FakeWhoosh());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            journeyChoreographyProvider.overrideWithValue(choreography),
          ],
          child: localizedApp(
            locale: const Locale('en'),
            home: JourneyTestHost(choreography, log: []),
          ),
        ),
      );
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const CreateMemoryPage()),
        ),
      );
      choreography.startTakeoff(reduced: false);
      await tester.pump();
      // The sky keeps drifting, so time is pumped, not settled.
      await tester.pump(const Duration(milliseconds: 1100));
      expect(choreography.phase, JourneyPhase.journey);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(choreography.phase, JourneyPhase.cancel);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(CreateMemoryPage), findsNothing);
      expect(choreography.phase, JourneyPhase.idle);
      expect(choreography.homeSink, 0);
    });
  });

  group('the balloon button', () {
    testWidgets('squishes to .88 as the balloon leaves and again as it is '
        'caught', (tester) async {
      final (choreography, _, _) = await _pump(tester);
      choreography.startTakeoff(reduced: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(choreography.buttonScale, closeTo(.88, .02));

      choreography.skip();
      await tester.pump();
      unawaited(choreography.startFinish());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2200));
      expect(choreography.buttonScale, lessThan(1));
      await tester.pump(const Duration(seconds: 1));
      expect(choreography.buttonScale, 1);
    });
  });

  group('the journey screen', () {
    Future<JourneyChoreography> pumpPage(WidgetTester tester) async {
      setScreenSize(tester, width: 402, height: 874);
      final choreography = JourneyChoreography(whoosh: FakeWhoosh());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            journeyChoreographyProvider.overrideWithValue(choreography),
          ],
          child: localizedApp(
            locale: const Locale('en'),
            home: Stack(
              children: [
                JourneyTestHost(choreography, log: []),
                const CreateMemoryPage(),
              ],
            ),
          ),
        ),
      );
      return choreography;
    }

    double footerOpacity(WidgetTester tester) => tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.byType(CreateFooter),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;

    testWidgets('its content rises in after the sky, and the sky balloon '
        'takes over at 1 s', (tester) async {
      final choreography = await pumpPage(tester);
      choreography.startTakeoff(reduced: false);
      await tester.pump();

      await tester.pump(const Duration(milliseconds: 200));
      expect(footerOpacity(tester), 0);
      expect(tester.widget<SkyBand>(find.byType(SkyBand)).showBalloon, isFalse);

      await tester.pump(const Duration(milliseconds: 850));
      expect(footerOpacity(tester), 1);
      expect(tester.widget<SkyBand>(find.byType(SkyBand)).showBalloon, isTrue);
    });

    testWidgets('a tap skips the take-off and still works', (tester) async {
      final choreography = await pumpPage(tester);
      choreography.startTakeoff(reduced: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text('Skip this step'));
      await tester.pump();

      expect(choreography.phase, JourneyPhase.journey);
      expect(footerOpacity(tester), 1);
      // The tap went through to the button too.
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.bySemanticsLabel('Step 2 of 5'), findsOneWidget);
    });

    testWidgets('the content falls away as the finish starts', (tester) async {
      final choreography = await pumpPage(tester);
      choreography.startTakeoff(reduced: false);
      choreography.skip();
      await tester.pump();

      unawaited(choreography.startFinish());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(footerOpacity(tester), 0);
      expect(tester.widget<SkyBand>(find.byType(SkyBand)).showBalloon, isFalse);
      await tester.pump(const Duration(seconds: 3));
    });
  });
}
