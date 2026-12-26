import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_track.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_canvas.dart';

import 'sk_examples.dart';

Future<void> _pump(
  WidgetTester tester,
  SkPlan plan, {
  bool reduced = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: SunkissedCanvas(plan: plan, photo: (_) => null, reduced: reduced),
    ),
  );
  // Plates and sprites decode off the fake clock.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 2000)),
  );
  await tester.pump();
}

void main() {
  for (final name in ['n12', 'n30']) {
    testWidgets("$name: the player loops the server's length", (tester) async {
      final plan = SkExample.named(name).plan;
      await _pump(tester, plan);
      final state = tester.state(find.byType(SunkissedCanvas));
      final playLength = (state as SunkissedPlayback).playLength;
      expect(playLength.inMicroseconds / 1e6, closeTo(plan.total, 1e-3));
      expect(playLength.inMilliseconds / 1000, lessThanOrEqualTo(75));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Reduce Motion plays the same length, and keeps playing when it '
      'is switched', (tester) async {
    final plan = SkExample.named('n18').plan;
    await _pump(tester, plan, reduced: true);
    final state = tester.state(find.byType(SunkissedCanvas));
    final before = (state as SunkissedPlayback).playLength;
    expect(before.inMicroseconds / 1e6, closeTo(plan.total, 1e-3));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      MaterialApp(
        home: SunkissedCanvas(plan: plan, photo: (_) => null),
      ),
    );
    await tester.pump();
    expect(
      (tester.state(find.byType(SunkissedCanvas)) as SunkissedPlayback)
          .playLength,
      before,
    );
    await tester.pumpWidget(const SizedBox());
  });

  test('the track plays at its own speed; the film keeps 86 bpm (#571)', () {
    // The film's clock stays #557's 86 bpm; the 106 bpm track isn't
    // stretched to it.
    expect(SkFrame.beat, closeTo(60 / 86, 1e-9));
    expect(SkTrack.bpm, 106);
    // Longer than the longest film (75 s), which the film fades out.
    expect(SkTrack.length, greaterThan(75));
    expect(SkTrack.asset, 'assets/audio/sunkissed_afrobeat.m4a');
    expect(File(SkTrack.asset).existsSync(), isTrue);
  });
}
