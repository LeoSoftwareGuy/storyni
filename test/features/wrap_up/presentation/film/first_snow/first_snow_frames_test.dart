import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';

import 'fs_render_helper.dart';
import 'fs_test_fonts.dart';

Future<Uint8List> _rgba(ui.Image image) async =>
    (await image.toByteData())!.buffer.asUint8List();

/// Every scene of every example draws (#508, spec §5), and a frame is a
/// pure function of film time: the same T, the same pixels — what lets an
/// MP4 render `T = frame / fps`.
void main() {
  setUpAll(loadFirstSnowFonts);

  for (final name in FsExamples.names) {
    testWidgets('$name: every scene draws, full and reduced', (tester) async {
      await tester.runAsync(() async {
        final film = await FsRenderedFilm.load(FsExamples.byName(name));
        try {
          for (final s in film.timeline.scenes) {
            for (final p in [0.05, 0.5, 0.95]) {
              final t = s.start + s.dur * p;
              film.frame(t).dispose();
              film.frame(t, reduce: true).dispose();
            }
          }
        } finally {
          film.dispose();
        }
      });
    });
  }

  testWidgets('the same time draws the same frame', (tester) async {
    await tester.runAsync(() async {
      final film = await FsRenderedFilm.load(FsExamples.ski);
      try {
        for (final t in [3.3, 21.7, film.timeline.total - 4]) {
          final a = film.frame(t);
          final b = film.frame(t);
          expect(await _rgba(a), await _rgba(b), reason: 'T = $t');
          a.dispose();
          b.dispose();
        }
      } finally {
        film.dispose();
      }
    });
  });

  testWidgets('reduce motion changes motion, not the film', (tester) async {
    await tester.runAsync(() async {
      final film = await FsRenderedFilm.load(FsExamples.birthday);
      try {
        // The hero mid-shatter: it moves in full, only fades when reduced.
        final hero = film.timeline.scenes.firstWhere(
          (s) => s.scene.type.name == 'hero',
        );
        final t = hero.start + 2.4 * film.timeline.beat.beat;
        final full = await _rgba(film.frame(t));
        final still = await _rgba(film.frame(t, reduce: true));
        expect(full, isNot(equals(still)));
      } finally {
        film.dispose();
      }
    });
  });
}
