import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_balloon.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_draw.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_layers.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_print.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

void main() {
  group('print geometry (spec §0)', () {
    test('instant print: 0.88 w window, 0.06 / 0.25 borders', () {
      for (final (o, a) in [
        (SkOrientation.portrait, 0.82),
        (SkOrientation.square, 1.0),
        (SkOrientation.landscape, 1.22),
      ]) {
        final d = SkPrintDims.of(o, 100, SkPrintKind.print);
        expect(d.ww, closeTo(88, 1e-9));
        expect(d.wh, closeTo(88 / a, 1e-9));
        expect(d.wx, closeTo(6, 1e-9));
        expect(d.wy, closeTo(6, 1e-9));
        expect(d.h, closeTo(6 + 88 / a + 25, 1e-9));
      }
    });

    test('postcard: 0.045 w border, aspect 0.70 portrait or 1.42', () {
      final p = SkPrintDims.of(
        SkOrientation.portrait,
        100,
        SkPrintKind.postcard,
      );
      expect(p.h, closeTo(100 / 0.7, 1e-9));
      expect(p.wx, closeTo(4.5, 1e-9));
      final l = SkPrintDims.of(
        SkOrientation.landscape,
        100,
        SkPrintKind.postcard,
      );
      expect(l.h, closeTo(100 / 1.42, 1e-9));
      expect(l.wh, closeTo(100 / 1.42 - 9, 1e-9));
    });

    test('stamp: aspect 1.2, photo inset 0.1 w', () {
      final s = SkPrintDims.of(SkOrientation.square, 100, SkPrintKind.stamp);
      expect(s.h, closeTo(120, 1e-9));
      expect((s.wx, s.ww, s.wh), (10.0, 80.0, 100.0));
    });

    test('orientation follows the photo\'s shape', () {
      expect(SkOrientation.of(0.75), SkOrientation.portrait);
      expect(SkOrientation.of(1.0), SkOrientation.square);
      expect(SkOrientation.of(1.333), SkOrientation.landscape);
    });
  });

  group('cover crop', () {
    test('cuts one axis only, centred across, 40 % from the top', () {
      // A tall photo in a wide window: cut vertically, biased to the top.
      final tall = SkPrint.coverCrop(300, 600, 200, 100);
      expect(tall.left, 0);
      expect(tall.width, 300);
      expect(tall.height, closeTo(150, 1e-9));
      expect(tall.top, closeTo((600 - 150) * 0.4, 1e-9));
      // A wide photo in a tall window: cut horizontally, centred.
      final wide = SkPrint.coverCrop(600, 300, 100, 200);
      expect(wide.top, 0);
      expect(wide.height, 300);
      expect(wide.width, closeTo(150, 1e-9));
      expect(wide.left, closeTo(225, 1e-9));
    });

    test('a photo of the window\'s own shape is not cropped', () {
      final r = SkPrint.coverCrop(400, 300, 200, 150);
      expect((r.left, r.top, r.width, r.height), (0.0, 0.0, 400.0, 300.0));
    });

    test(
      'a window clamped to the photo\'s orientation never cuts both axes',
      () {
        for (final (o, w, h) in [
          (SkOrientation.portrait, 750.0, 1000.0),
          (SkOrientation.square, 800.0, 800.0),
          (SkOrientation.landscape, 1000.0, 750.0),
        ]) {
          final d = SkPrintDims.of(o, 100, SkPrintKind.print);
          final r = SkPrint.coverCrop(w, h, d.ww, d.wh);
          expect(r.width == w || r.height == h, isTrue);
        }
      },
    );
  });

  group('develop (spec §0)', () {
    test('starts at about 25 % colour, never a blank frame', () {
      // The milky layer at 0.75 alpha: the photo shows at 25 %.
      expect(SkDraw.developMilk(0), closeTo(0.75, 1e-12));
    });

    test('is gone when developed', () {
      expect(SkDraw.developMilk(1), closeTo(0, 1e-12));
    });

    test('only fades', () {
      var last = 1.0;
      for (var i = 0; i <= 20; i++) {
        final v = SkDraw.developMilk(i / 20);
        expect(v, lessThanOrEqualTo(last + 1e-12));
        last = v;
      }
    });
  });

  group('balloon (spec §4)', () {
    test('every scene has a path, with the entries and exits of the spec', () {
      expect(SkBalloonScene.values.length, 8);
      for (final s in SkBalloonScene.values) {
        expect(SkBalloon.pose(s, 1, 8), isNotNull);
      }
      // Opening: enters from the top edge, leaves by the right edge.
      expect(SkBalloon.pose(SkBalloonScene.opening, 0, 8)!.y, lessThan(0));
      expect(
        SkBalloon.pose(SkBalloonScene.opening, 8, 8)!.x,
        greaterThan(SkFrame.width),
      );
      // Day: enters by the left edge, leaves by the top edge.
      expect(SkBalloon.pose(SkBalloonScene.day, 0, 7)!.x, lessThan(0));
      expect(SkBalloon.pose(SkBalloonScene.day, 7, 7)!.y, lessThan(0));
      // Water: in by the right edge, out by the left edge.
      expect(
        SkBalloon.pose(SkBalloonScene.water, 0, 9)!.x,
        greaterThan(SkFrame.width),
      );
      expect(SkBalloon.pose(SkBalloonScene.water, 9, 9)!.x, lessThan(0));
      // Night: rises from the bottom-left corner and fades out.
      final n0 = SkBalloon.pose(SkBalloonScene.night, 0, 9)!;
      expect(n0.x, lessThan(0));
      expect(n0.y, greaterThan(SkFrame.height * 0.95));
      expect(SkBalloon.pose(SkBalloonScene.night, 9, 9)!.alpha, 0);
      // Ending: rises and shrinks, then dissolves into the Storyni mark
      // (#594).
      final rest = SkBalloon.pose(SkBalloonScene.ending, 7, 7)!;
      expect(rest.s, closeTo(10, 1e-9));
      expect(rest.alpha, 0);
      expect(
        SkBalloon.pose(SkBalloonScene.ending, 0, 7)!.s,
        greaterThan(rest.s),
      );
      // The 2+ places page has only the shadow.
      expect(SkBalloon.pose(SkBalloonScene.route, 5, 10)!.shadow, isTrue);
    });

    test('the balloon is always moving', () {
      for (final s in SkBalloonScene.values) {
        final a = SkBalloon.pose(s, 2.0, 8)!;
        final b = SkBalloon.pose(s, 2.1, 8)!;
        expect(a.x != b.x || a.y != b.y || a.s != b.s, isTrue, reason: '$s');
      }
    });
  });

  group('grain', () {
    test('is re-picked 24 times a second, from a seeded hash', () {
      final a = SkLayers.grainAt(0.0);
      final same = SkLayers.grainAt(0.04);
      final next = SkLayers.grainAt(1 / 24 + 0.001);
      expect(same.tile, a.tile);
      expect((same.ox, same.oy), (a.ox, a.oy));
      expect((next.tile, next.ox, next.oy), isNot((a.tile, a.ox, a.oy)));
      for (var i = 0; i < 100; i++) {
        final g = SkLayers.grainAt(i / 24);
        expect(g.tile, inInclusiveRange(0, 3));
        expect(g.ox, inInclusiveRange(-192, 0));
        expect(g.oy, inInclusiveRange(-192, 0));
      }
    });
  });

  test('every plate and sprite is bundled', () {
    final files = [
      for (final p in SkPlate.values) p.asset,
      for (final s in SkSprite.values) s.asset,
    ];
    for (final f in files) {
      expect(File(f).existsSync(), isTrue, reason: f);
    }
  });

  test('the bundled plates stay small (app size, #551)', () {
    var bytes = 0;
    for (final p in SkPlate.values) {
      bytes += File(p.asset).lengthSync();
    }
    expect(bytes, lessThan(8 * 1024 * 1024));
  });

  test('a print draws without a photo and without throwing', () {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    const photo = SkPrintPhoto(
      image: null,
      orientation: SkOrientation.landscape,
    );
    for (final kind in SkPrintKind.values) {
      final d = SkPrint.draw(
        canvas,
        photo,
        270,
        480,
        160,
        -0.05,
        style: SkPrintStyle(
          kind: kind,
          alpha: 0.8,
          lift: 0.5,
          develop: 0.4,
          sweep: 0.5,
          light: 0.2,
          capP: 1,
          caption: 'Siena',
          peg: true,
        ),
      );
      expect(d.w, 160);
    }
    recorder.endRecording().dispose();
  });
}
