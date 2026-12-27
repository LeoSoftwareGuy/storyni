import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../film_cover_image.dart';
import '../sky_story/sky_photo_images.dart';
import 'sk_story.dart';
import 'sk_tokens.dart';

/// What Sunkissed's scenes draw from: decoded photos, plates and sprites.
abstract interface class SkImageSource {
  ui.Image? photo(String id);
  ui.Image? plate(SkPlate plate);
  ui.Image? sprite(SkSprite sprite);
}

/// What a Sunkissed film draws: its photos, each just covering the largest
/// frame its scenes draw it in, on this screen or in a saved video (#639,
/// [boxesFor]), its plates and its sprites.
///
/// Given the film's [SkPlan], only the scenes around the one playing are
/// decoded (#634): the one before, this one and the next two, wrapping
/// round for the loop; the rest are let go ([prepare]). Decoded all at
/// once, a 61-photo film held 330 MB of images, about 500 MB on the GPU.
/// Without a plan every photo and plate is decoded before the first
/// frame, as before. The sprites (about 4 MB) are always in.
class SkImages implements SkImageSource {
  factory SkImages(
    ImageProvider? Function(String id) photo, {
    Iterable<String> photoIds = const [],
    Iterable<SkPlate> plates = SkPlate.values,
    double? scale,
    SkPlan? plan,
    @visibleForTesting ImageProvider Function(String key)? asset,
  }) {
    final k = scale ?? pixelScale();
    final boxes = plan == null
        ? const <String, FilmCoverBox>{}
        : boxesFor(plan);
    final images = SkImages._(
      SkyPhotoImages((id) => sized(photo, id, boxes[id], k)),
      SkyPhotoImages(
        asset ?? (key) => AssetImage(_assetOf(key)),
        group: 'plates',
      ),
      plan,
    );
    images._assets.load([for (final s in SkSprite.values) 'sprite:${s.name}']);
    if (plan != null && plan.scenes.isNotEmpty) {
      unawaited(images.prepare(0));
    } else {
      images._photos.load(photoIds);
      images._assets.load([for (final p in plates) 'plate:${p.name}']);
    }
    return images;
  }

  SkImages._(this._photos, this._assets, this._plan);

  final SkPlan? _plan;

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

  /// The plate each kind of scene draws (the day page draws its sky).
  static SkPlate? plateOf(SkSceneType type) => switch (type) {
    SkSceneType.opening => SkPlate.p01,
    SkSceneType.quest => SkPlate.p02,
    SkSceneType.day => null,
    SkSceneType.route => SkPlate.p04,
    SkSceneType.hero => SkPlate.p05,
    SkSceneType.pair => SkPlate.p06,
    SkSceneType.rack => SkPlate.p07,
    SkSceneType.montage => SkPlate.p08,
    SkSceneType.note => SkPlate.p09,
    SkSceneType.water => SkPlate.p10,
    SkSceneType.night => SkPlate.p11,
    SkSceneType.finale => SkPlate.p12,
    SkSceneType.ending => SkPlate.p13,
  };

  /// The scene playing at film time [t].
  static int sceneAt(SkPlan plan, double t) {
    final scenes = plan.scenes;
    for (var i = scenes.length - 1; i > 0; i--) {
      if (t >= scenes[i].start) return i;
    }
    return 0;
  }

  /// Decodes what the scenes around film time [t] draw and lets the rest
  /// go; completes once they're in (or failed). Cheap while [t] stays in
  /// the same scene. Without a plan, everything is in already.
  ///
  /// An [export] (Save video) keeps the player's own window too: the film
  /// waits paused behind the save sheet and plays on from where it was,
  /// with nothing to load. The player's next call lets the export's go.
  Future<void> prepare(double t, {bool export = false}) {
    final plan = _plan;
    if (plan == null || plan.scenes.isEmpty) return ready();
    final i = sceneAt(plan, t);
    if (_window == (i, export)) return _windowReady;
    _window = (i, export);
    final n = plan.scenes.length;
    final photos = <String>[];
    final plates = <String>[];
    for (final k in windowScenes) {
      final scene = plan.scenes[(i + k) % n];
      for (final p in scene.photos) {
        if (!photos.contains(p.id)) photos.add(p.id);
      }
      final plate = plateOf(scene.type);
      final key = plate == null ? null : 'plate:${plate.name}';
      if (key != null && !plates.contains(key)) plates.add(key);
    }
    final keepPhotos = {...photos, if (export) ..._playerPhotos};
    final keepPlates = {...plates, if (export) ..._playerPlates};
    if (!export) {
      _playerPhotos = photos.toSet();
      _playerPlates = plates.toSet();
    }
    _photos.release(_photos.held.difference(keepPhotos));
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

  /// Pixels per frame unit at most, on this screen or in a saved video.
  static double pixelScale() => FilmCoverImage.pixelScale(
    designWidth: SkFrame.width,
    designHeight: SkFrame.height,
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
    return FilmCoverImage.box(full, (box ?? largest) * scale);
  }

  /// The largest frame each scene draws a photo in, in frame units (of
  /// 540 × 960, #639): its print or window under the scene's camera, a
  /// print dropping in, a carried print in flight, the cuts at their
  /// closest. Measured over every frame of the design's reference films
  /// with every photo shape in every slot, then 3 % more for the moments
  /// between frames.
  static final frames = <SkSceneType, FilmCoverBox>{
    SkSceneType.opening: _box(264, 217),
    SkSceneType.quest: _box(163, 134),
    SkSceneType.day: _box(414, 239),
    SkSceneType.route: _box(396, 230),
    SkSceneType.hero: _box(228, 194),
    SkSceneType.pair: _box(218, 214),
    SkSceneType.rack: _box(197, 133),
    SkSceneType.montage: _box(278, 228),
    SkSceneType.note: _box(418, 243),
    SkSceneType.water: _box(247, 214),
    SkSceneType.night: _box(207, 214),
    SkSceneType.finale: _box(171, 141),
    SkSceneType.ending: _box(88, 72),
  };

  static FilmCoverBox _box(double w, double h) =>
      FilmCoverBox(Size(w, h) * 1.03);

  /// A photo with no plan to place it: the largest frame of any scene.
  static final largest = frames.values.reduce((a, b) => a | b);

  /// Each photo of [plan] → every frame its scenes draw it in, a photo
  /// carried into the next scene ([SkSceneSpec.carryIn]) that one's too.
  static Map<String, FilmCoverBox> boxesFor(SkPlan plan) {
    final boxes = <String, FilmCoverBox>{};
    void need(String id, FilmCoverBox box) =>
        boxes[id] = boxes[id] == null ? box : boxes[id]! | box;
    for (final scene in plan.scenes) {
      final box = frames[scene.type] ?? largest;
      for (final p in scene.photos) {
        need(p.id, box);
      }
      if (scene.carryIn case final id?) need(id, box);
    }
    return boxes;
  }

  final SkyPhotoImages _photos;
  final SkyPhotoImages _assets;

  static String _assetOf(String key) {
    final i = key.indexOf(':');
    final name = key.substring(i + 1);
    return switch (key.substring(0, i)) {
      'plate' => SkPlate.values.byName(name).asset,
      _ => SkSprite.values.byName(name).asset,
    };
  }

  @override
  ui.Image? photo(String id) => _photos[id];

  @override
  ui.Image? plate(SkPlate plate) => _assets['plate:${plate.name}'];

  @override
  ui.Image? sprite(SkSprite sprite) => _assets['sprite:${sprite.name}'];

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
    _photos.dispose();
    _assets.dispose();
  }
}
