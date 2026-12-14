import 'dart:async';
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
/// all) and every photo once, at [photoSide] px on its long side. Nothing
/// loads mid-film.
class SkImages implements SkImageSource {
  factory SkImages(
    ImageProvider? Function(String id) photo, {
    required Iterable<String> photoIds,
    Iterable<SkPlate> plates = SkPlate.values,
  }) {
    final images = SkImages._(
      SkyPhotoImages((id) {
        final full = photo(id);
        if (full == null) return null;
        return ResizeImage(
          full,
          width: photoSide,
          height: photoSide,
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

  /// A photo's long side, decoded. The biggest a photo is drawn is the
  /// hero's window (about 0.30 of the frame at 1.22× zoom), well below it
  /// on any phone.
  static const photoSide = 720;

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
