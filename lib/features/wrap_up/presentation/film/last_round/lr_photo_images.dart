import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../sky_story/sky_photo_images.dart';
import 'last_round_scene_spec.dart';
import 'last_round_story.dart';
import 'last_round_timeline.dart';
import 'lr_close_painter.dart';
import 'lr_props.dart';

/// The film's photos, decoded at two sizes (#476): sheet, wall and Finale
/// prints small; zooms and the moments' prints large. Every image is
/// ready before the first frame (or has had 5 s).
class LrPhotoImages implements LrPhotoSource {
  LrPhotoImages(
    ImageProvider? Function(String id) photo, {
    required LastRoundStory story,
    required LastRoundTimeline timeline,
  }) : _thumbs = SkyPhotoImages((id) => thumbProvider(photo, id)),
       _large = SkyPhotoImages((id) => largeProvider(photo, id)) {
    final (:thumbs, :large) = idsFor(story, timeline);
    _thumbs.load(thumbs);
    _large.load(large);
  }

  static const thumbWidth = 256;
  static const largeWidth = 960;

  final SkyPhotoImages _thumbs;
  final SkyPhotoImages _large;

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

  /// Which photos the film shows, at which size.
  static ({List<String> thumbs, List<String> large}) idsFor(
    LastRoundStory story,
    LastRoundTimeline timeline,
  ) {
    final thumbs = <String>{};
    final large = <String>{};
    for (final scene in timeline.scenes) {
      switch (scene.spec) {
        case LrCardSpec(:final chapter, :final look, :final zoomTiles):
          final own = story.chapters[chapter].cardPhotos;
          final earlier = story.earlierPhotos(chapter);
          final count = look.shownFor(
            own.length,
            earlier: look == LrCardKind.wall ? earlier.length : 0,
          );
          for (var k = 0; k < count; k++) {
            thumbs.add(
              k < own.length
                  ? own[k].id
                  : earlier[(k - own.length) % earlier.length].id,
            );
          }
          for (final k in zoomTiles) {
            if (k < own.length) large.add(own[k].id);
          }
        case LrMomentSpec(:final chapter, :final index):
          for (final p in story.chapters[chapter].moments[index].photos) {
            large.add(p.id);
          }
        default:
      }
    }
    if (story.note?.photo case final p?) large.add(p.id);
    final finale = story.finaleIds;
    final cells = LrClosePainter.cells.length;
    for (var k = 0; k < cells && finale.isNotEmpty; k++) {
      thumbs.add(finale[(k * finale.length / cells).floor() % finale.length]);
    }
    return (thumbs: thumbs.toList(), large: large.toList());
  }

  @override
  ui.Image? thumb(String id) => _thumbs[id];

  @override
  ui.Image? large(String id) => _large[id];

  Future<void> ready({Duration cap = const Duration(seconds: 5)}) =>
      Future.wait([_thumbs.ready, _large.ready]).timeout(
        cap,
        onTimeout: () => [],
      );

  void dispose() {
    _thumbs.dispose();
    _large.dispose();
  }
}
