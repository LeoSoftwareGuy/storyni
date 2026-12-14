import 'dart:math' as math;
import 'dart:ui' as ui;

import 'sk_camera.dart';
import 'sk_images.dart';
import 'sk_math.dart';
import 'sk_tokens.dart';

/// The drawing helpers every Sunkissed scene shares (#551, the engine's
/// "drawing helpers"): the plate, its cut-outs at their own depth, leaf
/// shadows, dapples and dust. All motion is a function of film time `T`.
abstract final class SkDraw {
  static const _plateFallback = ui.Color(0xFFF3DFC0);

  static final _smooth = ui.Paint()..filterQuality = ui.FilterQuality.medium;

  /// [img] filling the frame, or the plate's warm paper while it loads.
  static void plate(ui.Canvas canvas, ui.Image? img) {
    if (img == null) {
      canvas.drawRect(SkFrame.rect, ui.Paint()..color = _plateFallback);
      return;
    }
    _fill(canvas, img, SkFrame.rect);
  }

  static void _fill(
    ui.Canvas canvas,
    ui.Image img,
    ui.Rect dst, [
    ui.Paint? p,
  ]) {
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      dst,
      p ?? _smooth,
    );
  }

  /// A cut-out at its plate rect, seen through [camera] at the cut-out's
  /// parallax depth (the engine's `fg`). [extra] may transform first.
  static void cutout(
    ui.Canvas canvas,
    SkImageSource images,
    SkCutout cutout,
    SkCamera camera, {
    void Function(ui.Canvas canvas)? extra,
  }) {
    final img = images.cutout(cutout);
    if (img == null) return;
    canvas.save();
    canvas.transform(camera.matrix(depth: cutout.depth));
    extra?.call(canvas);
    _fill(
      canvas,
      img,
      ui.Rect.fromLTWH(
        cutout.rect.left * SkFrame.width,
        cutout.rect.top * SkFrame.height,
        cutout.rect.width * SkFrame.width,
        cutout.rect.height * SkFrame.height,
      ),
    );
    canvas.restore();
  }

  /// A swaying leaf shadow (multiply): the engine's `leafShadow`.
  static void leafShadow(
    ui.Canvas canvas,
    SkImageSource images,
    double t,
    double ox,
    double oy,
    double scale,
    double alpha,
    int seed,
  ) {
    final img = images.sprite(SkSprite.leaf);
    if (img == null) return;
    final a = math.sin(t * 0.9 + seed) * 0.05 + skWob(t, 0.4, seed) * 0.04;
    canvas.save();
    canvas.translate(
      ox * SkFrame.width + math.sin(t * 0.7 + seed) * 7,
      oy * SkFrame.height + math.cos(t * 0.6 + seed) * 5,
    );
    canvas.rotate(a + seed);
    canvas.scale(scale, scale);
    canvas.drawImage(
      img,
      const ui.Offset(-300, -300),
      ui.Paint()
        ..blendMode = ui.BlendMode.multiply
        ..color = ui.Color.fromRGBO(0, 0, 0, alpha)
        ..filterQuality = ui.FilterQuality.medium,
    );
    canvas.restore();
  }

  /// [n] drifting, breathing light spots in [region] (fractions: x, y, w,
  /// h), screen-blended: the engine's `dapple`.
  static void dapple(
    ui.Canvas canvas,
    SkImageSource images,
    double t,
    int seed,
    int n,
    ui.Rect region,
    double alpha,
  ) {
    final glow = images.sprite(SkSprite.glow);
    if (glow == null) return;
    final paint = ui.Paint()
      ..blendMode = ui.BlendMode.screen
      ..filterQuality = ui.FilterQuality.low;
    for (var i = 0; i < n; i++) {
      final x =
          (region.left + skH2(i, seed) * region.width) * SkFrame.width +
          math.sin(t * 0.6 + i) * 14;
      final y =
          (region.top + skH2(i, seed + 1) * region.height) * SkFrame.height +
          math.cos(t * 0.5 + i * 2) * 10;
      final r = 16 + skH2(i, seed + 2) * 26;
      paint.color = ui.Color.fromRGBO(
        0,
        0,
        0,
        skSat(alpha * (0.6 + 0.4 * math.sin(t * 1.3 + i * 1.7))),
      );
      _fill(canvas, glow, ui.Rect.fromLTWH(x - r, y - r, r * 2, r * 2), paint);
    }
  }

  /// [n] motes of dust in the sunbeam (screen): the engine's `dust`.
  static void dust(ui.Canvas canvas, double t, int seed, int n, double alpha) {
    final paint = ui.Paint()
      ..blendMode = ui.BlendMode.screen
      ..isAntiAlias = true;
    for (var i = 0; i < n; i++) {
      final sp = 0.012 + skH2(i, seed) * 0.02;
      final x =
          (((skH2(i, seed + 3) + t * sp * 0.6) % 1) * SkFrame.width) +
          math.sin(t * 0.8 + i) * 10;
      final y = ((skH2(i, seed + 5) - t * sp * 0.4 + 10) % 1) * SkFrame.height;
      final r = 0.8 + skH2(i, seed + 7) * 1.8;
      paint.color = ui.Color.fromRGBO(
        255,
        243,
        214,
        skSat(alpha * (0.4 + 0.6 * math.sin(t * 1.1 + i).abs())),
      );
      canvas.drawCircle(ui.Offset(x, y), r, paint);
    }
  }

  /// The develop overlay of an instant print (spec §0): [d] 0→1 over 2 s.
  /// A milky `#D9D4CA` at `0.75·(1 − e)^1.4` — so the photo starts at
  /// about 25 % colour and never reads as a blank frame — plus a cool
  /// `#8FB3C4` multiply at `0.35·sin(πe)` mid-way.
  static void develop(ui.Canvas canvas, ui.Rect window, double d) {
    if (d >= 1) return;
    final e = SkEase.sine(skSat(d));
    canvas.drawRect(
      window,
      ui.Paint()
        ..blendMode = ui.BlendMode.multiply
        ..color = ui.Color.fromRGBO(
          0x8F,
          0xB3,
          0xC4,
          0.35 * math.sin(math.pi * e),
        ),
    );
    canvas.drawRect(
      window,
      ui.Paint()
        ..color = ui.Color.fromRGBO(
          0xD9,
          0xD4,
          0xCA,
          0.75 * math.pow(1 - e, 1.4),
        ),
    );
  }

  /// The alpha of the develop overlay's milky layer at [d] (for tests).
  static double developMilk(double d) =>
      0.75 * math.pow(1 - SkEase.sine(skSat(d)), 1.4);

  /// A light sweep across [window] (screen): [p] 0…1, [a] its strength.
  static void sweep(
    ui.Canvas canvas,
    ui.Rect window,
    double p, [
    double a = 0.45,
  ]) {
    if (p <= 0 || p >= 1) return;
    final cx = window.left + skLerp(-0.5, 1.5, p) * window.width;
    canvas.save();
    canvas.clipRect(window);
    canvas.drawRect(
      window,
      ui.Paint()
        ..blendMode = ui.BlendMode.screen
        ..shader = ui.Gradient.linear(
          ui.Offset(cx - window.width * 0.3, window.top),
          ui.Offset(cx + window.width * 0.3, window.top + window.height * 0.4),
          [
            const ui.Color.fromRGBO(255, 255, 255, 0),
            ui.Color.fromRGBO(255, 250, 235, a),
            const ui.Color.fromRGBO(255, 255, 255, 0),
          ],
          const [0, 0.5, 1],
        ),
    );
    canvas.restore();
  }
}
