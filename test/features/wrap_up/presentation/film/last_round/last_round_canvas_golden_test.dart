@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_story.dart';

import 'lr_test_film.dart';

/// Goldens render on Windows only, like the other films'.
final bool _skip = !Platform.isWindows;

Future<void> _expectAt(
  WidgetTester tester,
  List<(String, double)> shots,
  String prefix,
) async {
  var elapsed = 0.0;
  for (final (name, at) in shots) {
    await tester.pump(Duration(milliseconds: ((at - elapsed) * 1000).round()));
    elapsed = at;
    await expectLater(
      find.byType(LastRoundCanvas),
      matchesGoldenFile('goldens/${prefix}_$name.png'),
    );
  }
  await tester.pumpWidget(const SizedBox());
}

void main() {
  // Compare with docs/design/last-round/stills/ (the reference render at
  // the same instants).
  testWidgets('the reference night at the cue times', skip: _skip, (
    tester,
  ) async {
    await pumpLastRound(tester);
    await _expectAt(tester, const [
      ('02_0', 2.0),
      ('03_5', 3.5),
      ('07_0', 7.0),
      ('12_6', 12.6),
      ('14_0', 14.0),
      ('20_5', 20.5),
      ('24_8', 24.8),
      ('27_2', 27.2),
      ('28_4', 28.4),
      ('33_0', 33.0),
      ('38_5', 38.5),
      ('46_5', 46.5),
      ('52_5', 52.5),
      ('56_0', 56.0),
      ('59_5', 59.5),
      ('66_5', 66.5),
    ], 'reference');
  });

  testWidgets('the reduced version', skip: _skip, (tester) async {
    await pumpLastRound(tester, reduced: true);
    await _expectAt(tester, const [
      ('02_0', 2.0),
      ('46_5', 46.5),
      ('62_0', 62.0),
    ], 'reduced');
  });

  testWidgets('in Russian', skip: _skip, (tester) async {
    await pumpLastRound(
      tester,
      story: LastRoundFixtures.referenceRu,
      locale: const Locale('ru'),
    );
    await _expectAt(tester, const [
      ('03_5', 3.5),
      ('07_0', 7.0),
      ('12_6', 12.6),
      ('52_5', 52.5),
      ('66_5', 66.5),
    ], 'ru');
  });
}
