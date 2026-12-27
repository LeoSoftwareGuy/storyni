import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_album.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_album_painter.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/gv_photo_sizes.dart';

/// The most the page turn stretches any point of [frame] (frame units per
/// page unit, along either axis), over the whole turn: the hinge as the
/// painter draws it, sampled on a grid.
double _mostStretch(Rect frame) {
  var most = 0.0;
  for (var deg = 0.0; deg >= GoldenVowsAlbum.turnTo; deg -= 1) {
    final m = GoldenVowsAlbum.hinge(deg).storage;
    Offset at(double x, double y) {
      final w = m[3] * x + m[7] * y + m[15];
      return Offset(
        (m[0] * x + m[4] * y + m[12]) / w,
        (m[1] * x + m[5] * y + m[13]) / w,
      );
    }

    const n = 20;
    for (var i = 0; i <= n; i++) {
      for (var j = 0; j <= n; j++) {
        final x = frame.left + frame.width * i / n;
        final y = frame.top + frame.height * j / n;
        final p = at(x, y);
        most = math.max(
          most,
          math.max((at(x + 1, y) - p).distance, (at(x, y + 1) - p).distance),
        );
      }
    }
  }
  return most;
}

void main() {
  group('Golden Vows decodes for the page turn (#639)', () {
    test('the hero photo', () {
      final hero = GoldenVowsAlbumPainter.heroPhotoRect;
      final most = _mostStretch(hero);
      // Its outer edge comes closest: ~1.47 × as the leaf stands edge-on.
      expect(most, greaterThan(1.4));
      expect(most, lessThanOrEqualTo(GvPhotoSizes.turn(hero.right)));
    });

    test('every chapter print', () {
      for (final spots in [
        GvChapterLayouts.a,
        GvChapterLayouts.b,
        GvChapterLayouts.c,
        GvChapterLayouts.b2,
      ]) {
        for (final (x, y, w, h, _) in spots) {
          final photo = Rect.fromLTWH(x + 14, y + 14, w - 28, h - 28);
          expect(
            _mostStretch(photo),
            lessThanOrEqualTo(GvPhotoSizes.turn(photo.right)),
          );
        }
      }
    });

    test('the carousel, anywhere in its window', () {
      const window = GvCarouselLayout.window;
      expect(
        _mostStretch(window),
        lessThanOrEqualTo(GvPhotoSizes.turn(window.right)),
      );
    });

    test('every album photo has a frame; a heart tile beats to 1.05', () {
      final story = GoldenVowsFixtures.wedding;
      final boxes = GvPhotoSizes.album(story);
      expect(boxes.keys.toSet(), story.albumPhotoIds.toSet());
      // A 3:4 photo on the hero page: 712 × 800, zoomed 1.08, turned.
      final hero = boxes[story.heroes.first.photoId]!.at(0.75);
      final k =
          GoldenVowsAlbum.zoomTo *
          GvPhotoSizes.turn(GoldenVowsAlbumPainter.heroPhotoRect.right);
      expect(hero.width, closeTo(712 * k, 1e-6));
      expect(hero.height, closeTo(800 * k, 1e-6));
      expect(GvPhotoSizes.heart(60).at(1).width, greaterThan(40));
    });
  });
}
