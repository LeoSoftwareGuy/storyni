import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/trip/presentation/widgets/create/sky_band.dart';
import 'package:traviato/features/trip/presentation/widgets/create/sky_stations.dart';

import '../../../../../helpers/localized_app.dart';

Widget _app(int station, {bool reduceMotion = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(402, 800),
      disableAnimations: reduceMotion,
    ),
    child: Align(
      alignment: Alignment.topLeft,
      child: SkyBand(station: station),
    ),
  ),
);

Offset _balloon(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(const Key('sky-balloon')));

void main() {
  group('stations', () {
    test('six stations climb up and to the right', () {
      for (var i = 1; i < SkyMetrics.stations.length; i++) {
        expect(
          SkyMetrics.stations[i].dx,
          greaterThan(SkyMetrics.stations[i - 1].dx),
        );
        expect(
          SkyMetrics.stations[i].dy,
          lessThan(SkyMetrics.stations[i - 1].dy),
        );
      }
    });

    test('stations scale with the band width', () {
      expect(
        SkyMetrics.balloonTopLeft(0, 402),
        const Offset(34, 116 * SkyMetrics.yScale),
      );
      expect(SkyMetrics.balloonTopLeft(0, 201).dx, 17);
    });

    test('the anchor is the balloon centre, 2 px above its bottom', () {
      expect(
        SkyMetrics.anchor(0, 402),
        const Offset(34 + 16, 116 * SkyMetrics.yScale + 45 - 2),
      );
    });

    test('the trail only runs from the current station onward', () {
      final all = trailDots(0, 402);
      final later = trailDots(3, 402);
      expect(later.length, lessThan(all.length));
      expect(
        later.first,
        offsetMoreOrLessEquals(SkyMetrics.anchor(3, 402), epsilon: .001),
      );
      expect(
        all.first,
        offsetMoreOrLessEquals(SkyMetrics.anchor(0, 402), epsilon: .001),
      );
      // Dots are 6 px apart along the line.
      expect((all[1] - all[0]).distance, closeTo(6, .01));
    });

    test('the last station has no trail left', () {
      expect(trailDots(5, 402), isEmpty);
    });
  });

  group('SkyBand', () {
    testWidgets('puts the balloon at the station for the step', (tester) async {
      setScreenSize(tester, width: 402, height: 800);
      await tester.pumpWidget(_app(0, reduceMotion: true));
      await tester.pump();
      expect(_balloon(tester), const Offset(34, 116 * SkyMetrics.yScale));
    });

    testWidgets('lifts to the next station over 380 ms', (tester) async {
      setScreenSize(tester, width: 402, height: 800);
      await tester.pumpWidget(_app(0));
      await tester.pump();
      await tester.pumpWidget(_app(1));
      await tester.pump(const Duration(milliseconds: 100));
      // Mid-flight: moving, not yet there.
      final mid = _balloon(tester);
      expect(mid.dy, lessThan(116 * SkyMetrics.yScale));
      expect(mid.dx, greaterThan(34));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_balloon(tester), const Offset(94, 104 * SkyMetrics.yScale));
    });

    testWidgets('sinks back down on Back', (tester) async {
      setScreenSize(tester, width: 402, height: 800);
      await tester.pumpWidget(_app(2));
      await tester.pump();
      await tester.pumpWidget(_app(1));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_balloon(tester), const Offset(94, 104 * SkyMetrics.yScale));
    });

    testWidgets('steps between stations with no motion when reduced', (
      tester,
    ) async {
      setScreenSize(tester, width: 402, height: 800);
      await tester.pumpWidget(_app(0, reduceMotion: true));
      await tester.pump();
      await tester.pumpWidget(_app(3, reduceMotion: true));
      await tester.pump();
      expect(_balloon(tester), const Offset(216, 80 * SkyMetrics.yScale));
      // Nothing keeps animating, so the frame queue empties.
      await tester.pumpAndSettle();
    });

    testWidgets('is hidden from screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_app(0, reduceMotion: true));
      await tester.pump();
      expect(find.byType(ExcludeSemantics), findsWidgets);
      handle.dispose();
    });
  });
}
