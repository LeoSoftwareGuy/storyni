import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../film_cover_image.dart';
import 'golden_vows_album.dart';
import 'golden_vows_album_painter.dart';
import 'golden_vows_heart.dart';
import 'golden_vows_story.dart';

/// The frames Golden Vows draws its photos in, in its 1080 × 1920 units,
/// for decoding each photo just large enough (#639): a page's photo zoomed
/// to [GoldenVowsAlbum.zoomTo], and seen through the page turn, whose
/// perspective brings the leaf's outer edge closer as it swings away.
abstract final class GvPhotoSizes {
  /// Pixels per film unit at most, on this screen or in a saved video.
  static double pixelScale() =>
      FilmCoverImage.pixelScale(designWidth: 1080, designHeight: 1920);

  /// How much closer the page turn brings a photo whose outer edge is at
  /// [right]: `perspective / (perspective − distance from the spine)`, the
  /// most a point there is magnified (as the leaf stands edge-on). 20 more
  /// for a print's tilt.
  static double turn(double right) =>
      1 /
      (1 - (right + 20 - GoldenVowsAlbum.spineX) / GoldenVowsAlbum.perspective);

  /// A page photo [box] at [right]: zoomed and turned.
  static FilmCoverBox _page(Size box, double right) =>
      FilmCoverBox(box * (GoldenVowsAlbum.zoomTo * turn(right)));

  /// Each album photo → its largest frame: the hero page's photo, a
  /// chapter page's print, or a carousel print (its width follows the
  /// photo's shape between 0.68 and 1.45, so a box 0.68 × as wide as tall
  /// covers it whatever the shape).
  static Map<String, FilmCoverBox> album(GoldenVowsStory story) {
    final boxes = <String, FilmCoverBox>{};
    void need(String id, FilmCoverBox box) =>
        boxes[id] = boxes[id] == null ? box : boxes[id]! | box;

    final hero = GoldenVowsAlbumPainter.heroPhotoRect;
    for (final h in story.heroes) {
      need(h.photoId, _page(hero.size, hero.right));
    }
    for (final (i, chapter) in story.chapters.indexed) {
      final spots = GvChapterLayouts.forChapter(i, chapter.layout);
      final ids = chapter.photoIds.take(GoldenVowsStory.maxChapterPhotos);
      for (final (j, id) in ids.indexed) {
        if (j >= spots.length) break;
        final (x, _, w, h, _) = spots[j];
        // The print's 14-unit border.
        need(id, _page(Size(w - 28, h - 28), x + w - 14));
      }
    }
    if (story.hasCarousel) {
      const height = GvCarouselLayout.photoHeight;
      for (final id in story.carousel!.photoIds.take(
        GoldenVowsStory.maxCarouselPhotos,
      )) {
        need(
          id,
          _page(
            const Size(height * 0.68, height),
            GvCarouselLayout.window.right,
          ),
        );
      }
    }
    return boxes;
  }

  /// A heart tile's photo, for a heart of [photoCount] photos, as the
  /// heart beats to 1.05.
  static FilmCoverBox heart(int photoCount) {
    final heart = GoldenVowsHeart(start: 0, photoCount: photoCount);
    return FilmCoverBox(
      Size.square(math.max(1, heart.tileSize - 2 * heart.border) * 1.05),
    );
  }
}
