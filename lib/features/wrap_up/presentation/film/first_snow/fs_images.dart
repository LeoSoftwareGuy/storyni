import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../../domain/entities/wrap_up_first_snow.dart';
import '../film_cover_image.dart';
import '../sky_story/sky_photo_images.dart';
import 'first_snow_story.dart';
import 'fs_scenes.dart';
import 'fs_timeline.dart';
import 'fs_tokens.dart';

/// What the scenes draw from: decoded photos, plates and textures.
abstract interface class FsImageSource {
  ui.Image? photo(String id);

  /// [id] as the finale's small tile draws it: its own decode (#642).
  ui.Image? finalePhoto(String id);

  /// [id] blurred small, for the ice slabs (the engine's `blurred`).
  ui.Image? blurred(String id);
  ui.Image? plate(FsPlate plate);
  ui.Image? texture(FsTexture texture);
}

/// Everything a First Snow film draws (#508, spec §10): the plates its
/// scenes use, the sprites and frost, and its photos, each just covering
/// the largest frame a scene draws it in, on this screen or in a saved
/// video (#639); the finale draws its own small decode of each
/// ([finalePhoto]).
///
/// Given the film's [FsTimeline], only the scenes around the one playing
/// are decoded (#642, as Sunkissed's #634): the one before, this one and
/// the next two, wrapping round for the loop; the rest are let go
/// ([prepare]). The sprites and frost are always in. Without a timeline
/// every photo and plate is decoded before the first frame.
///
/// A blurred copy of a photo is made the first time an ice slab needs it
/// and let go with its photo; made again from the same decode, it's the
/// same pixels.
class FsImages implements FsImageSource {
  factory FsImages(
    ImageProvider? Function(String id) photo, {
    required FirstSnowStory story,
    FsTimeline? timeline,
    double? scale,
  }) {
    final boxes = boxesFor(story);
    final finale = finaleBoxFor(story.finalePhotos.length);
    final k = scale ?? pixelScale();
    final images = FsImages._(
      SkyPhotoImages(
        (key) => key.startsWith(_finale)
            ? sized(photo, key.substring(_finale.length), finale, k)
            : sized(photo, key, boxes[key], k),
      ),
      SkyPhotoImages((key) => AssetImage(_assetOf(key)), group: 'plates'),
      timeline,
    );
    images._assets.load([for (final t in FsTexture.values) 'tex:${t.name}']);
    if (timeline != null && timeline.scenes.isNotEmpty) {
      unawaited(images.prepare(0));
    } else {
      images._photos.load([
        for (final s in story.scenes)
          for (final key in _photoKeys(s)) key,
      ]);
      images._assets.load([
        for (final p in platesFor(story)) 'plate:${p.name}',
      ]);
    }
    return images;
  }

  FsImages._(this._photos, this._assets, this._timeline);

  final SkyPhotoImages _photos;
  final SkyPhotoImages _assets;
  final FsTimeline? _timeline;
  final _blurred = <String, ui.Image>{};

  /// The key prefix of a finale tile's decode.
  static const _finale = 'fin:';

  /// The scene the decoded window is centred on and whether an export
  /// asked for it, or null.
  (int, bool)? _window;
  Future<void> _windowReady = Future.value();

  /// The player's window, which an export's keeps too ([prepare]).
  Set<String> _playerPhotos = const {};
  Set<String> _playerPlates = const {};

  /// The scenes kept decoded around scene i: i + each of these, in the
  /// order they load (this one first).
  static const windowScenes = [0, 1, -1, 2];

  /// The decodes scene [s] draws: its photos, or the finale's tiles.
  static Iterable<String> _photoKeys(FsScene s) => [
    for (final p in s.photos)
      s.type == WrapUpFsSceneType.finale ? '$_finale${p.id}' : p.id,
  ];

