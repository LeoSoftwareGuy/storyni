import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/balloon/balloon_clock.dart';
import 'package:traviato/core/widgets/balloon/balloon_drawing.dart';
import 'package:traviato/core/widgets/balloon/balloon_pose.dart';
import 'package:traviato/core/widgets/balloon/inline_balloon.dart';

void main() {
  testWidgets('the inline balloon animates and is decorative', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Center(child: InlineBalloon())),
    );
    expect(tester.getSize(find.byType(InlineBalloon)), const Size(28, 28));
    expect(
      find.descendant(
        of: find.byType(InlineBalloon),
        matching: find.byType(ExcludeSemantics),
      ),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('the clock counts from initialSeconds and stops under '
      'TickerMode off (off screen)', (tester) async {
    late ValueListenable<double> time;
    var enabled = true;
    late StateSetter setOuter;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            setOuter = setState;
            return TickerMode(
              enabled: enabled,
              child: BalloonClock(
                initialSeconds: 10,
                builder: (context, t) {
                  time = t;
                  return const SizedBox();
                },
              ),
            );
          },
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(time.value, closeTo(12, 0.05));

    setOuter(() => enabled = false);
    await tester.pump();
    final paused = time.value;
    await tester.pump(const Duration(seconds: 2));
    expect(time.value, paused, reason: 'no frames while off screen');
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('reduced motion still draws the balloon', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: Center(child: InlineBalloon(size: 24))),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  test('draws at every size and pose without error', () {
    for (final h in [24.0, 64.0, 160.0]) {
      for (final simplified in [false, true]) {
        final recorder = PictureRecorder();
        BalloonDrawing.paint(
          Canvas(recorder),
          center: const Offset(100, 100),
          height: h,
          pose: const BalloonPose(rotation: 0.04, burner: 1, squash: 0.04),
          simplified: simplified,
        );
        recorder.endRecording().dispose();
      }
    }
  });
}
