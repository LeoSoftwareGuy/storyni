import 'dart:math' as math;
import 'dart:ui' as ui;

import 'sk_camera.dart';
import 'sk_draw.dart';
import 'sk_math.dart';
import 'sk_print.dart';
import 'sk_scene.dart';
import 'sk_story.dart';
import 'sk_tokens.dart';

const _w = SkFrame.width;
const _h = SkFrame.height;

/// 8 · Montage (spec §2, plate 08, 5–9 photos): a camera flashes and a
/// print drops onto the stack on every shot, the camera shaking a little
/// each time. The flash bloom is the film's one white flash.
class SkMontageScene extends SkSceneDef {
  const SkMontageScene();

  /// Film wheel ticks and the flash's origin, as fractions of the frame.
  static const _wheel = (0.393, 0.903);
  static const _flash = (0.375, 0.845);

  /// The flash bloom's last moment, in seconds after the shot.
  static const _bloomEnd = 0.3;

  /// The bloom's strength [d] seconds after a shot: a sharp decay that
  /// reaches exactly 0 at 0.3 s.
  static double bloom(double d) => d >= _bloomEnd
      ? 0
      : math.exp(-math.max(0, d) * 11) *
            (1 - skSeg(d, _bloomEnd * 0.6, _bloomEnd));

  /// The first shot's flash, seconds into the scene (#557: 0.3 s — at
  /// 0.06 D the montage opened on ~1 s of camera alone).
  static const double firstShot = 0.3;

  /// The moment each shot fires: the first at [firstShot], then one per
  /// `min(1.4 beats, 0.82·D / n)`.
  static List<double> shots(SkSceneSpec spec) {
    final n = spec.photos.length;
    final gap = math.min(SkFrame.beat * 1.4, spec.dur * 0.82 / n);
    return [for (var k = 0; k < n; k++) firstShot + k * gap];
  }

  static ({double x, double y, double rot}) pos(int k) => (
    x: _w * (0.5 + (skH2(k, 61) - 0.5) * 0.22),
    y: _h * (0.33 + (skH2(k, 62) - 0.5) * 0.12),
    rot: (skH2(k, 63) - 0.5) * 0.5,
  );

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    var sh = 0.0;
    for (final t in shots(spec)) {
      final d = u - t;
      if (d >= 0 && d < 0.5) sh += math.sin(d * 50) * math.exp(-d * 9);
    }
    return SkCamera(
      s: 1.05 + skSat(u / spec.dur) * 0.09,
      cx: 0.5 + math.sin(u * 0.6) * 0.015,
      cy: 0.5,
      dx: sh * 5,
      dy: sh * 3,
    ).clamped;
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) {
    final p = pos(k);
    return SkSlot(p.x, p.y, _w * 0.5, p.rot);
  }

  @override
  void draw(SkSceneContext c) {
    final canvas = c.canvas;
    final u = c.u;
    final t = c.t;
    final ts = shots(c.spec);
    final cam = this.cam(c.spec, u);
    canvas.save();
    canvas.transform(cam.matrix());
    SkDraw.plate(canvas, c.images.plate(SkPlate.p08));
    // Bokeh breathes.
    for (var i = 0; i < 16; i++) {
      final r = (16 + skH2(i, 70) * 34) * (1 + 0.25 * math.sin(t * 1.6 + i));
      final x =
          (((skH2(i, 71) + t * 0.02 * (i.isOdd ? 1 : -1)) % 1) + 1) % 1 * _w;
      SkDraw.glowAt(
        canvas,
        c.images,
        x,
        _h * skH2(i, 72) * 0.6 + math.sin(t * 0.7 + i) * 12,
        r,
        0.3 + 0.25 * math.sin(t * 1.4 + i * 2),
      );
    }
    canvas.restore();
    SkDraw.cutout(canvas, c.images, SkCutout.camera, cam);

    // The film wheel ticks once per shot.
    final fired = ts.where((x) => u >= x).length;
    canvas.save();
    canvas.transform(cam.matrix(depth: SkCutout.camera.depth));
    canvas.translate(_w * _wheel.$1, _h * _wheel.$2);
    canvas.rotate(fired * 0.7);
    final tick = ui.Paint()
      ..color = const ui.Color.fromRGBO(255, 255, 255, 0.35)
      ..strokeWidth = 2
      ..style = ui.PaintingStyle.stroke;
    for (var i = 0; i < 8; i++) {
      canvas.rotate(math.pi / 4);
      canvas.drawLine(const ui.Offset(10, 0), const ui.Offset(19, 0), tick);
    }
    canvas.restore();

    // The stack, in screen space so the shake doesn't wobble the prints.
    for (var k = 0; k < c.spec.photos.length; k++) {
      final photo = c.spec.photos[k];
      if (c.hide == photo.id) continue;
      final carried = photo.id == c.spec.carryIn && k == 0;
      final p = pos(k);
      final a = carried ? 1.0 : skSeg(u, ts[k], ts[k] + 0.32);
      if (a <= 0) continue;
      final b = SkEase.back(a);
      final br = 1 + 0.03 * math.sin(u * 1.1 + k * 0.7);
      SkPrint.draw(
        canvas,
        c.print(photo),
        p.x + math.sin(u * 0.9 + k) * 4,
        skLerp(-_h * 0.25, p.y, b) + math.cos(u * 0.8 + k) * 3,
        _w * 0.5,
        p.rot + (1 - a) * 0.5 + math.sin(u * 0.9 + k) * 0.025,
        style: SkPrintStyle(
          scale: skLerp(1.15, 1, a) * br,
          // Carried in (#557): the place its flight wrote, already there.
          caption: carried ? photo.place : photo.caption,
          capP: carried ? 1 : skSeg(u, ts[k] + 0.3, ts[k] + 0.9),
          sweep: ((u - ts[k]) * 0.45) % 1.6,
        ),
      );
    }

    // The flash bloom of every shot.
    for (final x in ts) {
      final d = u - x;
      // Gone by 0.3 s, so a print is clean as it settles.
      if (d < -0.02 || d >= _bloomEnd) continue;
      final f = bloom(d);
      final fp = cam.toScreen(_w * _flash.$1, _h * _flash.$2);
      const r = _w * 1.1;
      ui.Color col(int r, int g, int b, double a) =>
          ui.Color.fromRGBO(r, g, b, skSat(a * f));
      canvas.drawRect(
        SkFrame.rect,
        ui.Paint()
          ..blendMode = ui.BlendMode.plus
          ..shader = ui.Gradient.radial(
            fp,
            r,
            [
              col(255, 255, 255, 1),
              col(255, 250, 235, 0.6),
              col(255, 240, 220, 0),
            ],
            const [0, 0.3, 1],
          ),
      );
      canvas.drawRect(
        SkFrame.rect,
        ui.Paint()
          ..blendMode = ui.BlendMode.plus
          ..color = col(255, 255, 255, 0.35),
      );
    }
  }
}