  /// Decodes what the scenes around film time [t] draw and lets the rest
  /// go; completes once they're in (or failed). Cheap while [t] stays in
  /// the same scene. Without a timeline, everything is in already.
  ///
  /// An [export] (Save video) keeps the player's own window too: the film
  /// waits paused behind the save sheet and plays on from where it was,
  /// with nothing to load. The player's next call lets the export's go.
  Future<void> prepare(double t, {bool export = false}) {
    final timeline = _timeline;
    if (timeline == null || timeline.scenes.isEmpty) return ready();
    final i = timeline.indexAt(t);
    if (_window == (i, export)) return _windowReady;
    _window = (i, export);
    final n = timeline.scenes.length;
    final photos = <String>[];
    final plates = <String>[];
    for (final k in windowScenes) {
      final scene = timeline.scenes[(i + k) % n].scene;
      for (final key in _photoKeys(scene)) {
        if (!photos.contains(key)) photos.add(key);
      }
      for (final p in platesOf(scene)) {
        final key = 'plate:${p.name}';
        if (!plates.contains(key)) plates.add(key);
      }
    }
    final keepPhotos = {...photos, if (export) ..._playerPhotos};
    final keepPlates = {...plates, if (export) ..._playerPlates};
    if (!export) {
      _playerPhotos = photos.toSet();
      _playerPlates = plates.toSet();
    }
    final gone = _photos.held.difference(keepPhotos);
    _photos.release(gone);
    for (final id in gone) {
      _blurred.remove(id)?.dispose();
    }
    _assets.release(
      _assets.held.where(
        (k) => k.startsWith('plate:') && !keepPlates.contains(k),
      ),
    );
    _photos.load(photos);
    _assets.load(plates);
    return _windowReady = Future.wait([
      _photos.readyFor(photos),
      _assets.readyFor(plates),
    ]);
  }

  static String _assetOf(String key) {
    final i = key.indexOf(':');
    final name = key.substring(i + 1);
    return key.startsWith('plate:')
        ? FsPlate.values.byName(name).asset
        : FsTexture.values.byName(name).asset;
  }

  /// Pixels per frame unit at most, on this screen or in a saved video.
  static double pixelScale() => FilmCoverImage.pixelScale(
    designWidth: FsFrame.width,
    designHeight: FsFrame.height,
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
    return FilmCoverImage.box(full, (box ?? _largest) * scale);
  }

  /// The largest frame each scene draws a photo in, in frame units (#639):
  /// its print, window or slab with the scene's camera, push-in, flights
  /// and the transitions in and out at their closest. Measured over every
  /// frame of the four example films with every photo shape in every slot,
  /// then 3 % more for the moments between frames. A width of 0: the frame
  /// is as wide as the photo's shape makes it (the pair's prints).
  static final _frames = <WrapUpFsSceneType, FilmCoverBox>{
    WrapUpFsSceneType.hero: _box(737, 924),
    WrapUpFsSceneType.icicle: _box(1091, 922),
    WrapUpFsSceneType.note: _box(1097, 914),
    WrapUpFsSceneType.pair: _box(0, 918),
    WrapUpFsSceneType.scattered: _box(642, 805),
    WrapUpFsSceneType.strip: _box(410, 410),
    WrapUpFsSceneType.warm: _box(741, 914),
    WrapUpFsSceneType.window: _box(740, 812),
    WrapUpFsSceneType.finale: _box(225, 207),
    // Photos carried over the days between scenes.
    WrapUpFsSceneType.snowday: _box(525, 465),
    WrapUpFsSceneType.footprints: _box(525, 465),
    // 840 wide for a landscape, else 640 and at most 1000 tall
    // (`_frozen`), under the same camera.
    WrapUpFsSceneType.frozen: FilmCoverBox.shaped(
      wide: const Size(976, 0) * 1.03,
      square: const Size(744, 0) * 1.03,
      tall: const Size(744, 1162) * 1.03,
    ),
  };

  static FilmCoverBox _box(double w, double h) =>
      FilmCoverBox(Size(w, h) * 1.03);

  /// A photo whose scene isn't in [_frames]: the largest of them.
  static final _largest = _box(1097, 924);

  /// A finale tile's own decode ([finalePhoto]) for a finale of [n]
  /// photos: the finale's frame, measured on 15–60 photos, grown by how
  /// much bigger the snowflake's prints are under 12 (a kept film whose
  /// photos were deleted).
  static FilmCoverBox finaleBoxFor(int n) {
    double largest(int n) {
      final l = FsScenes.flakeLayout(n);
      return [
        ...l.items,
        ...l.strays,
      ].fold(0.0, (m, it) => math.max(m, it.size));
    }

    final grow = n <= 0 ? 1.0 : largest(n) / largest(15);
    return _frames[WrapUpFsSceneType.finale]! * math.max(1.0, grow);
  }

  /// Each photo the film shows in a scene → the frames it's drawn in: its
  /// scene's, and those of a scene with no photos of its own next to it (a
  /// photo is carried through it). The finale's tiles are their own
  /// decode ([finaleBox], #642).
  static Map<String, FilmCoverBox> boxesFor(FirstSnowStory story) {
    final boxes = <String, FilmCoverBox>{};
    void need(FsPhoto p, FilmCoverBox box) =>
        boxes[p.id] = boxes[p.id] == null ? box : boxes[p.id]! | box;

    final scenes = story.scenes;
    for (final (i, s) in scenes.indexed) {
      if (s.photos.isEmpty || s.type == WrapUpFsSceneType.finale) continue;
      var box = _frames[s.type] ?? _largest;
      for (final j in [i - 1, i + 1]) {
        if (j < 0 || j >= scenes.length || scenes[j].photos.isNotEmpty) {
          continue;
        }
        final next = _frames[scenes[j].type];
        if (next != null) box = box | next;
      }
      for (final p in s.photos) {
        need(p, box);
      }
    }
    return boxes;
  }

