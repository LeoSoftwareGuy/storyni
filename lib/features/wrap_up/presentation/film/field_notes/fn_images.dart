import 'dart:async';
import 'dart:ui' as ui;

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../../../domain/entities/wrap_up_field_notes.dart';
import '../film_cover_image.dart';
import '../sky_story/sky_photo_images.dart';
import 'field_notes_story.dart';
import 'fn_photos.dart';
import 'fn_random.dart';
import 'fn_scenes.dart';
import 'fn_tokens.dart';

/// Everything a Field Notes film draws, decoded before its first frame
/// (#494, spec §11 "Preload"): the backgrounds its scenes use, every photo
/// once — just covering the largest frame a scene draws it in, on this
/// screen or in a saved video (#639) — and the grain tile. Nothing loads
/// mid-film.
class FnImages implements FnPhotoSource, FnBackgroundSource {
  factory FnImages(
    ImageProvider? Function(String id) photo, {
    required FieldNotesStory story,
    FnSeason season = FnSeason.green,
    double? scale,
  }) {
    final boxes = boxesFor(story, season);
    final k = scale ?? pixelScale();
    final images = FnImages._(
      SkyPhotoImages((id) => sized(photo, id, boxes[id], k)),
      SkyPhotoImages(
        (key) => backgroundProvider(FnBg.values.byName(key), season),
      ),
    );
    images._photos.load(boxes.keys);
    images._backgrounds.load([
      for (final bg in backgroundsFor(story)) bg.name,
    ]);
    return images;
  }

  FnImages._(this._photos, this._backgrounds);

  final SkyPhotoImages _photos;
  final SkyPhotoImages _backgrounds;

  /// Pixels per frame unit at most, on this screen or in a saved video.
  static double pixelScale() => FilmCoverImage.pixelScale(
    designWidth: FnFrame.width,
    designHeight: FnFrame.height,
  );

  /// [id] decoded to cover [box] (frame units) at [scale] pixels a unit,
  /// from the photo's own shape after its EXIF orientation (#639).
  static ImageProvider? sized(
    ImageProvider? Function(String id) photo,
    String id,
    FilmCoverBox? box,
    double scale,
  ) {
    final full = photo(id);
    if (full == null) return null;
    return FilmCoverImage.box(full, (box ?? _thumb) * scale);
  }

  /// A photo no scene names: the roll's print.
  static final _thumb = FilmCoverBox(const Size(286, 215));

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

  /// Each photo the film shows → the largest frame it's drawn in, in frame
  /// units, cameras, zooms and transitions included (#639): a print is
  /// `pw` wide and [fnAspect] of that tall, by the photo's shape.
  static Map<String, FilmCoverBox> boxesFor(
    FieldNotesStory story, [
    FnSeason season = FnSeason.green,
  ]) {
    final boxes = <String, FilmCoverBox>{};
    void need(FnPhoto p, FilmCoverBox box) =>
        boxes[p.id] = boxes[p.id] == null ? box : boxes[p.id]! | box;

    for (final s in story.scenes) {
      final n = s.photos.length;
      final box = switch (s.type) {
        // The print on the trailhead sign, the camera in from 1.08.
        WrapUpFnSceneType.opening => FilmCoverBox(
          _slot(season, FnBg.trailhead) * 1.08,
        ),
        WrapUpFnSceneType.closing => FilmCoverBox(
          _slot(season, FnBg.closing) * 1.05,
        ),
        WrapUpFnSceneType.note => FilmCoverBox(
          _slot(season, FnBg.notes) * 1.035,
        ),
        // 940 wide (landscape) or 820, zoomed 1.09 under a 1.05 camera.
        WrapUpFnSceneType.hero => _print(940, 820, 1.05 * 1.09),
        // 800 wide, its reflection the whole photo 40 taller, each of its
        // 70 rows a pixel over, under a 1.04 camera.
        WrapUpFnSceneType.lake => _lake(),
        WrapUpFnSceneType.chapter => _print(440, 340, 1),
        WrapUpFnSceneType.specimen => _specimen(season, n),
        // The strip's frames, the camera on the background only.
        WrapUpFnSceneType.filmstrip => FilmCoverBox(const Size(560, 420)),
        WrapUpFnSceneType.campfire => _print(
          n >= 3 ? 300 : 360,
          n >= 3 ? 300 : 360,
          1.03,
        ),
        WrapUpFnSceneType.finale => FilmCoverBox(
          Size.square(fnMosaicTiles(n).size * 1.04),
        ),
        _ => _thumb,
      };
      for (final p in s.photos) {
        need(p, box);
      }
    }
    need(story.cover, FilmCoverBox(_slot(season, FnBg.trailhead) * 1.08));
    final tile = Size.square(fnMosaicTiles(story.finalePhotos.length).size);
    for (final p in story.finalePhotos) {
      need(p, FilmCoverBox(tile * 1.04));
    }
    return boxes;
  }

  /// A photo slot of [bg]'s art, as the frame shows it.
  static Size _slot(FnSeason season, FnBg bg) {
    final b = FnBackgrounds.tables[season]![bg]!;
    return FnCover(b).rectOf(b.slot!).size;
  }

  /// A print [wide] px wide for a landscape photo, [other] for the rest,
  /// [fnAspect] of that tall, [zoom]ed.
  static FilmCoverBox _print(double wide, double other, double zoom) =>
      FilmCoverBox.shaped(
        wide: Size(wide, wide * fnAspect(FnOrientation.landscape)) * zoom,
        square: Size.square(other) * zoom,
        tall: Size(other, other * fnAspect(FnOrientation.portrait)) * zoom,
        wideAbove: 1.15,
        tallBelow: 0.87,
      );

  static FilmCoverBox _lake() {
    Size frame(double h) => Size(800, (h + 40) * (1 + 70 / (h + 40))) * 1.04;
    return FilmCoverBox.shaped(
      wide: frame(600),
      square: frame(800),
      tall: frame(800),
      wideAbove: 1.15,
      tallBelow: 0.87,
    );
  }

  /// The specimen board's prints: as large as its grid's cells allow (a
  /// landscape 1.12 × wider), landing from 1.25, a late one while the 1.04
  /// camera moves in.
  static FilmCoverBox _specimen(FnSeason season, int n) {
    final b = FnBackgrounds.tables[season]![FnBg.blanket]!;
    final area = FnCover(b).rectOf(b.area!);
    final cols = n <= 6 ? 2 : 3;
    final rows = math.max(1, (n / cols).ceil());
    final pw = math.min(area.width / cols * 0.78, area.height / rows * 0.62);
    return _print(pw * 1.12, pw, 1.25 * 1.04);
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
