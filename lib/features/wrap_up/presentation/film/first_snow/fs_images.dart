import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../domain/entities/wrap_up_first_snow.dart';
import '../sky_story/sky_photo_images.dart';
import 'first_snow_story.dart';
import 'fs_tokens.dart';

/// What the scenes draw from: decoded photos, plates and textures.
abstract interface class FsImageSource {
  ui.Image? photo(String id);

  /// [id] blurred small, for the ice slabs (the engine's `blurred`).
  ui.Image? blurred(String id);
  ui.Image? plate(FsPlate plate);
  ui.Image? texture(FsTexture texture);
}

/// Everything a First Snow film draws, decoded before its first frame
/// (#508, spec §10): the plates its scenes use, the sprites and frost, and
/// every photo once — at the largest size a scene of it shows. Nothing
/// loads mid-film; a blurred copy of a photo is made the first time an ice
/// slab needs it, and kept.
class FsImages implements FsImageSource {
  factory FsImages(
    ImageProvider? Function(String id) photo, {
    required FirstSnowStory story,
  }) {
    final sizes = sizesFor(story);
    final images = FsImages._(
      SkyPhotoImages((id) => sized(photo, id, sizes[id])),
      SkyPhotoImages((key) => AssetImage(_assetOf(key)), group: 'plates'),
    );
    images._photos.load(sizes.keys);
    images._assets.load([
      for (final p in platesFor(story)) 'plate:${p.name}',
      for (final t in FsTexture.values) 'tex:${t.name}',
    ]);
    return images;
  }

  FsImages._(this._photos, this._assets);

  static const largeSide = 1080;
  static const mediumSide = 640;
  static const thumbSide = 320;

  final SkyPhotoImages _photos;
  final SkyPhotoImages _assets;
  final _blurred = <String, ui.Image>{};

  static String _assetOf(String key) {
    final i = key.indexOf(':');
    final name = key.substring(i + 1);
    return key.startsWith('plate:')
        ? FsPlate.values.byName(name).asset
        : FsTexture.values.byName(name).asset;
  }

  /// [id] decoded at most [side] px on its long side, upright by EXIF.
  static ImageProvider? sized(
    ImageProvider? Function(String id) photo,
    String id,
    int? side,
  ) {
    final full = photo(id);
    if (full == null) return null;
    return ResizeImage(
      full,
      width: side ?? thumbSide,
      height: side ?? thumbSide,
      policy: ResizeImagePolicy.fit,
    );
  }

  /// Each photo the film shows → the long side it is decoded at.
  static Map<String, int> sizesFor(FirstSnowStory story) {
    final sizes = <String, int>{};
    void need(FsPhoto p, int side) {
      final had = sizes[p.id];
      if (had == null || had < side) sizes[p.id] = side;
    }

    for (final s in story.scenes) {
      final side = switch (s.type) {
        WrapUpFsSceneType.hero ||
        WrapUpFsSceneType.frozen ||
        WrapUpFsSceneType.pair ||
        WrapUpFsSceneType.note => largeSide,
        WrapUpFsSceneType.finale => thumbSide,
        _ => mediumSide,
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

  /// The plates [story]'s scenes draw on.
  static Set<FsPlate> platesFor(FirstSnowStory story) => {
    for (final s in story.scenes)
      ...switch (s.type) {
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
      },
  };

  @override
  ui.Image? photo(String id) => _photos[id];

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