  /// The plates [story]'s scenes draw on.
  static Set<FsPlate> platesFor(FirstSnowStory story) => {
    for (final s in story.scenes) ...platesOf(s),
  };

  /// The plates scene [s] draws on.
  static List<FsPlate> platesOf(FsScene s) => switch (s.type) {
    WrapUpFsSceneType.opening => [FsPlate.p04, FsPlate.p04Clean],
    WrapUpFsSceneType.list => [FsPlate.p09Frost],
    WrapUpFsSceneType.snowday => [FsPlate.p05Trail, FsPlate.p05Clean],
    WrapUpFsSceneType.footprints => [FsPlate.p05Trail, FsPlate.p05Clean],
    WrapUpFsSceneType.hero => [FsPlate.p02],
    WrapUpFsSceneType.frozen => [FsPlate.p03Single],
    WrapUpFsSceneType.pair => [FsPlate.p03Pair, FsPlate.p03Single],
    // Scattered prints lie on drawn snow (`snowSurface`).
    WrapUpFsSceneType.scattered => const <FsPlate>[],
    WrapUpFsSceneType.icicle => [
      switch (s.photos.length) {
        >= 5 => FsPlate.p08x5,
        4 => FsPlate.p08x4,
        _ => FsPlate.p08x3,
      },
      FsPlate.p08Bare,
    ],
    WrapUpFsSceneType.strip => [FsPlate.p01],
    WrapUpFsSceneType.window => [FsPlate.p09, FsPlate.p09Frost],
    WrapUpFsSceneType.note => [FsPlate.p09Frost],
    WrapUpFsSceneType.warm => [FsPlate.p10],
    WrapUpFsSceneType.finale => [FsPlate.p06],
    // The ending presses its words on the snow without the trail.
    WrapUpFsSceneType.ending => [FsPlate.p05Clean, FsPlate.p05Trail],
  };

  @override
  ui.Image? photo(String id) => _photos[id];

  @override
  ui.Image? finalePhoto(String id) => _photos['$_finale$id'];

  /// For tests: the photo decodes held or on their way (a finale tile's
  /// keyed `fin:<id>`).
  @visibleForTesting
  Set<String> get heldPhotos => _photos.held;

  @override
  ui.Image? plate(FsPlate plate) => _assets['plate:${plate.name}'];

  @override
  ui.Image? texture(FsTexture texture) => _assets['tex:${texture.name}'];

  @override
  ui.Image? blurred(String id) {
    final hit = _blurred[id];
    if (hit != null) return hit;
    final src = _photos[id];
    if (src == null) return null;
    return _blurred[id] = blurImage(src);
  }

  /// [src] covered into 256 px and blurred by 10 px, as the engine's
  /// `blurred(key, 10)`.
  static ui.Image blurImage(ui.Image src) {
    const side = 256.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.saveLayer(
      const Rect.fromLTWH(0, 0, side, side),
      Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
    );
    final iw = src.width.toDouble();
    final ih = src.height.toDouble();
    final s = (side + 40) / (iw < ih ? iw : ih);
    final sw = (side + 40) / s;
    final sh = (side + 40) / s;
    canvas.drawImageRect(
      src,
      Rect.fromLTWH((iw - sw) / 2, (ih - sh) / 2, sw, sh),
      const Rect.fromLTWH(-20, -20, side + 40, side + 40),
      Paint()..filterQuality = FilterQuality.low,
    );
    canvas.restore();
    final picture = recorder.endRecording();
    final image = picture.toImageSync(side.toInt(), side.toInt());
    picture.dispose();
    return image;
  }

  Timer? _cap;

  /// Every image has arrived or failed (or [cap] passed).
  Future<void> ready({Duration cap = const Duration(seconds: 8)}) {
    final done = Completer<void>();
    _cap?.cancel();
    _cap = Timer(cap, () {
      if (!done.isCompleted) done.complete();
    });
    unawaited(
      Future.wait([_photos.ready, _assets.ready]).then((_) {
        _cap?.cancel();
        if (!done.isCompleted) done.complete();
      }),
    );
    return done.future;
  }

  void dispose() {
    _cap?.cancel();
    for (final b in _blurred.values) {
      b.dispose();
    }
    _blurred.clear();
    _photos.dispose();
    _assets.dispose();
  }
}
