import 'dart:math' as math;
import 'dart:ui' as ui;

import '../export/film_text_canvas.dart';
import '../marks/balloon_mark.dart';
import 'sk_balloon.dart';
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

/// 12 · Finale (spec §2, plate 12, 6–12 photos): prints fly in from every
/// edge into a ring around the setting sun, which then rotates; the sun
/// swells, the horizon shimmers, the screen warms.
class SkFinaleScene extends SkSceneDef {
  const SkFinaleScene();

  static const _edges = [
    (0.5, -0.2),
    (1.25, 0.3),
    (1.2, 1.1),
    (0.5, 1.25),
    (-0.25, 1.0),
    (-0.25, 0.3),
    (1.2, -0.1),
    (-0.2, -0.1),
  ];

  /// Ray [k] of [n] on the ring (frame px, before the camera).
  static ({double x, double y, double rot}) ray(
    int n,
    int k,
    double u,
    double d,
  ) {
    const r = _w * 0.33;
    final done = d * 0.08 + n * 0.32 + 1.0;
    final rotA = math.max(0.0, u - done) * 0.09;
    final a = -math.pi / 2 + k * 2 * math.pi / n + rotA;
    return (
      x: _w * 0.5 + math.cos(a) * r,
      y: _h * 0.64 + math.sin(a) * r,
      rot: a + math.pi / 2,
    );
  }

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final p = skSat(u / spec.dur);
    return SkCamera(s: 1.02 + p * 0.07, cx: 0.5, cy: 0.56 + p * 0.03).clamped;
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) {
    if (k >= spec.photos.length) return null;
    final c = cam(spec, u);
    final r = ray(spec.photos.length, k, u, spec.dur);
    final sp = c.toScreen(r.x, r.y);
    return SkSlot(sp.dx, sp.dy, _w * 0.17 * c.s, r.rot);
  }

  @override
  void draw(SkSceneContext c) {
    final canvas = c.canvas;
    final u = c.u;
    final t = c.t;
    final d = c.d;
    final n = c.spec.photos.length;
    final cam = this.cam(c.spec, u);

    // The backdrop is recorded once: drawn as is, then again in thin
    // slices at the horizon to shimmer.
    final rec = ui.PictureRecorder();
    final bc = FilmTextCanvas.recording(rec, SkFrame.rect);
    final inner = SkSceneContext(
      canvas: bc,
      spec: c.spec,
      u: u,
      t: t,
      images: c.images,
      trip: c.trip,
      hide: c.hide,
      lowTier: c.lowTier,
    );
    bc.save();
    bc.transform(cam.matrix());
    SkDraw.plate(bc, c.images.plate(SkPlate.p12));
    final sw = 1 + SkEase.sine(skSeg(u, d * 0.4, d)) * 0.35;
    const sx = _w * 0.5;
    const sy = _h * 0.64;
    final big = _w * 0.13 * 3.2 * sw;
    final bloom = 0.55 + 0.3 * skSeg(u, d * 0.4, d);
    ui.Color col(int r, int g, int b, double a) =>
        ui.Color.fromRGBO(r, g, b, skSat(a * bloom));
    bc.drawRect(
      ui.Rect.fromLTWH(sx - big, sy - big, big * 2, big * 2),
      ui.Paint()
        ..blendMode = ui.BlendMode.screen
        ..shader = ui.Gradient.radial(
          const ui.Offset(sx, sy),
          big,
          [
            col(255, 250, 225, 0.95),
            col(255, 250, 225, 0.95),
            col(255, 214, 150, 0.5),
            col(255, 180, 110, 0),
          ],
          [
            0,
            _w * 0.1 / big,
            _w * 0.1 / big + 0.4 * (1 - _w * 0.1 / big),
            1,
          ],
        ),
    );
    final sunR = _w * 0.13 * (1 + (sw - 1) * 0.4);
    bc.drawCircle(
      const ui.Offset(sx, sy),
      sunR,
      ui.Paint()
        ..color = const ui.Color(0xFFFFF3C4)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 20),
    );
    bc.drawCircle(
      const ui.Offset(sx, sy),
      sunR,
      ui.Paint()..color = const ui.Color(0xFFFFFBE9),
    );
    inner.balloon(
      SkBalloonScene.finale,
      skip: c.spec.balloonCarryOut && u > d - SkFrame.transition / 2,
    );
    bc.restore();
    final pic = rec.endRecording();
    canvas.drawPicture(pic);
    final hy = cam.toScreen(0, _h * 0.79).dy;
    final step = c.lowTier ? 6.0 : 3.0;
    // The slices come from one image of the horizon band (#634): drawing
    // the whole backdrop again for each of its ~19 slices took up to
    // 900 MB of GPU memory a frame on an iPhone 17 Pro Max.
    final top = hy - 26;
    final bottom = hy + 30 + step;
    final band = _band(pic, top, bottom);
    final src = ui.Rect.fromLTWH(
      0,
      0,
      _w * _bandScale,
      (bottom - top) * _bandScale,
    );
    final dst = ui.Rect.fromLTRB(0, top, _w, bottom);
    final paint = ui.Paint()..filterQuality = ui.FilterQuality.low;
    for (var y = top; y < hy + 30; y += step) {
      final o = math.sin(y * 0.35 + t * 6) * 2.2 * (1 - (y - hy).abs() / 30);
      canvas.save();
      canvas.clipRect(ui.Rect.fromLTWH(0, y, _w, step));
      canvas.translate(o, 0);
      canvas.drawImageRect(band, src, dst, paint);
      canvas.restore();
    }
    band.dispose();
    pic.dispose();

    // Rays fly in from every edge.
    for (var k = 0; k < n; k++) {
      final photo = c.spec.photos[k];
      if (c.hide == photo.id) continue;
      final carried = photo.id == c.spec.carryIn && k == 0;
      final t0 = d * 0.08 + k * 0.32;
      final a = carried ? 1.0 : SkEase.out(skSeg(u, t0, t0 + 1.0));
      if (a <= 0) continue;
      final r = ray(n, k, u, d);
      final dst = cam.toScreen(r.x, r.y);
      final e = _edges[k % _edges.length];
      SkPrint.draw(
        canvas,
        c.print(photo),
        skLerp(e.$1 * _w, dst.dx, a),
        skLerp(e.$2 * _h, dst.dy, a),
        _w * 0.17 * cam.s,
        skLerp(r.rot + 1.5, r.rot, a),
        style: SkPrintStyle(
          shadow: 10,
          light: 0.08 + 0.25 * skSeg(u, d * 0.5, d),
        ),
      );
    }
    // The screen warms.
    canvas.drawRect(
      SkFrame.rect,
      ui.Paint()
        ..blendMode = ui.BlendMode.softLight
        ..color = ui.Color.fromRGBO(
          0xFF,
          0x9A,
          0x4A,
          skSat(0.5 * skSeg(u, d * 0.45, d)),
        ),
    );
  }
}

