import 'dart:math' as math;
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

/// 6 · Pair (spec §2, plate 06, 7 / 8 / 10 beats, 2–3 photos): two prints
/// on a café table, developing half a beat apart, an iced coffee in the
/// corner and an optional third print sliding in. A reveal moment.
class SkPairScene extends SkSceneDef {
  const SkPairScene();

  /// The plate's two print windows (fractions of the frame).
  static const windows = [
    ui.Rect.fromLTWH(0.114, 0.39, 0.333, 0.199),
    ui.Rect.fromLTWH(0.553, 0.39, 0.334, 0.199),
  ];

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final p = skSat(u / spec.dur);
    return SkCamera(
      s: 1.16 + p * 0.03,
      cx: skLerp(0.4, 0.6, p),
      cy: 0.47 + math.sin(u * 0.5) * 0.008,
    ).clamped;
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) {
    final c = cam(spec, u);
    if (k == 2) {
      final sp = c.toScreen(_w * 0.8, _h * 0.57);
      return SkSlot(sp.dx, sp.dy, _w * 0.36 * c.s, 0.2);
    }
    final q = windows[k.clamp(0, 1)];
    final sp = c.toScreen((q.left + q.width / 2) * _w, 0.5075 * _h);
    return SkSlot(sp.dx, sp.dy, _w * 0.383 * c.s, 0);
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
    SkDraw.plate(canvas, c.images.plate(SkPlate.p06));

    // The glass's shadow sways.
    canvas.save();
    canvas.translate(_w * 0.62, _h * 0.17);
    canvas.rotate(0.6 + math.sin(t * 0.8) * 0.06);
    canvas.drawOval(
      const ui.Rect.fromLTRB(-30, -22, 110, 22),
      ui.Paint()
        ..blendMode = ui.BlendMode.multiply
        ..color = const ui.Color.fromRGBO(0x7A, 0x51, 0x34, 0.22)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 10),
    );
    canvas.restore();
    SkDraw.leafShadow(canvas, c.images, t, 0.9, 0.8, 1.3, 0.12, 9);

    final order = n >= 3 ? const [0, 1, 2] : const [0, 1];
    for (final k in order) {
      if (k >= n) continue;
      final photo = c.spec.photos[k];
      if (c.hide == photo.id) continue;
      final carried = photo.id == c.spec.carryIn;
      if (k < 2) {
        final q = windows[k];
        final win = ui.Rect.fromLTWH(
          q.left * _w,
          q.top * _h,
          q.width * _w,
          q.height * _h,
        );
        final t0 = d * 0.1 + k * 0.6 * 0.5;
        SkPrint.photoInto(canvas, c.print(photo), win);
        if (!carried) SkDraw.develop(canvas, win, skSeg(u, t0, t0 + 2));
        SkDraw.sweep(
          canvas,
          win,
          skSeg(u, d * 0.55 + k * 0.4, d * 0.8 + k * 0.4),
          0.3,
        );
        final cap = photo.caption;
        if (cap != null) {
          SkText.hand(
            canvas,
            cap,
            win.center.dx,
            _h * 0.625,
            24,
            skSeg(u, t0 + 1.6, t0 + 2.6),
            color: SkColors.inkSoft,
          );
        }
      } else {
        // The third print slides in from the right, jaunty at +11°.
        final t0 = d * 0.42;
        final a = carried ? 1.0 : SkEase.out(skSeg(u, t0, t0 + 0.9));
        if (a > 0) {
          SkPrint.draw(
            canvas,
            c.print(photo),
            skLerp(_w * 1.35, _w * 0.8, a),
            _h * 0.57 + math.sin(u) * 2,
            _w * 0.36,
            0.2 + (1 - a) * 0.3,
            style: SkPrintStyle(
              caption: carried ? photo.place : photo.caption,
              capP: carried ? 1 : skSeg(u, t0 + 0.8, t0 + 1.6),
              scale: 1 + 0.012 * math.sin(u * 1.4),
            ),
          );
        }
      }
    }

    // The glass in front: ice clinks and a condensation drop runs.
    SkDraw.cutout(canvas, c.images, SkCutout.coffee, cam);
    canvas.save();
    canvas.transform(cam.matrix(depth: SkCutout.coffee.depth));
    final clink = (u / 1.6).floor();
    final ck = (u % 1.6) / 1.6;
    for (var i = 0; i < 3; i++) {
      final jx = (skH2(clink, i) - 0.5) * 8 * (1 - SkEase.out(skSat(ck * 3)));
      final x = _w * (0.43 + i * 0.06) + jx;
      final y = _h * (0.035 + (i % 2) * 0.03);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(x, y, 22, 18),
          const ui.Radius.circular(5),
        ),
        ui.Paint()
          ..blendMode = ui.BlendMode.screen
          ..color = ui.Color.fromRGBO(
            255,
            250,
            240,
            0.35 + 0.35 * (1 - skSat(ck * 4)),
          ),
      );
    }
    final dp = (u * 0.35) % 1;
    const dx = _w * 0.636;
    final dy = _h * skLerp(0.03, 0.16, SkEase.inn(dp));
    canvas.drawLine(
      const ui.Offset(dx, _h * 0.03),
      ui.Offset(dx, dy),
      ui.Paint()
        ..color = const ui.Color.fromRGBO(255, 255, 255, 0.5 * 0.6)
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      ui.Offset(dx, dy),
      3.2,
      ui.Paint()..color = const ui.Color.fromRGBO(255, 255, 255, 0.85 * 0.6),
    );
    canvas.restore();
    // Under the windows and the third print, on the table.
    c.noteLine(_w * 0.5, _h * 0.83, from: d * 0.3);
    canvas.restore();
  }
}
