import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_balloon.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_finale.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_pair.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import 'sk_render_helper.dart';

// #594: the pair scene's camera keeps the whole iced coffee (plate 06's top
// edge) in frame, with both prints, their captions and the note line; the
// ending hands the Sunkissed balloon off to the shared Storyni mark.
//
// SK_FRAMES=<dir> also writes the pair scene at the camera's start, middle
// and end, and the ending's last 3 s, as PNGs (the PR's attachments).
void main() {
  setUpAll(loadSkFonts);

  const pair = SkPairScene();
  const w = SkFrame.width;
  const h = SkFrame.height;

  SkSceneSpec pairSpec(int beats) => SkSceneSpec(
    type: SkSceneType.pair,
    start: 0,
    dur: beats * SkFrame.beat,
    photos: skTestPhotos(3),
    line: 'Iced coffee before the beach, again',
  );

  group('pair camera', () {
    for (final beats in [7, 8, 10]) {
      test('$beats beats: the glass is never cropped at the top', () {
        final s = pairSpec(beats);
        for (var i = 0; i <= 100; i++) {
          final c = pair.cam(s, s.dur * i / 100);
          // The plate's top edge (the glass runs off it in the art) is at
          // the screen's top: nothing of the glass is cut by the camera.
          expect(c.toScreen(0, 0).dy, closeTo(0, 0.01));
        }
      });

      test('$beats beats: prints, captions and the note line fit', () {
        final s = pairSpec(beats);
        for (var i = 0; i <= 100; i++) {
          final u = s.dur * i / 100;
          final c = pair.cam(s, u);
          for (final q in SkPairScene.windows) {
            final tl = c.toScreen(q.left * w, q.top * h);
            final br = c.toScreen(q.right * w, q.bottom * h);
            expect(tl.dx, greaterThan(0));
            expect(br.dx, lessThan(w));
            expect(br.dy, lessThan(h));
            // The caption under the print.
            expect(c.toScreen(0, h * 0.625 + 14).dy, lessThan(h));
          }
          // The note line's two rows (34 px each) under the windows.
          expect(c.toScreen(0, h * 0.83).dy + 34 * c.s, lessThan(h - 8));
        }
      });
    }
  });

  group('ending', () {
    test('the balloon dissolves as the Storyni mark rises in', () {
      const d = 6 * SkFrame.beat;
      // Fully the balloon at first, fully the mark at the end.
      expect(SkEndingScene.markAt(0), 0);
      expect(SkEndingScene.markAt(1), 1);
      final early = SkBalloon.pose(SkBalloonScene.ending, 0, d)!;
      expect(early.alpha, 1);
      final late = SkBalloon.pose(SkBalloonScene.ending, d * 0.9, d)!;
      expect(late.alpha, 0);
      // They overlap: the mark starts before the balloon is gone.
      expect(SkEndingScene.markIn.from, lessThan(SkBalloon.endingRise));
      expect(SkEndingScene.markIn.from, greaterThan(SkBalloon.endingFade));
      // The brand line writes on under the mark, inside the frame.
      expect(SkEndingScene.brandY, greaterThan(SkEndingScene.markY));
      expect(
        SkEndingScene.markY * h + SkEndingScene.markHeight / 2,
        lessThan(SkEndingScene.brandY * h - 12),
      );
    });

    test('it reuses the shared balloon mark', () {
      expect(SkEndingScene.mark.size, const ui.Size(200, 292));
    });
  });

  final out = Platform.environment['SK_FRAMES'];
  if (out == null) return;

  testWidgets('writes the frames', (tester) async {
    await tester.runAsync(() async {
      Directory(out).createSync(recursive: true);
      final images = SkTestImages();
      final pairS = pairSpec(8);
      const endS = SkSceneSpec(
        type: SkSceneType.ending,
        start: 0,
        dur: 8 * SkFrame.beat,
        balloon: true,
      );
      await images.load(pairS.photos);
      Future<void> write(SkSceneSpec s, double u, String name) async {
        final frame = skFrame(images, s, u, width: 1080);
        final png = await frame.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
        frame.dispose();
      }

      for (final (f, tag) in [(0.0, 'start'), (0.5, 'middle'), (1.0, 'end')]) {
        await write(pairS, pairS.dur * f, 'sk_pair_$tag');
      }
      for (var i = 0; i <= 6; i++) {
        final u = endS.dur - 3 + i * 0.5;
        await write(endS, u, 'sk_ending_${u.toStringAsFixed(1)}s');
      }
      images.dispose();
    });
  });
}
