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

/// 11 · Summer night (spec §2, plate 11, 8 / 9 / 11 beats, 2–3 photos):
/// prints pegged to a string of lights, swinging; fireflies, flickering
/// bulbs and a candle in the foreground. Evening photos.
class SkNightScene extends SkSceneDef {
  const SkNightScene();

  /// The plate's 31 bulbs, as fractions of the frame (x, y).
  static const bulbs = [
    (.006, .167), (.043, .2), (.065, .236), (.099, .133), (.111, .216),
    (.127, .27), (.172, .3), (.198, .252), (.244, .321), (.295, .277),
    (.305, .334), (.346, .259), (.39, .335), (.406, .29), (.47, .318),
    (.496, .326), (.517, .293), (.583, .339), (.586, .293), (.629, .269),
    (.669, .341), (.703, .249), (.757, .328), (.786, .221), (.804, .307),
    (.857, .276), (.874, .158), (.897, .242), (.921, .207), (.949, .166),
    (.978, .114), //
  ];

  /// The string's sag (x → y, fractions), linearly interpolated.
  static const _str = [
    (0.0, 0.15),
    (0.1, 0.2),
    (0.33, 0.3),
    (0.47, 0.345),
    (0.58, 0.36),
    (0.78, 0.31),
    (1.0, 0.22),
  ];

  static double strY(double x) {
    for (var i = 1; i < _str.length; i++) {
      if (x <= _str[i].$1) {
        final a = _str[i - 1];
        final b = _str[i];
        return skLerp(a.$2, b.$2, (x - a.$1) / (b.$1 - a.$1));
      }
    }
    return 0.08;
  }

  static double pegX(int n, int k) =>
      (n == 2 ? [0.3, 0.7] : [0.2, 0.5, 0.78])[k];

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final q = skSat(u / spec.dur);
    final p = (SkEase.io(q) + q) / 2;
    return SkCamera(
      s: skLerp(1.3, 1.06, p),
      cx: 0.5 + math.sin(u * 0.4) * 0.01,
      cy: skLerp(0.78, 0.4, p),
    ).clamped;
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) {
    final n = spec.photos.length;
    if (n < 2 || n > 3 || k >= n) return null;
    final c = cam(spec, u);
    final px = pegX(n, k);
    final sp = c.toScreen(px * _w, strY(px) * _h + _w * 0.17);
    return SkSlot(sp.dx, sp.dy, _w * 0.26 * c.s, 0);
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
    SkDraw.plate(canvas, c.images.plate(SkPlate.p11));
    // Bulbs flicker.
    for (var i = 0; i < bulbs.length; i++) {
      final fl =
          0.55 +
          0.45 * skVnoise(t * 3 + i * 13, 100 + i) -
          (skVnoise(t * 9 + i * 7, 200 + i) > 0.92 ? 0.3 : 0);
      SkDraw.glowAt(
        canvas,
        c.images,
        bulbs[i].$1 * _w,
        bulbs[i].$2 * _h,
        26,
        0.28 * fl,
        blend: ui.BlendMode.plus,
      );
    }
    c.balloon(SkBalloonScene.night);
    // Prints on the string, swinging.
    for (var k = 0; k < n && k < 3; k++) {
      final photo = c.spec.photos[k];
      if (c.hide == photo.id) continue;
      final px = pegX(n, k) * _w;
      final py = strY(px / _w) * _h;
      final carried = photo.id == c.spec.carryIn;
      final t0 = d * 0.15 + k * 0.7;
      final a = carried ? 1.0 : SkEase.back(skSeg(u, t0, t0 + 1.0));
      if (a <= 0) continue;
      final swing =
          math.sin(u * 1.6 + k * 1.9) * 0.08 + skWob(u, 0.5, k) * 0.04;
      canvas.save();
      canvas.translate(px, skLerp(py + _h * 0.7, py, a));
      canvas.rotate(swing);
      final dims = SkPrintDims.of(
        photo.orientation,
        _w * 0.26,
        SkPrintKind.print,
      );
      SkPrint.draw(
        canvas,
        c.print(photo),
        0,
        dims.h / 2 + 4,
        _w * 0.26,
        0,
        style: SkPrintStyle(
          peg: true,
          // Carried in (#557): the place its flight wrote, already there.
          caption: carried ? photo.place : photo.caption,
          capP: carried ? 1 : skSeg(u, t0 + 0.8, t0 + 1.6),
          light: 0.05 + 0.04 * math.sin(t * 3 + k),
        ),
      );
      canvas.restore();
    }
    // Fireflies.
    final nf = c.lowTier ? 7 : 16;
    for (var i = 0; i < nf; i++) {
      final x =
          _w * (0.1 + skH2(i, 110) * 0.8) +
          math.sin(t * 0.5 + i * 2) * 40 +
          math.sin(t * 1.3 + i) * 12;
      final y =
          _h * (0.42 + skH2(i, 111) * 0.36) + math.cos(t * 0.4 + i * 3) * 30;
      final bl = math.max(0.0, math.sin(t * 1.7 + i * 2.3));
      SkDraw.glowAt(
        canvas,
        c.images,
        x,
        y,
        7 + bl * 5,
        0.25 + bl * 0.75,
        blend: ui.BlendMode.plus,
      );
    }
    canvas.restore();
    // The candle: breathing flame and a light pool (foreground parallax).
    SkDraw.cutout(canvas, c.images, SkCutout.candle, cam);
    canvas.save();
    canvas.transform(cam.matrix(depth: 1.1));
    final br = 1 + 0.12 * math.sin(t * 5) + 0.08 * skWob(t, 3, 7);
    SkDraw.glowAt(
      canvas,
      c.images,
      _w * 0.497,
      _h * 0.9,
      50 * br,
      0.55,
      blend: ui.BlendMode.plus,
    );
    canvas.save();
    canvas.translate(_w * 0.5, _h * 0.968);
    canvas.scale(2.6, 0.45);
    SkDraw.glowAt(
      canvas,
      c.images,
      0,
      0,
      70,
      0.22 * br,
      blend: ui.BlendMode.plus,
    );
    canvas.restore();
    c.noteLine(
      _w * 0.5,
      // In the dark sky under the string, above the candle.
      _h * 0.7,
      from: d * 0.3,
      color: SkColors.cream,
      shadow: const ui.Color.fromRGBO(40, 20, 30, 0.9),
    );
    canvas.restore();
  }
}
