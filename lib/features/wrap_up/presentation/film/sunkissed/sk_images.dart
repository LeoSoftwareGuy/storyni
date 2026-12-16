import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../sky_story/sky_photo_images.dart';
import 'sk_tokens.dart';

/// What Sunkissed's scenes draw from: decoded photos, plates, cut-outs and
/// sprites.
abstract interface class SkImageSource {
  ui.Image? photo(String id);
  ui.Image? plate(SkPlate plate);
  ui.Image? cutout(SkCutout cutout);
  ui.Image? sprite(SkSprite sprite);
}

/// Everything a Sunkissed film draws, decoded before its first frame
/// (#551): the plates, cut-outs and sprites (about 2.7 MB of files in
/// all) and every photo once, at [photoSide] px on its long side (sized to
/// the largest print on this screen, see [photoSideFor]). Nothing loads
/// mid-film.
class SkImages implements SkImageSource {
  factory SkImages(
    ImageProvider? Function(String id) photo, {
    required Iterable<String> photoIds,
    Iterable<SkPlate> plates = SkPlate.loaded,
    int? photoSide,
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
      SkyPhotoImages((key) => AssetImage(_assetOf(key))),
    );
    images._photos.load(photoIds);
    images._assets.load([
      for (final p in plates) 'plate:${p.name}',
      for (final c in SkCutout.values) 'cutout:${c.name}',
      for (final s in SkSprite.values) 'sprite:${s.name}',
    ]);
    return images;
  }

  SkImages._(this._photos, this._assets);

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
      'cutout' => SkCutout.values.byName(name).asset,
      _ => SkSprite.values.byName(name).asset,
    };
  }

  @override
  ui.Image? photo(String id) => _photos[id];

  @override
  ui.Image? plate(SkPlate plate) => _assets['plate:${plate.name}'];

  @override
  ui.Image? cutout(SkCutout cutout) => _assets['cutout:${cutout.name}'];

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
