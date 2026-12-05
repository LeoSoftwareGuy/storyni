import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../domain/entities/wrap_up_field_notes.dart';
import '../sky_story/sky_photo_images.dart';
import 'field_notes_story.dart';
import 'fn_photos.dart';
import 'fn_random.dart';
import 'fn_scenes.dart';
import 'fn_tokens.dart';

/// Everything a Field Notes film draws, decoded before its first frame
/// (#494, spec §11 "Preload"): the backgrounds its scenes use, every photo
/// once — at the largest size a scene of it shows (at most 1080 px on the
/// long side) — and the grain tile. Nothing loads mid-film.
class FnImages implements FnPhotoSource, FnBackgroundSource {
  factory FnImages(
    ImageProvider? Function(String id) photo, {
    required FieldNotesStory story,
    FnSeason season = FnSeason.green,
  }) {
    final sizes = sizesFor(story);
    final images = FnImages._(
      SkyPhotoImages((id) => sized(photo, id, sizes[id])),
      SkyPhotoImages(
        (key) => backgroundProvider(FnBg.values.byName(key), season),
      ),
    );
    images._photos.load(sizes.keys);
    images._backgrounds.load([
      for (final bg in backgroundsFor(story)) bg.name,
    ]);
    return images;
  }

  FnImages._(this._photos, this._backgrounds);

  /// The long side a photo is decoded at, by the scenes that show it.
  static const largeSide = 1080;
  static const mediumSide = 560;
  static const thumbSide = 256;

  final SkyPhotoImages _photos;
  final SkyPhotoImages _backgrounds;

  /// [id] decoded at most [side] px on its long side (#494).
  static ImageProvider? sized(
    ImageProvider? Function(String id) photo,
    String id,
    int? side,
  ) {
    final full = photo(id);
    if (full == null) return null;
    // `fit` keeps the shape inside the box — after the decoder has turned
    // the photo upright by its EXIF orientation.
    return ResizeImage(
      full,
      width: side ?? thumbSide,
      height: side ?? thumbSide,
      policy: ResizeImagePolicy.fit,
    );
  }

  /// [bg]'s image as the film decodes it.
  static ImageProvider backgroundProvider(
    FnBg bg, [
    FnSeason season = FnSeason.green,
  ]) {
    final asset = AssetImage(FnBackgrounds.asset(season, bg));
    // The panorama is panned at full height; portrait backgrounds are
    // shown at the frame's width at most.
    return bg == FnBg.clothes ? asset : ResizeImage(asset, width: 1080);
  }

  /// Each photo the film shows → the long side it is decoded at.
  static Map<String, int> sizesFor(FieldNotesStory story) {
    final sizes = <String, int>{};
    void need(FnPhoto p, int side) {
      final had = sizes[p.id];
      if (had == null || had < side) sizes[p.id] = side;
    }

    need(story.cover, largeSide);
    for (final s in story.scenes) {
      final side = switch (s.type) {
        WrapUpFnSceneType.hero ||
        WrapUpFnSceneType.lake ||
        WrapUpFnSceneType.note ||
        WrapUpFnSceneType.opening ||
        WrapUpFnSceneType.closing => largeSide,
        WrapUpFnSceneType.chapter ||
        WrapUpFnSceneType.specimen ||
        WrapUpFnSceneType.filmstrip ||
        WrapUpFnSceneType.campfire => mediumSide,
        _ => thumbSide,
      };
      for (final p in s.photos) {
        need(p, side);
      }
    }
    for (final p in story.finalePhotos) {
      need(p, thumbSide);
    }
    return sizes;
  }

  /// The backgrounds [story]'s scenes draw on.
  static Set<FnBg> backgroundsFor(FieldNotesStory story) => {
    for (final s in story.scenes)
      ...switch (s.type) {
        WrapUpFnSceneType.opening => [FnBg.trailhead],
        WrapUpFnSceneType.plan => [FnBg.plan],
        WrapUpFnSceneType.daytrans =>
          story.variant == WrapUpFnVariant.route
              ? [FnBg.routemap]
              : [FnBg.campmorning],
        WrapUpFnSceneType.chapter => [FnBg.clothes],
        WrapUpFnSceneType.hero => [FnBg.hero],
        WrapUpFnSceneType.lake => [FnBg.lake],
        WrapUpFnSceneType.specimen => [FnBg.blanket],
        WrapUpFnSceneType.filmstrip => [FnBg.trail],
        WrapUpFnSceneType.note => [FnBg.notes],
        WrapUpFnSceneType.campfire => [FnBg.campfire],
        WrapUpFnSceneType.roll => [FnBg.paper],
        WrapUpFnSceneType.finale => [FnBg.mosaic],
        WrapUpFnSceneType.closing => [FnBg.closing],
      },
  };

  @override
  ui.Image? image(String id) => _photos[id];

  @override
  ui.Image? background(FnBg bg) => _backgrounds[bg.name];

  Timer? _cap;

  /// Every image has arrived or failed (or [cap] passed). The cap's timer
  /// goes with [dispose].
  Future<void> ready({Duration cap = const Duration(seconds: 8)}) {
    final done = Completer<void>();
    _cap?.cancel();
    _cap = Timer(cap, () {
      if (!done.isCompleted) done.complete();
    });
    unawaited(
      Future.wait([_photos.ready, _backgrounds.ready]).then((_) {
        _cap?.cancel();
        if (!done.isCompleted) done.complete();
      }),
    );
    return done.future;
  }

  void dispose() {
    _cap?.cancel();
    _photos.dispose();
    _backgrounds.dispose();
  }
}

/// The film grain (#494): the engine's seeded 256 px tile — 9000 light
/// and dark specks from `rng(77)` — made once.
abstract final class FnGrain {
  static ui.Image? _cached;

  static ui.Image? get cached => _cached;

  static ui.Image make() {
    final hit = _cached;
    if (hit != null) return hit;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final g = fnRng(77);
    for (var i = 0; i < 9000; i++) {
      final light = g.next() < 0.5;
      final color = light
          ? Color.fromRGBO(255, 255, 255, g.next() * 0.5)
          : Color.fromRGBO(0, 0, 0, g.next() * 0.55);
      canvas.drawRect(
        Rect.fromLTWH(
          g.next() * 256,
          g.next() * 256,
          1 + g.next(),
          1 + g.next(),
        ),
        Paint()..color = color,
      );
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(256, 256);
    picture.dispose();
    return _cached = image;
  }
}
