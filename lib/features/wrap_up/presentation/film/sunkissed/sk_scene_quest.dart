import 'dart:math' as math;
import 'dart:ui' as ui;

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

/// 2 · Quest list (spec §2, plate 02, 6 / 7 / 10 beats, 0–1 photo): the
/// list in pencil, each line ticked with a sun stamp. With one photo, a
/// postage stamp drops into the box and four wavy postmark lines ink in.
class SkQuestScene extends SkSceneDef {
  const SkQuestScene();

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final p = skSat(u / spec.dur);
    return SkCamera(
      s: 1.1 + p * 0.06,
      cx: 0.5 + math.sin(u * 0.3) * 0.01,
      cy: skLerp(0.44, 0.6, SkEase.sine(p)),
    ).clamped;
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) => const SkSlot(
    _w * 0.8,
    _h * 0.235,
    _w * 0.12,
    0.06,
    SkPrintKind.stamp,
  );

  @override
  void draw(SkSceneContext c) {
    final canvas = c.canvas;
    final u = c.u;
    final d = c.d;
    canvas.save();
    canvas.transform(cam(c.spec, u).matrix());
    SkDraw.plate(canvas, c.images.plate(SkPlate.p02));
    SkDraw.leafShadow(canvas, c.images, c.t, 0.15, 0.12, 1.5, 0.16, 2);
    SkDraw.dust(canvas, c.t, 9, 26, 0.6);

    final items = c.spec.questItems.take(6).toList();
    final n = items.length;
    if (n > 0) {
      final span = d * 0.78 / n;
      for (var i = 0; i < n; i++) {
        final y = _h * (0.42 + i * 0.07);
        final t0 = d * 0.08 + i * span;
        // A faint pencil rule draws in, then the line writes.
        final rp = skSeg(u, t0 - 0.4, t0 + 0.2);
        canvas.drawLine(
          ui.Offset(_w * 0.12, y + 8),
          ui.Offset(_w * skLerp(0.12, 0.86, rp), y + 8),
          ui.Paint()
            ..color = const ui.Color.fromRGBO(120, 90, 60, 0.22)
            ..strokeWidth = 1,
        );
        SkText.hand(
          canvas,
          items[i],
          _w * 0.22,
          y,
          27,
          skSeg(u, t0, t0 + span * 0.62),
          align: ui.TextAlign.left,
        );
        final tick = t0 + span * 0.62;
        SkGlyphs.sunGlyph(
          canvas,
          _w * 0.15,
          y - 8,
          15,
          skSeg(u, tick, tick + 0.55),
          i.isOdd ? SkColors.coral : SkColors.turquoise,
        );
        SkGlyphs.puff(
          canvas,
          _w * 0.15,
          y - 8,
          skSeg(u, tick + 0.18, tick + 0.8),
          i,
        );
      }
    }

    final photo = c.spec.photos.isEmpty ? null : c.spec.photos.first;
    if (photo != null && c.hide != photo.id) {
      const s = SkSlot(_w * 0.8, _h * 0.235, _w * 0.12, 0.06);
      final k = skSeg(u, d * 0.15, d * 0.15 + 0.5);
      if (k > 0) {
        SkPrint.draw(
          canvas,
          c.print(photo),
          s.x,
          s.y,
          s.w,
          s.rot,
          style: SkPrintStyle(
            kind: SkPrintKind.stamp,
            scale:
                skLerp(1.6, 1, SkEase.out(k)) * (1 + 0.02 * math.sin(u * 1.4)),
            alpha: skSat(k * 3),
          ),
        );
      }
      // Four wavy postmark lines ink in.
      final post = ui.Paint()
        ..color = SkColors.ink.withValues(
          alpha: 0.55 * skSeg(u, d * 0.15 + 0.4, d * 0.15 + 0.8),
        )
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.5;
      for (var i = 0; i < 4; i++) {
        final path = ui.Path();
        for (var x = 0.0; x < 70; x += 3) {
          final px = _w * 0.68 + x;
          final py = _h * 0.22 + i * 7 + math.sin(x * 0.2) * 2;
          x == 0 ? path.moveTo(px, py) : path.lineTo(px, py);
        }
        canvas.drawPath(path, post);
      }
    }
    canvas.restore();
  }
}
