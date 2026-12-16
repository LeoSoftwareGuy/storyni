import 'dart:ui' as ui;

import 'sk_images.dart';
import 'sk_math.dart';
import 'sk_photo_mask.dart';
import 'sk_tokens.dart';

/// The film-wide layers drawn over every frame (#551, spec §1 and §4): a
/// warm vignette and film grain.
abstract final class SkLayers {
  static const _tile = 192.0;

  /// Grain is re-picked this many times a second.
  static const grainFps = 24;

  /// The warm radial vignette `rgba(90,40,10,0.32)` at the edges, from
  /// the engine: centre (W/2, 0.48 H) radius 0.42 W to (W/2, 0.5 H)
  /// radius 0.72 H.
  static void vignette(ui.Canvas canvas) {
    canvas.drawRect(
      SkFrame.rect,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          const ui.Offset(SkFrame.width / 2, SkFrame.height * 0.5),
          SkFrame.height * 0.72,
          const [
            ui.Color.fromRGBO(90, 40, 10, 0),
            ui.Color.fromRGBO(90, 40, 10, 0.32),
          ],
          null,
          ui.TileMode.clamp,
          null,
          const ui.Offset(SkFrame.width / 2, SkFrame.height * 0.48),
          SkFrame.width * 0.42,
        ),
    );
  }

  /// The grain frame for film time [t]: which of the four tiles, and
  /// where the tiling starts (seeded by the frame, never random).
  static ({int tile, double ox, double oy}) grainAt(double t, [int shift = 0]) {
    final fi = (t * grainFps).floor() + shift;
    return (
      tile: fi % 4,
      ox: -(skH2(fi, 1) * _tile).floorToDouble(),
      oy: -(skH2(fi, 2) * _tile).floorToDouble(),
    );
  }

  /// Four seeded 192 px tiles at α ≈ 0.10, overlay blend, re-chosen 24
  /// times a second. [shift] lets an MP4 offset it. Over the photo windows
  /// of [mask] it is [photoGrain] / 0.10 of that, so a photo stays clean
  /// and the frames, plates and paper keep the film look. [sky] (0–1) is
  /// how much of the frame is the day page's smooth sky (#569): there the
  /// grain is [skyGrain], since grain on a flat gradient reads as noise.
  static void grain(
    ui.Canvas canvas,
    SkImageSource images,
    double t, [
    int shift = 0,
    SkPhotoMask? mask,
    double sky = 0,
  ]) {
    final g = grainAt(t, shift);
    final tile = images.sprite(SkSprite.grains[g.tile]);
    if (tile == null) return;
    final paint = ui.Paint()
      ..blendMode = ui.BlendMode.overlay
      ..color = ui.Color.fromRGBO(0, 0, 0, grainAlpha(sky) / frameGrain);
    if (mask == null || mask.isEmpty) {
      _tiles(canvas, tile, g, paint);
      return;
    }
    final over = ui.Path.combine(
      ui.PathOperation.difference,
      ui.Path()..addRect(SkFrame.rect),
      mask.path,
    );
    canvas
      ..save()
      ..clipPath(over);
    _tiles(canvas, tile, g, paint);
    canvas
      ..restore()
      ..save()
      ..clipPath(mask.path);
    _tiles(
      canvas,
      tile,
      g,
      ui.Paint()
        ..blendMode = ui.BlendMode.overlay
        ..color = const ui.Color.fromRGBO(0, 0, 0, photoGrain / frameGrain),
    );
    canvas.restore();
  }

  /// The grain's alpha over frames and plates (baked into the tiles) and
  /// the most it may be over a photo.
  static const frameGrain = 0.10;
  static const photoGrain = 0.04;

  /// The most it may be over the day page's drawn sky (#569).
  static const skyGrain = 0.05;

  /// The grain's alpha outside the photos when [sky] (0–1) of the frame is
  /// the day page's sky.
  static double grainAlpha(double sky) =>
      skLerp(frameGrain, skyGrain, skSat(sky));

  static void _tiles(
    ui.Canvas canvas,
    ui.Image tile,
    ({int tile, double ox, double oy}) g,
    ui.Paint paint,
  ) {
    final src = ui.Rect.fromLTWH(
      0,
      0,
      tile.width.toDouble(),
      tile.height.toDouble(),
    );
    for (var y = g.oy; y < SkFrame.height; y += _tile) {
      for (var x = g.ox; x < SkFrame.width; x += _tile) {
        canvas.drawImageRect(
          tile,
          src,
          ui.Rect.fromLTWH(x, y, _tile, _tile),
          paint,
        );
      }
    }
  }
}
