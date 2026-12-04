import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_timeline.dart';

import 'fn_test_film.dart';

void main() {
  for (final name in FnExamples.names) {
    testWidgets("$name: the player loops FnFit's length (#494)", (
      tester,
    ) async {
      final story = FnExamples.byName(name);
      await pumpFieldNotes(tester, story: story);
      final state = tester.state(find.byType(FieldNotesCanvas));
      final playLength = (state as FieldNotesPlayback).playLength;
      final fitted = FnFit.measure(FnFit.toLimit(story));
      expect(
        playLength.inMicroseconds / 1e6,
        closeTo(fitted, 1e-3),
      );
      // It plays: a frame later, still on screen, nothing failed.
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(CustomPaint), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('a slower track plays a longer, re-fitted film', (tester) async {
    await pumpFieldNotes(
      tester,
      story: FnExamples.hike,
      beat: const FnBeat(80),
    );
    final state = tester.state(find.byType(FieldNotesCanvas));
    final playLength = (state as FieldNotesPlayback).playLength;
    expect(playLength.inMilliseconds / 1000, lessThanOrEqualTo(75));
    await tester.pumpWidget(const SizedBox());
  });
}