/// The horizon band's pixels per frame unit: 1620 px across, sharper than
/// any iPhone's screen (1320 px at most) and the 1080 px video.
const _bandScale = 3.0;

/// The rows [top]–[bottom] of [pic] (frame units) as an image at
/// [_bandScale].
ui.Image _band(ui.Picture pic, double top, double bottom) {
  final rec = ui.PictureRecorder();
  ui.Canvas(rec)
    ..scale(_bandScale, _bandScale)
    ..translate(0, -top)
    ..drawPicture(pic);
  final p = rec.endRecording();
  final image = p.toImageSync(
    (_w * _bandScale).ceil(),
    ((bottom - top) * _bandScale).ceil(),
  );
  p.dispose();
  return image;
}

/// 13 · Ending (spec §2, plate 13, 6 / 7 / 8 beats, 0 photos): the trip's
/// title and dates write on under a dimming sky while the balloon, carried
/// in from the finale, rises into the dusk and dissolves; the shared
/// Storyni balloon mark ([BalloonMark], as Golden Vows ends) rises into
/// its place and "made with Storyni" writes on under it.
class SkEndingScene extends SkSceneDef {
  const SkEndingScene();

  /// The Storyni mark in Sunkissed's colours: the balloon's coral to gold,
  /// cream seams, ink band, ropes and basket.
  static const markStyle = BalloonMarkStyle(
    envelope: [SkColors.coral, ui.Color(0xFFF08A5D), SkColors.gold],
    envelopeStops: [0, 0.5, 1],
    gores: ui.Color(0x96FFF6E8),
    band: SkColors.ink,
    ropes: ui.Color(0xFFFFF1DC),
    basket: ui.Color(0xFFFFF1DC),
  );
  static const mark = BalloonMark(style: markStyle);

  /// The mark's height on screen (frame px) and where its centre rests.
  static const markHeight = 66.0;
  static const markY = 0.775;
  static const brandY = 0.86;

  /// When the mark rises in (fractions of the scene) and when the brand
  /// line starts to write, as the Sunkissed balloon dissolves
  /// ([SkBalloon.endingFade] to [SkBalloon.endingRise]).
  static const markIn = (from: 0.6, to: 0.8);
  static const brandAt = 0.72;

