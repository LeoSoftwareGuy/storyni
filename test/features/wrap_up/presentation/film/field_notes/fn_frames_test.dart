import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';

import 'fn_render_helper.dart';
import 'fn_test_fonts.dart';

Future<Uint8List> _rgba(ui.Image image) async =>
    (await image.toByteData())!.buffer.asUint8List();

/// The luminance spread of [rgba]: a blank or single-colour frame is ~0.
double _spread(Uint8List rgba) {
  var sum = 0.0;
  var sq = 0.0;
  final n = rgba.length ~/ 4;
  for (var i = 0; i < rgba.length; i += 4) {
    final y = 0.3 * rgba[i] + 0.59 * rgba[i + 1] + 0.11 * rgba[i + 2];
    sum += y;
    sq += y * y;
  }
  final mean = sum / n;
  return math.sqrt(math.max(0, sq / n - mean * mean));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a frame is the same on every render (#494)', (tester) async {
    await tester.runAsync(() async {
      await loadFieldNotesFonts();
      final a = await FnRenderedFilm.load(FnExamples.hike);
      final b = await FnRenderedFilm.load(FnExamples.hike);
      for (final t in [1.0, 7.3, 22.0, 40.4, 66.0]) {
        expect(
          await _rgba(a.frame(t, width: 270)),
          await _rgba(b.frame(t, width: 270)),
          reason: 'at $t s',
        );
      }
      a.dispose();
      b.dispose();
    });
  });

  testWidgets(
    'every scene of every example draws, also reduced: no empty frames',
    (tester) async {
      await tester.runAsync(() async {
        await loadFieldNotesFonts();
        for (final name in FnExamples.names) {
          final film = await FnRenderedFilm.load(FnExamples.byName(name));
          for (final s in film.timeline.scenes) {
            for (final p in [0.05, 0.5, 0.95]) {
              for (final reduce in [false, true]) {
                final t = s.start + s.dur * p;
                final spread = _spread(
                  await _rgba(film.frame(t, width: 135, reduce: reduce)),
                );
                expect(
                  spread,
                  greaterThan(8),
                  reason:
                      '$name ${s.scene.type.name} #${s.index} at $p'
                      '${reduce ? ' reduced' : ''}',
                );
              }
            }
          }
          film.dispose();
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );

  testWidgets('reduce motion holds the camera still (#494)', (tester) async {
    await tester.runAsync(() async {
      await loadFieldNotesFonts();
      final film = await FnRenderedFilm.load(FnExamples.hike);
      // The clothesline doesn't pan, the hero doesn't zoom: two moments
      // late in a scene, after everything has arrived, are the same.
      for (final type in ['chapter', 'hero', 'plan']) {
        final a = film.frame(
          film.timeOf(type, 0, 0.7),
          width: 270,
          reduce: true,
        );
        final b = film.frame(
          film.timeOf(type, 0, 0.98),
          width: 270,
          reduce: true,
        );
        final moving = film.frame(film.timeOf(type, 0, 0.98), width: 270);
        final ra = await _rgba(a);
        final rb = await _rgba(b);
        var diff = 0;
        for (var i = 0; i < ra.length; i++) {
          diff += (ra[i] - rb[i]).abs();
        }
        var moved = 0;
        final rm = await _rgba(moving);
        for (var i = 0; i < ra.length; i++) {
          moved += (rm[i] - rb[i]).abs();
        }
        // Only the grain changes between the two still frames.
        expect(diff / ra.length, lessThan(3), reason: type);
        expect(moved, greaterThan(diff), reason: type);
      }
      film.dispose();
    });
  });
}
