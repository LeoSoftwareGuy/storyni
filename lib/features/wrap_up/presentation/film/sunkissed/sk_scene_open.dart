import 'dart:math' as math;
import 'dart:ui' as ui;

import 'sk_balloon.dart';
import 'sk_camera.dart';
import 'sk_draw.dart';
import 'sk_glyphs.dart';
import 'sk_math.dart';
import 'sk_print.dart';
import 'sk_scene.dart';
import 'sk_story.dart';
import 'sk_text.dart';
import 'sk_tokens.dart';

const _w = SkFrame.width;
const _h = SkFrame.height;

/// 1 · Opening postcard (spec §2, plate 01, 7 / 8 / 10 beats, 1 photo).
class SkOpeningScene extends SkSceneDef {
  const SkOpeningScene();

  /// The lenses' glint ellipses (centre x, y, radius, as fractions).
  static const _lenses = [(0.05, 0.25, 0.1), (0.255, 0.165, 0.1)];

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final d = spec.dur;
    final k = SkEase.io(skSeg(u, 0, d * 0.5));
    final q = skSat(u / d);
    return SkCamera(
      s: skLerp(1.6, 1.04, k) + q * 0.09,
      cx: skLerp(0.82, 0.5, k) + math.sin(u * 0.5) * 0.01,
      cy: skLerp(0.79, 0.5, k) - q * 0.02,
    ).clamped;
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) =>
      const SkSlot(_w * 0.5, _h * 0.45, _w * 0.3, -0.05);

  @override
  void draw(SkSceneContext c) {
    final canvas = c.canvas;
    final u = c.u;
    final t = c.t;
    final d = c.d;
    final cam = this.cam(c.spec, u);
    canvas.save();
    canvas.transform(cam.matrix());
    SkDraw.plate(canvas, c.images.plate(SkPlate.p01));
    SkDraw.leafShadow(canvas, c.images, t, 0.92, 0.18, 1.3, 0.2, 1);
    SkDraw.leafShadow(canvas, c.images, t, 0.05, 0.72, 1.4, 0.18, 4);
    SkDraw.dapple(
      canvas,
      c.images,
      t,
      3,
      6,
      const ui.Rect.fromLTWH(0.1, 0.1, 0.8, 0.8),
      0.18,
    );

    // The cover photo drops onto the blank postcard.
    final photo = c.spec.photos.isEmpty ? null : c.spec.photos.first;
    final t0 = d * 0.24;
    final k = skSeg(u, t0, t0 + 0.9);
    if (photo != null && k > 0 && c.hide != photo.id) {
      const s = SkSlot(_w * 0.5, _h * 0.45, _w * 0.3, -0.05);
      final b = SkEase.bounce(k);
      final br = 1 + 0.015 * math.sin(u * 1.2);
      SkPrint.draw(
        canvas,
        c.print(photo),
        s.x,
        s.y - (1 - b) * 30,
        s.w,
        s.rot + (1 - k) * -0.12,
        style: SkPrintStyle(
          scale: skLerp(1.35, 1, b) * br,
          fall: (1 - b) * 22,
          shadow: 12 + (1 - b) * 20,
          sweep: skSeg(u, d * 0.55, d * 0.85),
          alpha: skSat(k * 3),
        ),
      );
    }
    SkText.hand(
      canvas,
      c.trip.title,
      _w * 0.5,
      _h * 0.615,
      44,
      SkEase.sine(skSeg(u, d * 0.42, d * 0.42 + 1.2)),
    );
    SkGlyphs.inkStamp(
      canvas,
      c.trip.dates,
      _w * 0.5,
      _h * 0.66,
      15,
      skSeg(u, d * 0.66, d * 0.66 + 0.5),
      -0.04,
      SkColors.turquoise,
    );
    c.balloon(SkBalloonScene.opening);
    canvas.restore();

    // Parallax props, with a glint crossing each lens.
    SkDraw.cutout(
      canvas,
      c.images,
      SkCutout.glasses,
      cam,
      extra: (x) => x.translate(math.sin(t * 0.5) * 2, 0),
    );
    canvas.save();
    canvas.transform(cam.matrix(depth: SkCutout.glasses.depth));
    for (final (lx, ly, r) in _lenses) {
      final rx = r * _w;
      final ry = r * _w * 1.05;
      canvas.save();
      canvas.clipPath(
        ui.Path()..addOval(
          ui.Rect.fromCenter(
            center: ui.Offset(lx * _w, ly * _h),
            width: rx * 2,
            height: ry * 2,
          ),
        ),
        doAntiAlias: true,
      );
      final gx = lx * _w + math.sin(t * 0.8) * r * _w * 1.4;
      canvas.drawRect(
        ui.Rect.fromLTWH(
          lx * _w - r * _w,
          ly * _h - r * _w * 1.2,
          r * _w * 2,
          r * _w * 2.4,
        ),
        ui.Paint()
          ..blendMode = ui.BlendMode.screen
          ..shader = ui.Gradient.linear(
            ui.Offset(gx - 20, 0),
            ui.Offset(gx + 20, 30),
            const [
              ui.Color.fromRGBO(255, 255, 255, 0),
              ui.Color.fromRGBO(255, 250, 230, 0.45),
              ui.Color.fromRGBO(255, 255, 255, 0),
            ],
            const [0, 0.5, 1],
          ),
      );
      canvas.restore();
    }
    canvas.restore();
    SkDraw.cutout(canvas, c.images, SkCutout.lemon, cam);
  }
}
