import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../film_cover_image.dart';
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
/// fill big frames, large. So a 200-photo night stays light. Each just
/// covers the largest frame it's drawn in at that size, on this screen or
/// in a saved video (#639).
class NeonPhotoImages implements NeonPhotoSource {
  factory NeonPhotoImages(
    ImageProvider? Function(String id) photo, {
    required NeonNightStory story,
    required NeonNightTimeline timeline,
    double? scale,
  }) {
    final k = scale ?? pixelScale();
    final (:thumbs, :large, :tiles) = boxesFor(story, timeline);
    final images = NeonPhotoImages._(
      SkyPhotoImages((id) => provider(photo, id, thumbs[id], k)),
      SkyPhotoImages((id) => provider(photo, id, large[id], k)),
      SkyPhotoImages((id) => provider(photo, id, tiles[id], k), group: 'tiles'),
    );
    images._thumbs.load(thumbs.keys);
    images._large.load(large.keys);
    images._tiles.load(tiles.keys);
    return images;
  }

  NeonPhotoImages._(this._thumbs, this._large, this._tiles);

  final SkyPhotoImages _thumbs;
  final SkyPhotoImages _large;
  final SkyPhotoImages _tiles;

  /// Pixels per frame unit at most, on this screen or in a saved video.
  static double pixelScale() =>
      FilmCoverImage.pixelScale(designWidth: 1080, designHeight: 1920);

  /// [id] decoded to cover [box] (frame units) at [scale] pixels a unit,
  /// from the photo's own shape (#639); null without a photo or a box.
  static ImageProvider? provider(
    ImageProvider? Function(String id) photo,
    String id,
    FilmCoverBox? box,
    double scale,
  ) {
    final full = photo(id);
    if (full == null || box == null) return null;
    return FilmCoverImage.box(full, box * scale);
  }

  /// The largest frame each kind of moment draws a photo in, in frame
  /// units (#639), with the moment's camera, punch-ins and the cuts in and
  /// out at their closest. Measured over every frame of the example films
  /// with every photo shape in every slot, then 3 % more for the moments
  /// between frames. A width of 0: the frame is as wide as the photo's
  /// shape makes it (the Peak's and the split's fixed-height panels).
  static final _moments = <NnMomentType, FilmCoverBox>{
    NnMomentType.burst: _box(930, 578),
    NnMomentType.peak: _box(0, 1268),
    NnMomentType.split: _box(0, 1142),
    NnMomentType.timeline: _box(464, 590),
  };

  /// A card's laser zoom on one of its photos, measured the same way.
  static final _zoom = _box(814, 814);

  /// A heart tile ([NnHeart.tileSize]) as the heart beats, measured.
  static final _heart = _box(59, 59);

  static FilmCoverBox _box(double w, double h) =>
      FilmCoverBox(Size(w, h) * 1.03);

  /// A contact-sheet tile as it pops in (a little larger, measured).
  static FilmCoverBox _tile(Rect tile) => FilmCoverBox(tile.size * 1.1);

  /// Which photos the film shows and the frame each is drawn in: every
  /// sheet tile small; the zoom picks and the moments' photos large; the
  /// heart's tiny.
  static ({
    Map<String, FilmCoverBox> thumbs,
    Map<String, FilmCoverBox> large,
    Map<String, FilmCoverBox> tiles,
  })
  boxesFor(NeonNightStory story, NeonNightTimeline timeline) {
    final thumbs = <String, FilmCoverBox>{};
    final large = <String, FilmCoverBox>{};
    void need(Map<String, FilmCoverBox> into, String id, FilmCoverBox box) =>
        into[id] = into[id] == null ? box : into[id]! | box;

    // Each chapter's moments, in order, by type.
    final types = <int, List<NnMomentType>>{};
    for (final scene in timeline.scenes) {
      if (scene.spec case final NnMomentSpec spec) {
        (types[spec.chapter] ??= []).add(spec.type);
      }
    }
    for (final scene in timeline.scenes) {
      if (scene.spec case final NnChapterCardSpec spec) {
        final chapter = story.chapters[spec.chapter];
        final sheet = NnContactSheet.forPhotos(chapter.cardPhotos.length);
        for (var k = 0; k < sheet.tiles.length; k++) {
          need(thumbs, chapter.cardPhotos[k].id, _tile(sheet.tiles[k]));
        }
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
        for (final k in timing.zoomTiles) {
          need(large, chapter.cardPhotos[k].id, _zoom);
        }
        final kinds = types[spec.chapter] ?? const <NnMomentType>[];
        for (final (j, moment) in chapter.moments.indexed) {
          final box = j < kinds.length
              ? _moments[kinds[j]] ?? _zoom
              : _moments.values.reduce((a, b) => a | b);
          for (final photo in moment.photos) {
            need(large, photo.id, box);
          }
        }
      }
    }
    // The Note's background is blurred: a hero tile's decode is plenty.
    if (story.note?.photo case final photo?) {
      need(thumbs, photo.id, _tile(NnContactSheet.forPhotos(4).tiles.first));
    }
    final all = story.heartIds;
    final heart = NnHeart(photos: all.length);
    final tiles = {
      for (var k = 0; k < heart.cells.length; k++)
        all[heart.photoFor(k)]: _heart,
    };
    return (thumbs: thumbs, large: large, tiles: tiles);
  }

  /// Which photos the film shows, as [boxesFor] lists them.
  static ({List<String> thumbs, List<String> large, List<String> tiles}) idsFor(
    NeonNightStory story,
    NeonNightTimeline timeline,
  ) {
    final (:thumbs, :large, :tiles) = boxesFor(story, timeline);
    return (
      thumbs: thumbs.keys.toList(),
      large: large.keys.toList(),
      tiles: tiles.keys.toList(),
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