  /// How far the mark is in, 0–1, at scene fraction [p].
  static double markAt(double p) =>
      SkEase.out(skSeg(p, markIn.from, markIn.to));

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final p = skSat(u / spec.dur);
    return SkCamera(
      s: 1.04 + p * 0.08,
      cx: 0.5 + math.sin(u * 0.4) * 0.01,
      cy: 0.54 - p * 0.05,
    ).clamped;
  }

  @override
  void draw(SkSceneContext c) {
    final canvas = c.canvas;
    final u = c.u;
    final t = c.t;
    final d = c.d;
    final p = skSat(u / d);
    final cam = this.cam(c.spec, u);
    canvas.save();
    canvas.transform(cam.matrix());
    SkDraw.plate(canvas, c.images.plate(SkPlate.p13));
    // Stars appear at the top.
    final star = ui.Paint()
      ..blendMode = ui.BlendMode.screen
      ..isAntiAlias = true;
    for (var i = 0; i < 40; i++) {
      final st = skSeg(
        u,
        d * 0.25 + skH2(i, 120) * d * 0.5,
        d * 0.3 + skH2(i, 120) * d * 0.5 + 0.6,
      );
      if (st <= 0) continue;
      star.color = ui.Color.fromRGBO(
        0xFF,
        0xFB,
        0xE8,
        skSat(st * (0.5 + 0.5 * math.sin(t * (2 + skH2(i, 121) * 3) + i))),
      );
      canvas.drawCircle(
        ui.Offset(_w * skH2(i, 122), _h * skH2(i, 123) * 0.32),
        0.8 + skH2(i, 124) * 1.4,
        star,
      );
    }
    // Haze wisps drift across.
    final cloud = c.images.sprite(SkSprite.cloud);
    if (cloud != null) {
      final src = ui.Rect.fromLTWH(
        0,
        0,
        cloud.width.toDouble(),
        cloud.height.toDouble(),
      );
      for (var i = 0; i < 7; i++) {
        final x =
            (((skH2(i, 131) * 1.4 +
                        t * (0.06 + i * 0.012) * (i.isOdd ? 1 : 0.7)) %
                    1.6) -
                0.3) *
            _w;
        final y = _h * (0.25 + skH2(i, 132) * 0.6);
        canvas.drawImageRect(
          cloud,
          src,
          ui.Rect.fromLTWH(x, y, 300 * (0.8 + skH2(i, 133) * 0.6), 110),
          ui.Paint()
            ..filterQuality = ui.FilterQuality.low
            ..color = ui.Color.fromRGBO(
              0,
              0,
              0,
              skSat(0.5 + 0.2 * math.sin(t * 0.8 + i)),
            ),
        );
      }
    }
    SkDraw.glowAt(
      canvas,
      c.images,
      _w * (0.5 + math.sin(u * 0.5) * 0.05),
      _h * 0.9,
      _w * (0.55 + 0.08 * math.sin(u * 0.9)),
      0.35 + 0.25 * math.sin(u * 1.4),
      ry: _w * (0.55 + 0.08 * math.sin(u * 0.9)) * 0.6,
    );
    c.balloon(
      SkBalloonScene.ending,
      skip: c.spec.balloonCarry && u < SkFrame.transition / 2,
      // Parked by Reduce Motion, it still hands off to the mark.
      alpha: c.reduced
          ? 1 - skSeg(p, SkBalloon.endingFade, SkBalloon.endingRise)
          : 1,
    );
    canvas.restore();

    // Warm, then dim.
    canvas.drawRect(
      SkFrame.rect,
      ui.Paint()
        ..blendMode = ui.BlendMode.softLight
        ..color = ui.Color.fromRGBO(
          0xFF,
          0x9D,
          0x55,
          skSat(0.5 * math.sin(skSeg(u, 0, d * 0.7) * math.pi)),
        ),
    );
    canvas.drawRect(
      SkFrame.rect,
      ui.Paint()
        ..color = ui.Color.fromRGBO(
          40,
          24,
          40,
          skSat(
            0.18 * SkEase.sine(skSeg(u, d * 0.1, d * 0.4)) +
                0.4 * SkEase.sine(skSeg(u, d * 0.55, d)),
          ),
        ),
    );
    const cream = ui.Color(0xFFFFF6E8);
    const plum = ui.Color.fromRGBO(90, 40, 50, 0.85);
    SkText.hand(
      canvas,
      c.trip.title,
      _w * 0.5,
      _h * 0.45,
      70,
      SkEase.sine(skSeg(u, d * 0.12, d * 0.12 + 1.3)),
      color: cream,
      shadow: plum,
    );
    SkText.hand(
      canvas,
      c.trip.dates.toLowerCase(),
      _w * 0.5,
      _h * 0.51,
      30,
      SkEase.sine(skSeg(u, d * 0.3, d * 0.3 + 0.9)),
      color: cream,
      weight: 500,
      shadow: plum,
    );
    // The hand-off: the shared Storyni balloon mark rises into place, with
    // a soft glow behind it, and the brand line writes on beneath.
    final m = markAt(p);
    if (m > 0) {
      final k = markHeight / mark.size.height;
      final lift = c.reduced ? 0.0 : 18 * (1 - m);
      final cy = _h * markY + lift;
      SkDraw.glowAt(canvas, c.images, _w * 0.5, cy, 70, 0.35 * m, ry: 60);
      mark.paint(
        canvas,
        topLeft: ui.Offset(
          _w * 0.5 - mark.size.width / 2,
          cy - mark.size.height / 2,
        ),
        scale: k,
        rotationDeg: c.reduced ? 0 : math.sin(t * 1.3) * 2,
        opacity: m,
      );
    }
    SkText.hand(
      canvas,
      c.trip.brand,
      _w * 0.5,
      _h * brandY,
      26,
      SkEase.sine(skSeg(u, d * brandAt, d * brandAt + 0.9)),
      color: const ui.Color(0xFFFFF4E2),
      weight: 500,
    );
  }
}
