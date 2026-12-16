import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'sk_camera.dart';
import 'sk_draw.dart';
import 'sk_math.dart';
import 'sk_print.dart';
import 'sk_scene.dart';
import 'sk_story.dart';
import 'sk_text.dart';
import 'sk_tokens.dart';

const _w = SkFrame.width;
const _h = SkFrame.height;

/// 5 · Hero (spec §2, plate 05, 7 / 8 / 10 beats, 1 photo): one instant
/// print taped to a wall, developing from 25 % colour under leaf shadows
/// and dappled light. A reveal moment.
class SkHeroScene extends SkSceneDef {
  const SkHeroScene();

  /// The plate's own print window (fractions of the frame).
  static const window = ui.Rect.fromLTWH(0.351, 0.402, 0.302, 0.169);

  /// The two leaf shadows over the photo: x, y, scale, alpha, seed, speed.
  static const _leaves = [
    (0.58, 0.36, 1.6, 0.36, 7, 1.1),
    (0.3, 0.6, 1.25, 0.26, 8, 0.8),
  ];

  /// The most the leaf shadows (multiply) and the dapple (screen) may
  /// darken or lighten the photo itself.
  static const maxLeaf = 0.18;
  static const maxDapple = 0.20;

  /// The two leaf shadows; [cap] limits their alpha (over the photo).
  static void _leafShadows(SkSceneContext c, double t, double? cap) {
    final leaf = c.images.sprite(SkSprite.leaf);
    if (leaf == null) return;
    for (final (lx, ly, sc, al, sd, sp) in _leaves) {
      c.canvas
        ..save()
        ..translate(
          lx * _w +
              math.sin(t * sp * 1.6 + sd) * 18 +
              math.sin(t * 3.1 + sd) * 7,
          ly * _h + math.cos(t * sp * 1.3 + sd) * 12 + math.sin(t * 2.7) * 4,
        )
        ..rotate(sd + math.sin(t * sp * 1.4) * 0.1)
        ..scale(sc, sc)
        ..drawImage(
          leaf,
          const ui.Offset(-300, -300),
          ui.Paint()
            ..blendMode = ui.BlendMode.multiply
            ..color = ui.Color.fromRGBO(
              0,
              0,
              0,
              cap == null ? al : math.min(al, cap),
            )
            ..filterQuality = ui.FilterQuality.medium,
        )
        ..restore();
    }
  }

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final p = skSat(u / spec.dur);
    return SkCamera(
      s: 1.02 + p * 0.2,
      cx: 0.5 + math.sin(u * 0.55) * 0.02,
      cy: 0.5 - p * 0.02 + math.sin(u * 0.4) * 0.01,
    ).clamped;
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) {
    final c = cam(spec, u);
    final sp = c.toScreen(_w * 0.5, _h * 0.505);
    return SkSlot(sp.dx, sp.dy, _w * 0.34 * c.s, 0);
  }

  @override
  void draw(SkSceneContext c) {
    final canvas = c.canvas;
    final u = c.u;
    final t = c.t;
    final d = c.d;
    final cam = this.cam(c.spec, u);
    canvas.save();
    canvas.transform(cam.matrix());
    SkDraw.plate(canvas, c.images.plate(SkPlate.p05));

    final photo = c.spec.photos.isEmpty ? null : c.spec.photos.first;
    final dev = skSeg(u, d * 0.14, d * 0.14 + 2.0);
    // The breeze lifts the print's lower edge from 0.8 D.
    final lift =
        SkEase.sine(skSeg(u, d * 0.8, d * 0.95)) *
            (1 - skSeg(u, d * 0.97, d * 1.1) * 0.5) +
        math.max(0, math.sin(u * 3)) * 0.15 * skSeg(u, d * 0.8, d);
    if (photo != null && c.hide != photo.id) {
      final win = ui.Rect.fromLTWH(
        window.left * _w,
        window.top * _h,
        window.width * _w,
        window.height * _h,
      );
      if (lift > 0) {
        canvas.drawRect(
          ui.Rect.fromLTWH(_w * 0.34, _h * 0.6, _w * 0.32, _h * 0.03 * lift),
          ui.Paint()
            ..color = ui.Color.fromRGBO(90, 55, 30, 0.18 * lift)
            ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 6),
        );
      }
      canvas.save();
      if (lift > 0) {
        // Shear 2 % and compress 1.2 % against the top tape.
        canvas.translate(_w * 0.5, _h * 0.39);
        canvas.transform(
          Float64List.fromList([
            1, 0, 0, 0, //
            0.02 * lift, 1 - 0.012 * lift, 0, 0, //
            0, 0, 1, 0, //
            0, 0, 0, 1,
          ]),
        );
        canvas.translate(-_w * 0.5, -_h * 0.39);
      }
      SkPrint.photoInto(canvas, c.print(photo), win);
      SkDraw.develop(canvas, win, dev);
      SkDraw.sweep(canvas, win, skSeg(u, d * 0.45, d * 0.75), 0.35);
      canvas.restore();
    }

    // Leaf shadows gust across the plate and, lighter, over the photo
    // itself (inside its window: multiply <= 0.18, dapple <= 0.20), so a
    // settled photo stays clean.
    final heroWindow = ui.Rect.fromLTWH(
      window.left * _w,
      window.top * _h,
      window.width * _w,
      window.height * _h,
    );
    final outside = ui.Path.combine(
      ui.PathOperation.difference,
      ui.Path()..addRect(const ui.Rect.fromLTWH(-_w, -_h, _w * 3, _h * 3)),
      ui.Path()..addRect(heroWindow),
    );
    for (final inside in [false, true]) {
      canvas.save();
      if (inside) {
        canvas.clipRect(heroWindow);
      } else {
        canvas.clipPath(outside);
      }
      _leafShadows(c, t, inside ? maxLeaf : null);
      SkDraw.dapple(
        canvas,
        c.images,
        t * 1.7,
        11,
        11,
        const ui.Rect.fromLTWH(0.2, 0.25, 0.6, 0.45),
        inside ? maxDapple : 0.42,
      );
      canvas.restore();
    }
    SkDraw.dust(canvas, t, 13, 18, 0.5);
    final cap = photo?.caption;
    if (cap != null) {
      SkText.hand(
        canvas,
        cap,
        _w * 0.5,
        _h * 0.67,
        34,
        SkEase.sine(skSeg(u, d * 0.45, d * 0.45 + 1.2)),
      );
    }
    c.noteLine(_w * 0.5, _h * 0.755, from: d * 0.3);
    canvas.restore();
  }
}
