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

/// 7 · Rack (spec §2, plate 07, 10 / 13 / 14 beats, 4–6 photos): a
/// postcard rack spins, one turn per photo, then the cards are pulled out
/// one by one and fanned like a hand.
class SkRackScene extends SkSceneDef {
  const SkRackScene();

  /// The clean centre column (fractions of the frame's width).
  static const colX = [0.545, 0.77];
  static double rowY(int k) => 0.14 + k * 0.0955;

  /// The rows photos take, in turn (8 slots).
  static const rows = [3, 1, 5, 2, 6, 4];

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final d = spec.dur;
    final a = SkEase.io(skSeg(u, d * 0.5, d * 0.65));
    return SkCamera(
      s: skLerp(1.12 + skSat(u / d) * 0.08, 1.04, a),
      cx: skLerp(0.62, 0.5, a),
      cy: skLerp(0.46, 0.5, a) + math.sin(u * 0.4) * 0.005,
    ).clamped;
  }

  /// Card [k] of [n] in the fan: pivot (0.47, 0.98), radius 0.5 W across
  /// and 0.4 H up, spread `min(0.9, 0.22·(n − 1))` rad.
  static ({double x, double y, double rot}) fan(int n, int k) {
    final span = math.min(0.9, 0.22 * (n - 1));
    final a = -span / 2 + (n == 1 ? 0 : k * span / (n - 1));
    return (
      x: _w * 0.47 + math.sin(a) * _w * 0.5,
      y: _h * 0.98 - math.cos(a) * _h * 0.4,
      rot: a,
    );
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) {
    final d = spec.dur;
    final n = spec.photos.length;
    final pullStart = d * 0.46 + 0.1;
    final pullPer = (d * 0.92 - pullStart) / n;
    if (u < pullStart + k * pullPer) {
      final c = cam(spec, u);
      final sp = c.toScreen(
        (colX[0] + colX[1]) / 2 * _w,
        (rowY(rows[k]) + 0.044) * _h,
      );
      return SkSlot(
        sp.dx,
        sp.dy,
        (colX[1] - colX[0]) * _w * c.s,
        0,
        SkPrintKind.postcard,
      );
    }
    final f = fan(n, k);
    return SkSlot(f.x, f.y, _w * 0.4, f.rot, SkPrintKind.postcard);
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
    SkDraw.plate(canvas, c.images.plate(SkPlate.p07));

    // Street bokeh flickers in the shop window.
    final glow = c.images.sprite(SkSprite.glow);
    if (glow != null) {
      final src = ui.Rect.fromLTWH(
        0,
        0,
        glow.width.toDouble(),
        glow.height.toDouble(),
      );
      final paint = ui.Paint()..blendMode = ui.BlendMode.screen;
      for (var i = 0; i < 10; i++) {
        final r = 8 + skH2(i, 40) * 16;
        paint.color = ui.Color.fromRGBO(
          0,
          0,
          0,
          skSat(0.25 + 0.35 * skVnoise(t * 2 + i * 9, 41)),
        );
        canvas.drawImageRect(
          glow,
          src,
          ui.Rect.fromLTWH(
            _w * (0.02 + skH2(i, 42) * 0.3) - r,
            _h * (0.33 + skH2(i, 43) * 0.4) - r,
            r * 2,
            r * 2,
          ),
          paint,
        );
      }
    }
    // The awning's stripe shadow moves across the pavement (6 px/s).
    canvas.save();
    canvas.clipRect(const ui.Rect.fromLTWH(0, _h * 0.72, _w, _h * 0.28));
    final stripe = ui.Paint()
      ..blendMode = ui.BlendMode.multiply
      ..color = const ui.Color.fromRGBO(0x9A, 0x5A, 0x3C, 0.12);
    final so = (t * 6) % 60;
    for (var i = -2; i < 14; i++) {
      canvas.drawPath(
        ui.Path()
          ..moveTo(i * 60 + so, _h * 0.72)
          ..lineTo(i * 60 + so + 30, _h * 0.72)
          ..lineTo(i * 60 + so - 60, _h)
          ..lineTo(i * 60 + so - 90, _h)
          ..close(),
        stripe,
      );
    }
    canvas.restore();
    c.balloon(SkBalloonScene.rack);

    // The spin: each turn squashes the column; at the zero crossing the
    // next card swaps in facing the camera.
    final spinEnd = d * 0.46;
    final per = spinEnd / n;
    final turn = (u / per).floor();
    final tp = (u % per) / per;
    final squash = u < spinEnd
        ? (math.cos(skSeg(tp, 0, 0.35) * math.pi)).abs()
        : 1.0;
    final showN = u < spinEnd ? turn + (tp > 0.175 ? 1 : 0) : n;
    final pullStart = spinEnd + 0.1;
    final pullPer = (d * 0.92 - pullStart) / n;
    const cw = (0.77 - 0.545) * _w;
    const ch = 0.088 * _h;
    for (var r = 0; r < 8; r++) {
      final y = rowY(r) * _h;
      final k = rows.indexOf(r);
      // A card carried in (#557) is settled in its slot from the cut on:
      // shown before the spin reaches it, and never squashed by it.
      final carried = k >= 0 && k < n && c.spec.photos[k].id == c.spec.carryIn;
      canvas.save();
      canvas.translate(colX[0] * _w + cw / 2, y + ch / 2);
      if (!carried) canvas.scale(math.max(0.04, squash), 1);
      if (k >= 0 && k < n && (k < showN || carried)) {
        final photo = c.spec.photos[k];
        final pulled = skSeg(
          u,
          pullStart + k * pullPer,
          pullStart + k * pullPer + 0.2,
        );
        if (pulled <= 0 && c.hide != photo.id) {
          canvas.drawRect(
            const ui.Rect.fromLTWH(-cw / 2, -ch / 2, cw, ch),
            ui.Paint()..color = const ui.Color(0xFFFBF3E3),
          );
          SkPrint.photoInto(
            canvas,
            c.print(photo),
            const ui.Rect.fromLTWH(-cw / 2 + 4, -ch / 2 + 4, cw - 8, ch - 8),
          );
        } else {
          canvas.drawRect(
            const ui.Rect.fromLTWH(-cw / 2, -ch / 2, cw, ch * 0.15),
            ui.Paint()..color = const ui.Color.fromRGBO(70, 45, 25, 0.18),
          );
        }
      } else if (u < spinEnd) {
        canvas.drawRect(
          const ui.Rect.fromLTWH(-cw / 2, -ch / 2, cw, ch),
          ui.Paint()..color = const ui.Color(0xFFFBF3E6),
        );
      }
      canvas.restore();
    }
    if (u < spinEnd) {
      // A light band sweeps across the column.
      final bx = (colX[0] + (colX[1] - colX[0]) * tp) * _w;
      canvas.drawRect(
        ui.Rect.fromLTWH(bx - 30, _h * 0.13, 60, _h * 0.78),
        ui.Paint()
          ..blendMode = ui.BlendMode.screen
          ..shader = ui.Gradient.linear(
            ui.Offset(bx - 30, 0),
            ui.Offset(bx + 30, 0),
            const [
              ui.Color.fromRGBO(255, 255, 255, 0),
              ui.Color.fromRGBO(255, 245, 220, 0.5),
              ui.Color.fromRGBO(255, 255, 255, 0),
            ],
            const [0, 0.5, 1],
          ),
      );
    }
    canvas.restore();

    // Pulled out one by one and fanned (screen space, no camera).
    for (var k = 0; k < n; k++) {
      final photo = c.spec.photos[k];
      if (c.hide == photo.id) continue;
      final r = rows[k];
      final t0 = pullStart + k * pullPer;
      final a = SkEase.io(skSeg(u, t0, t0 + 0.9));
      if (a <= 0) continue;
      final src = cam.toScreen(
        (colX[0] + colX[1]) / 2 * _w,
        (rowY(r) + 0.044) * _h,
      );
      final f = fan(n, k);
      SkPrint.draw(
        canvas,
        c.print(photo),
        skLerp(src.dx, f.x, a) + math.sin(u + k) * 1.5,
        skLerp(src.dy, f.y, a) - math.sin(a * math.pi) * 40,
        skLerp((colX[1] - colX[0]) * _w * cam.s, _w * 0.4, a),
        skLerp(0, f.rot, a) + math.sin(u * 0.9 + k) * 0.01,
        style: SkPrintStyle(
          kind: SkPrintKind.postcard,
          caption: photo.caption,
          capP: skSeg(u, t0 + 0.8, t0 + 1.5),
        ),
      );
    }
    c.noteLine(_w * 0.5, _h * 0.9, from: pullStart);
  }
}
