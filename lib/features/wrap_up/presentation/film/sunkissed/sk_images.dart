import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../sky_story/sky_photo_images.dart';
import 'sk_story.dart';
import 'sk_tokens.dart';

/// What Sunkissed's scenes draw from: decoded photos, plates and sprites.
abstract interface class SkImageSource {
  ui.Image? photo(String id);
  ui.Image? plate(SkPlate plate);
  ui.Image? sprite(SkSprite sprite);
}

/// What a Sunkissed film draws: its photos, at [photoSide] px on their
/// long side (sized to the largest print on this screen, see
/// [photoSideFor]), its plates and its sprites.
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
    int? photoSide,
    SkPlan? plan,
    @visibleForTesting ImageProvider Function(String key)? asset,
  }) {
    final side = photoSide ?? deviceSide();
    final images = SkImages._(
      SkyPhotoImages((id) {
        final full = photo(id);
        if (full == null) return null;
        return ResizeImage(
          full,
          width: side,
          height: side,
          policy: ResizeImagePolicy.fit,
        );
      }),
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

  /// The longest side, in frame units (of 540 × 960), of the biggest photo
  /// window any print reaches: a portrait montage print dropping in at ×1.15
  /// under the 1.14 camera (≈ 392), the cover's ×1.35 drop under the opening's
  /// 1.6 camera (≈ 375), a carried print at mid-flight (≈ 371).
  static const maxPrintUnits = 400.0;

  /// Photos are decoded at least this long a side (≈ the biggest print on
  /// a 3× phone, 956 px, plus headroom) and at most [maxPhotoSide].
  static const minPhotoSide = 1080;
  static const maxPhotoSide = 1600;

  /// The decode side for a film shown [fit] px per frame unit on a screen of
  /// [dpr] device pixels per logical pixel: the biggest print in physical
  /// pixels, so a photo is never upscaled; capped for memory.
  static int photoSideFor({required double fit, required double dpr}) =>
      (maxPrintUnits * fit * dpr).ceil().clamp(minPhotoSide, maxPhotoSide);

  /// [photoSideFor] this device's screen (the film is fitted to it).
  static int deviceSide() {
    final view = ui.PlatformDispatcher.instance.implicitView;
    if (view == null || view.devicePixelRatio <= 0) return minPhotoSide;
    final logical = view.physicalSize / view.devicePixelRatio;
    final fit = math.min(
      logical.width / SkFrame.width,
      logical.height / SkFrame.height,
    );
    return photoSideFor(fit: fit, dpr: view.devicePixelRatio);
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
