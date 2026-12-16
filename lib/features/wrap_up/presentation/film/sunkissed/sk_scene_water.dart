import 'dart:math' as math;
import 'dart:ui' as ui;

import 'sk_balloon.dart';
import 'sk_camera.dart';
import 'sk_draw.dart';
import 'sk_math.dart';
import 'sk_print.dart';
import 'sk_scene.dart';
import 'sk_story.dart';
import 'sk_tokens.dart';

const _w = SkFrame.width;
const _h = SkFrame.height;

/// 10 · Water (spec §2, plate 10, 8 / 9 / 11 beats, 2–4 photos): prints
/// float on a pool under two layers of caustics, ripples and glitter. Only
/// for memories whose photos show water.
class SkWaterScene extends SkSceneDef {
  const SkWaterScene();

  static const _pos = [(0.3, 0.38), (0.68, 0.54), (0.38, 0.72), (0.72, 0.83)];
  static const _rot = [0.12, -0.15, 0.08, -0.1];

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final q = skSat(u / spec.dur);
    final p = (SkEase.sine(q) + q) / 2;
    return SkCamera(
      s: 1.14,
      cx: 0.5 + math.sin(u * 0.3) * 0.02,
      cy: skLerp(0.64, 0.4, p),
    ).clamped;
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) {
    if (k >= _pos.length) return null;
    final c = cam(spec, u);
    final sp = c.toScreen(_pos[k].$1 * _w, _pos[k].$2 * _h);
    return SkSlot(sp.dx, sp.dy, _w * 0.33 * c.s, _rot[k]);
  }

  /// Two tiled caustic layers drifting in opposite directions.
  static void _caustics(
    SkSceneContext c,
    double t,
    double alpha,
    double y0,
  ) {
    final img = c.images.sprite(SkSprite.caustic);
    if (img == null) return;
    final src = ui.Rect.fromLTWH(
      0,
      0,
      img.width.toDouble(),
      img.height.toDouble(),
    );
    for (var l = 0; l < 2; l++) {
      final paint = ui.Paint()
        ..blendMode = ui.BlendMode.screen
        ..filterQuality = ui.FilterQuality.low
        ..color = ui.Color.fromRGBO(0, 0, 0, skSat(alpha * (l == 1 ? 0.7 : 1)));
      final s = l == 1 ? 230.0 : 180.0;
      final ox = (t * (l == 1 ? -14 : 11)) % s;
      final oy = (t * (l == 1 ? 9 : -7)) % s;
      for (var y = y0 - s; y < _h + s; y += s) {
        for (var x = -s; x < _w + s; x += s) {
          c.canvas.drawImageRect(
            img,
            src,
            ui.Rect.fromLTWH(x + ox, y + oy, s, s),
            paint,
          );
        }
      }
    }
  }

  @override
  void draw(SkSceneContext c) {
    final canvas = c.canvas;
    final u = c.u;
    final t = c.t;
    final d = c.d;
    final n = c.spec.photos.length;
    final cam = this.cam(c.spec, u);
    canvas.save();
    canvas.transform(cam.matrix());
    SkDraw.plate(canvas, c.images.plate(SkPlate.p10));
    canvas.save();
    canvas.clipRect(const ui.Rect.fromLTWH(0, _h * 0.36, _w, _h * 0.64));
    _caustics(c, t, c.lowTier ? 0.28 : 0.42, _h * 0.36);
    canvas.restore();
    // Surface glitter.
    final glitter = ui.Paint()..blendMode = ui.BlendMode.screen;
    for (var i = 0; i < (c.lowTier ? 12 : 30); i++) {
      glitter.color = ui.Color.fromRGBO(
        255,
        255,
        255,
        math.max(0.0, math.sin(t * 4 + i * 3.1)) * 0.7,
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(_w * skH2(i, 90), _h * skH2(i, 91) * 0.42, 3, 1.5),
        glitter,
      );
    }
    c.balloon(SkBalloonScene.water);
    final windows = ui.Path();
    for (var k = 0; k < n && k < _pos.length; k++) {
      final photo = c.spec.photos[k];
      if (c.hide == photo.id) continue;
      final q = _pos[k];
      final t0 = photo.id == c.spec.carryIn ? -9.0 : d * 0.08 + k * 0.6;
      final a = SkEase.out(skSeg(u, t0, t0 + 0.8));
      if (a <= 0) continue;
      final x = q.$1 * _w + math.sin(u * 0.7 + k * 2) * 6;
      final y = q.$2 * _h + math.sin(u * 1.3 + k) * 4;
      final rot =
          _rot[k] +
          u * 0.03 * (k.isOdd ? -1 : 1) +
          math.sin(u * 0.9 + k) * 0.04;
      // Ripple rings.
      final ring = ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.5;
      for (var r = 0; r < 3; r++) {
        final rp = ((u - t0) * 0.45 + r / 3) % 1;
        ring.color = ui.Color.fromRGBO(
          255,
          255,
          255,
          skSat(0.6 * (1 - rp) * 0.55 * a),
        );
        canvas.save();
        canvas.translate(x, y + 10);
        canvas.rotate(rot);
        canvas.drawOval(
          ui.Rect.fromCenter(
            center: ui.Offset.zero,
            width: 2 * (_w * 0.17 + rp * 70),
            height: 2 * (_w * 0.13 + rp * 46),
          ),
          ring,
        );
        canvas.restore();
      }
      SkPrint.draw(
        canvas,
        c.print(photo),
        x,
        y,
        _w * 0.33,
        rot,
        style: SkPrintStyle(
          scale: skLerp(1.2, 1, a),
          alpha: skSat(a * 2),
          shadow: 18,
          // Carried in (#557): the place its flight wrote.
          caption: photo.id == c.spec.carryIn ? photo.place : photo.caption,
          capP: skSeg(u, t0 + 0.6, t0 + 1.4),
        ),
        windowOut: windows,
      );
    }
    // The upper caustics play over the frames only, never the photos.
    canvas.save();
    canvas.clipPath(
      ui.Path.combine(
        ui.PathOperation.difference,
        ui.Path()..addRect(const ui.Rect.fromLTWH(0, _h * 0.2, _w, _h)),
        windows,
      ),
    );
    _caustics(c, t + 3, 0.14, 0);
    canvas.restore();
    // Above the prints, on open water the camera rises to.
    c.noteLine(_w * 0.5, _h * 0.2, from: d * 0.25);
    canvas.restore();
  }
}
