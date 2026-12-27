import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_frame_source.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_text_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_canvas.dart';

import 'sk_examples.dart';
import 'sk_render_helper.dart';

void main() {
  // A saved video lost the note page's finger-written words (#635): the
  // export renders each paragraph alone into an image, where an eraser
  // paint wipes nothing.
  testWidgets('a saved video shows the note page words as the player does', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final plan = SkExample.named('n30').plan;
      final images = SkTestImages();
      await images.load({for (final s in plan.scenes) ...s.photos});
      final source = SunkissedCanvas.exportFrames(plan, images);
      final note = plan.scenes.firstWhere((s) => s.type == SkSceneType.note);
      const size = FilmFrameSource.size;

      Future<Uint8List> frame(double t, {required bool export}) async {
        final recorder = ui.PictureRecorder();
        final rasters = FilmTextRasters();
        final plain = ui.Canvas(recorder);
        if (export) {
          final canvas = FilmTextCanvas(plain, rasters);
          FilmTextCanvas.exporting(
            rasters,
            size.width / source.design.width,
            () => source.paintFrame(canvas, t),
          );
        } else {
          source.paintFrame(plain, t);
        }
        final picture = recorder.endRecording();
        final image = await picture.toImage(
          size.width.round(),
          size.height.round(),
        );
        final bytes = await image.toByteData();
        image.dispose();
        picture.dispose();
        rasters.dispose();
        return bytes!.buffer.asUint8List();
      }

      double share(Uint8List a, Uint8List b) {
        var over = 0;
        for (var i = 0; i < a.length; i++) {
          if (i % 4 != 3 && (a[i] - b[i]).abs() > 24) over++;
        }
        return over / (a.length * 3 / 4);
      }

      // The words are written by now: the frame differs from the page's
      // first, unwritten one.
      final t = note.start + note.dur * 0.85;
      final player = await frame(t, export: false);
      final exported = await frame(t, export: true);
      expect(
        share(player, await frame(note.start + 0.05, export: false)),
        greaterThan(0.01),
        reason: 'the words are on the glass',
      );
      // Before #635 7 % of the bytes differed; text rendered as images
      // differs from text drawn straight only along the letters' edges.
      expect(share(player, exported), lessThan(0.002));
    });
  });
}
