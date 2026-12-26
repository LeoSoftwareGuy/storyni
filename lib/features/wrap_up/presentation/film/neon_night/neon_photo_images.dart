import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../sky_story/sky_photo_images.dart';
import 'neon_chapter_card.dart';
import 'neon_chapter_card_painter.dart';
import 'neon_heart.dart';
import 'neon_night_scene_spec.dart';
import 'neon_night_story.dart';
import 'neon_night_texts.dart';
import 'neon_night_timeline.dart';

/// The film's photos, decoded at two sizes (#363): every contact-sheet
/// tile small; only the laser zooms' picks and the moments' photos, which
/// fill big frames, large. So a 200-photo night stays light.
class NeonPhotoImages implements NeonPhotoSource {
  NeonPhotoImages(
    ImageProvider? Function(String id) photo, {
    required NeonNightStory story,
    required NeonNightTimeline timeline,
  }) : _thumbs = SkyPhotoImages((id) => thumbProvider(photo, id)),
       _large = SkyPhotoImages((id) => largeProvider(photo, id)),
       _tiles = SkyPhotoImages(
         (id) => tileProvider(photo, id),
         group: 'tiles',
       ) {
    final (:thumbs, :large, :tiles) = idsFor(story, timeline);
    _thumbs.load(thumbs);
    _large.load(large);
    _tiles.load(tiles);
  }

  static const thumbWidth = 256;
  static const largeWidth = 960;

  /// The heart's 40 px tiles: a 200-photo heart stays about 7 MB.
  static const tileWidth = 96;

  final SkyPhotoImages _thumbs;
  final SkyPhotoImages _large;
  final SkyPhotoImages _tiles;

  static ImageProvider? tileProvider(
    ImageProvider? Function(String id) photo,
    String id,
  ) {
    final full = photo(id);
    return full == null ? null : ResizeImage(full, width: tileWidth);
  }

  static ImageProvider? thumbProvider(
    ImageProvider? Function(String id) photo,
    String id,
  ) {
    final full = photo(id);
    return full == null ? null : ResizeImage(full, width: thumbWidth);
  }

  static ImageProvider? largeProvider(
    ImageProvider? Function(String id) photo,
    String id,
  ) {
    final full = photo(id);
    return full == null ? null : ResizeImage(full, width: largeWidth);
  }

  /// Which photos the film shows: every sheet tile small; the zoom picks
  /// and the moments' photos large; the heart's tiny.
  static ({List<String> thumbs, List<String> large, List<String> tiles}) idsFor(
    NeonNightStory story,
    NeonNightTimeline timeline,
  ) {
    final thumbs = <String>[];
    final large = <String>[];
    for (final scene in timeline.scenes) {
      if (scene.spec case final NnChapterCardSpec spec) {
        final chapter = story.chapters[spec.chapter];
        final sheet = NnContactSheet.forPhotos(chapter.cardPhotos.length);
        thumbs.addAll([
          for (var k = 0; k < sheet.tiles.length; k++) chapter.cardPhotos[k].id,
        ]);
        final timing = NnCardTiming(
          chapterNumber: spec.chapter + 1,
          beats: spec.beats,
          zooms: spec.zooms,
          tiles: sheet.tiles.length,
          zoomTiles:
              spec.zoomTiles ??
              NnChapterTexts.zoomTilesFor(chapter, spec.chapter + 1),
          beat: timeline.beat,
        );
        large.addAll([
          for (final k in timing.zoomTiles) chapter.cardPhotos[k].id,
          for (final moment in chapter.moments)
            for (final photo in moment.photos) photo.id,
        ]);
      }
    }
    // The Note's background is blurred: the small decode is plenty.
    if (story.note?.photo case final photo?) thumbs.add(photo.id);
    final all = story.heartIds;
    final heart = NnHeart(photos: all.length);
    final tiles = {
      for (var k = 0; k < heart.cells.length; k++) all[heart.photoFor(k)],
    };
    return (
      thumbs: thumbs.toSet().toList(),
      large: large.toSet().toList(),
      tiles: tiles.toList(),
    );
  }

  @override
  ui.Image? thumb(String id) => _thumbs[id];

  @override
  ui.Image? large(String id) => _large[id];

  @override
  ui.Image? tile(String id) => _tiles[id];

  /// Completes once every photo has loaded or failed, or after [cap]: a
  /// photo that never answers paints its empty mat instead of holding the
  /// film forever.
  Future<void> ready({Duration cap = const Duration(seconds: 5)}) =>
      Future.wait([
        _thumbs.ready,
        _large.ready,
        _tiles.ready,
      ]).timeout(cap, onTimeout: () => []);

  void addListener(VoidCallback listener) {
    _thumbs.addListener(listener);
    _large.addListener(listener);
    _tiles.addListener(listener);
  }

  void dispose() {
    _thumbs.dispose();
    _large.dispose();
    _tiles.dispose();
  }
}
