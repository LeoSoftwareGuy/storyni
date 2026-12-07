import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_scenes.dart';

/// The snowflake (#508, spec §5.14): ⌊n/6⌋ prints an arm, the rest strays.
void main() {
  test('15 photos: big prints, 2 an arm and 3 strays', () {
    final l = FsScenes.flakeLayout(15);
    expect(l.items, hasLength(12));
    expect(l.strays, hasLength(3));
    // Bigger prints than a full flake's (the engine's unit: 515 / reach).
    expect(l.unit, closeTo(166.13, 0.01));
    expect(
      l.items.first.size,
      greaterThan(FsScenes.flakeLayout(60).items.first.size * 1.5),
    );
  });

  test('60 photos: 10 an arm, no strays, all inside the frame', () {
    final l = FsScenes.flakeLayout(60);
    expect(l.items, hasLength(60));
    expect(l.strays, isEmpty);
    for (final it in l.items) {
      // Centred at (540, 900): every print's centre stays on the frame.
      expect(540 + it.x, inInclusiveRange(0, 1080));
      expect(900 + it.y, inInclusiveRange(0, 1920));
    }
  });

  test('the arms are six-fold symmetric', () {
    final l = FsScenes.flakeLayout(30);
    final per = l.items.length ~/ 6;
    for (var k = 0; k < per; k++) {
      final a = l.items[k];
      final b = l.items[per + k];
      final r = math.sqrt(a.x * a.x + a.y * a.y);
      expect(math.sqrt(b.x * b.x + b.y * b.y), closeTo(r, 1e-6));
    }
  });
}
