@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';

import 'fn_test_film.dart';

/// Goldens render on Windows only, like the other films'.
final bool _skip = !Platform.isWindows;

/// The film time of the [nth] [type] scene, [p] of the way through.
double _at(FieldNotesStory story, String type, int nth, double p) {
  final s = FieldNotesCanvas.filmFor(
    story,
  ).timeline.scenes.where((s) => s.scene.type.name == type).elementAt(nth);
  return s.start + s.dur * p;
}

Future<void> _expectAt(
  WidgetTester tester,
  FieldNotesStory story,
  List<(String, String, int, double)> shots, {
  bool reduced = false,
}) async {
  await pumpFieldNotes(tester, story: story, reduced: reduced);
  var elapsed = 0.0;
  for (final (name, type, nth, p) in shots) {
    final at = _at(story, type, nth, p);
    await tester.pump(Duration(microseconds: ((at - elapsed) * 1e6).round()));
    elapsed = at;
    await expectLater(
      find.byType(FieldNotesCanvas),
      matchesGoldenFile('goldens/$name.png'),
    );
  }
  await tester.pumpWidget(const SizedBox());
}

void main() {
  // The same instants as docs/design/field-notes/tools/canvas-stills.js,
  // the reference stills.
  testWidgets('the 4-day hike', skip: _skip, (tester) async {
    await _expectAt(tester, FnExamples.hike, const [
      ('opening', 'opening', 0, 0.9),
      ('plan', 'plan', 0, 0.95),
      ('route', 'daytrans', 2, 0.92),
      ('note', 'note', 0, 0.92),
      ('finale', 'finale', 0, 0.88),
    ]);
  });

  testWidgets('the fishing weekend at camp', skip: _skip, (tester) async {
    await _expectAt(tester, FnExamples.fishing, const [
      ('camp', 'daytrans', 1, 0.8),
    ]);
  });

  testWidgets('in Russian', skip: _skip, (tester) async {
    await _expectAt(tester, FnExamples.roadtrip, const [
      ('ru_opening', 'opening', 0, 0.9),
      ('ru_roll', 'roll', 0, 0.95),
      ('ru_closing', 'closing', 0, 0.86),
    ]);
  });

  testWidgets('reduced', skip: _skip, (tester) async {
    await _expectAt(tester, FnExamples.hike, const [
      ('reduced_chapter', 'chapter', 0, 0.55),
      ('reduced_finale', 'finale', 0, 0.88),
    ], reduced: true);
  });
}
