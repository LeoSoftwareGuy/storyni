import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_placeholder_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_timeline.dart';

Future<void> _pump(WidgetTester tester, String name, {FsBeat? beat}) async {
  final story = FsExamples.byName(name);
  await tester.pumpWidget(
    MaterialApp(
      home: FirstSnowCanvas(
        story: story,
        photo: FsPlaceholderPhoto.forPhotos(story.finalePhotos),
        beat: beat,
      ),
    ),
  );
  // Plates and photos decode off the fake clock.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 1500)),
  );
  await tester.pump();
}

void main() {
  for (final name in FsExamples.names) {
    testWidgets("$name: the player loops FsFit's length (#508)", (
      tester,
    ) async {
      await _pump(tester, name);
      final state = tester.state(find.byType(FirstSnowCanvas));
      final playLength = (state as FirstSnowPlayback).playLength;
      final story = FsExamples.byName(name);
      expect(
        playLength.inMicroseconds / 1e6,
        closeTo(FsFit.measure(FsFit.toLimit(story)), 1e-3),
      );
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('a slower clock still plays within 75 s', (tester) async {
    await _pump(tester, 'norway', beat: const FsBeat(70));
    final state = tester.state(find.byType(FirstSnowCanvas));
    final playLength = (state as FirstSnowPlayback).playLength;
    expect(playLength.inMilliseconds / 1000, lessThanOrEqualTo(75));
    await tester.pumpWidget(const SizedBox());
  });
}
