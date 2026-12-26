import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_text_canvas.dart';

const _w = 240, _h = 80;

ui.Paragraph _paragraph() {
  final b = ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: 24))
    ..pushStyle(ui.TextStyle(color: const Color(0xFF000000)))
    ..addText('16:15');
  return b.build()..layout(const ui.ParagraphConstraints(width: 200));
}

/// Renders [draw] on white and returns its ink's centroid and the pixels.
Future<((double, double), List<int>)> _render(
  void Function(ui.Canvas) draw,
) async {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawColor(const Color(0xFFFFFFFF), ui.BlendMode.src);
  draw(c);
  final img = await rec.endRecording().toImage(_w, _h);
  final px = (await img.toByteData())!.buffer.asUint8List();
  img.dispose();
  var sx = 0.0, sy = 0.0, sw = 0.0;
  final reds = <int>[];
  for (var y = 0; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      final r = px[(y * _w + x) * 4];
      reds.add(r);
      final v = 255.0 - r;
      sx += v * x;
      sy += v * y;
      sw += v;
    }
  }
  return ((sx / sw, sy / sw), reds);
}

void main() {
  testWidgets('text moved by tenths of a pixel glides with it (#617)', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final p = _paragraph();
      final rasters = FilmTextRasters();
      final xs = <double>[], ys = <double>[];
      for (var k = 0; k <= 10; k++) {
        final d = k / 10;
        final ((x, y), _) = await _render((c) {
          FilmTextCanvas(c, rasters).drawParagraph(p, Offset(20 + d, 20 + d));
        });
        xs.add(x);
        ys.add(y);
      }
      for (var k = 1; k <= 10; k++) {
        // Each step moves the words by its tenth, never a held frame and
        // a jump, never backwards.
        expect(xs[k] - xs[k - 1], closeTo(0.1, 0.03), reason: 'x step $k');
        expect(ys[k] - ys[k - 1], closeTo(0.1, 0.03), reason: 'y step $k');
      }
      // One paragraph at one scale is rendered once for all 11 frames.
      expect(rasters.length, 1);
      rasters.dispose();
    });
  });

  testWidgets('at rest, it looks like the text drawn directly', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final p = _paragraph();
      final rasters = FilmTextRasters();
      final ((dx, dy), direct) = await _render(
        (c) => c.drawParagraph(p, const Offset(20, 20)),
      );
      final ((wx, wy), wrapped) = await _render(
        (c) => FilmTextCanvas(
          c,
          rasters,
        ).drawParagraph(p, const Offset(20, 20)),
      );
      // The same place and the same weight of ink; only the glyphs' edge
      // smoothing may differ (it differs between renderers too).
      expect(wx, closeTo(dx, 0.1));
      expect(wy, closeTo(dy, 0.1));
      int ink(List<int> reds) => reds.fold(0, (s, r) => s + 255 - r);
      expect(ink(wrapped) / ink(direct), closeTo(1, 0.05));
      rasters.dispose();
    });
  });

  testWidgets('a bigger scale renders the words again, sharp', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final p = _paragraph();
      final rasters = FilmTextRasters();
      await _render((c) {
        FilmTextCanvas(c, rasters).drawParagraph(p, const Offset(10, 10));
      });
      await _render((c) {
        FilmTextCanvas(c, rasters)
          ..scale(2)
          ..drawParagraph(p, const Offset(5, 5));
      });
      expect(rasters.length, 2);
      rasters.dispose();
    });
  });

  testWidgets('everything else goes straight to the canvas', (tester) async {
    await tester.runAsync(() async {
      final rasters = FilmTextRasters();
      final ((x, y), _) = await _render((c) {
        final canvas = FilmTextCanvas(c, rasters)
          ..save()
          ..translate(100, 30);
        expect(canvas.getSaveCount(), 2);
        canvas
          ..drawRect(
            const Rect.fromLTWH(0, 0, 20, 20),
            Paint()..color = const Color(0xFF000000),
          )
          ..restore();
      });
      expect(x, closeTo(109.5, 0.01));
      expect(y, closeTo(39.5, 0.01));
      expect(rasters.length, 0);
    });
  });
}
