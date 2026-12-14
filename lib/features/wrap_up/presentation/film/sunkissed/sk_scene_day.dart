import 'dart:math' as math;
import 'dart:ui' as ui;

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

/// When an opener's title and its lines start writing, seconds into the
/// scene (#559; the server's `sunkissed.json` `openerAt`, which counts
/// each text's reading time from here).
const skOpenerAt = [0.35, 0.9, 1.45];

/// A page's only line starts here (#559, `soleLineAt`): nothing follows
/// it, so it may run to 56 characters; its title is written from 0.2 s,
/// quicker, so the two pens barely overlap.
const skSoleLineAt = 0.6;

/// A day page's chapter opener (#559): its day label, a title of its
/// notes and up to 2 lines, written on one after another under the
/// scene's camera. [x] is where the block sits ([align]); the label's,
/// title's and first line's baselines are [labelY], [titleY] and [linesY]
/// (fractions of the frame); each line wraps to at most 2 rows.
void skOpener(
  SkSceneContext c, {
  required double x,
  required ui.TextAlign align,
  required double labelY,
  required double titleY,
  required double linesY,
  required double maxWidth,
  required double titleSize,
  required double lineSize,
  ui.Color? shadow,
}) {
  final spec = c.spec;
  final u = c.u;
  SkText.hand(
    c.canvas,
    spec.label ?? 'Day ${spec.day}',
    x,
    _h * labelY,
    titleSize * 0.55,
    SkEase.sine(skSeg(u, 0.15, 0.75)),
    align: align,
    color: SkColors.ink.withValues(alpha: 0.8),
    shadow: shadow,
    maxWidth: maxWidth,
  );
  final title = spec.title;
  final sole = spec.lines.length == 1;
  if (title != null) {
    final at = sole ? 0.2 : skOpenerAt[0];
    final write = sole
        ? skClamp(title.length / 30, 0.3, 0.5)
        : skClamp(title.length / 14, 0.6, 1.4);
    SkText.hand(
      c.canvas,
      title,
      x,
      _h * titleY,
      titleSize,
      SkEase.sine(skSeg(u, at, at + write)),
      align: align,
      shadow: shadow,
      maxWidth: maxWidth,
    );
  }
  var y = _h * linesY;
  for (var k = 0; k < spec.lines.length && k < 2; k++) {
    final text = spec.lines[k];
    final at = sole ? skSoleLineAt : skOpenerAt[k + 1];
    final write = skClamp(text.length / 30, 0.8, 1.8);
    // A small gap between the lines: two notes never read as one.
    y +=
        SkText.lines(
          c.canvas,
          text,
          x,
          y,
          lineSize,
          skSeg(u, at, at + write),
          maxWidth: maxWidth,
          align: align,
          shadow: shadow,
        ) +
        lineSize * 0.3;
  }
}

/// The sky of a day page (spec §2, scene 3), from the mean hour of its
/// photos: under 9 sunrise, under 16 noon, under 19.5 golden, else dusk.
enum SkGrade {
  sunrise(
    top: ui.Color(0xFFC9BDE6),
    mid: ui.Color(0xFFFFD0C2),
    bottom: ui.Color(0xFFFFE2C4),
    alpha: 0.55,
    sunX: 0.22,
    sunY: 0.74,
    sunSlope: -0.04,
    sun: ui.Color(0xFFFFF0D8),
    glow: ui.Color.fromRGBO(255, 170, 150, 0.5),
    dark: 0,
  ),
  noon(
    top: ui.Color(0xFFA7CDEA),
    mid: ui.Color(0xFFE8F3F9),
    bottom: ui.Color(0xFFFFF7E6),
    alpha: 0.6,
    sunX: 0.52,
    sunY: 0.15,
    sunSlope: -0.01,
    sun: ui.Color(0xFFFFFFFF),
    glow: ui.Color.fromRGBO(255, 255, 240, 0.45),
    dark: 0,
  ),
  golden(
    top: ui.Color(0xFFF0BD86),
    mid: ui.Color(0xFFF7C27A),
    bottom: ui.Color(0xFFF2A24C),
    alpha: 0.55,
    sunX: 0.74,
    sunY: 0.55,
    sunSlope: 0.03,
    sun: ui.Color(0xFFFFF1C8),
    glow: ui.Color.fromRGBO(255, 190, 90, 0.55),
    dark: 0,
  ),
  dusk(
    top: ui.Color(0xFF4F4F86),
    mid: ui.Color(0xFFD88A8C),
    bottom: ui.Color(0xFFC55A45),
    alpha: 0.72,
    sunX: 0.76,
    sunY: 0.79,
    sunSlope: 0.035,
    sun: ui.Color(0xFFFFD6A0),
    glow: ui.Color.fromRGBO(255, 130, 90, 0.5),
    dark: 0.12,
  );

  const SkGrade({
    required this.top,
    required this.mid,
    required this.bottom,
    required this.alpha,
    required this.sunX,
    required this.sunY,
    required this.sunSlope,
    required this.sun,
    required this.glow,
    required this.dark,
  });

  final ui.Color top;
  final ui.Color mid;
  final ui.Color bottom;
  final double alpha;
  final double sunX;
  final double sunY;
  final double sunSlope;
  final ui.Color sun;
  final ui.Color glow;
  final double dark;

  /// The grade of a scene whose photos were taken at [hours] (local hour,
  /// 0–24). No hours: noon.
  static SkGrade ofHours(Iterable<double> hours) {
    final hs = hours.toList();
    final h = hs.isEmpty ? 13.0 : hs.reduce((a, b) => a + b) / hs.length;
    return h < 9
        ? sunrise
        : h < 16
        ? noon
        : h < 19.5
        ? golden
        : dusk;
  }
}

/// 3 · Day page, one place (spec §2, plate 03, 6 / 7 / 9 beats, 1–3
/// photos): a sky graded to the hour, the sun on its arc, clouds drifting,
/// prints rising on warm air.
class SkDayScene extends SkSceneDef {
  const SkDayScene();

  static const _pos = [
    [(0.5, 0.53)],
    [(0.34, 0.48), (0.66, 0.62)],
    [(0.27, 0.43), (0.54, 0.55), (0.77, 0.67)],
  ];
  // A chapter opener's page (#559): the prints sit lower, under the
  // words (y 0.12–0.37), and three are a little smaller.
  static const _openPos = [
    [(0.5, 0.6)],
    [(0.34, 0.55), (0.66, 0.7)],
    [(0.27, 0.53), (0.53, 0.63), (0.76, 0.73)],
  ];
  static const _rot = [-0.1, 0.07, -0.05];

  /// Print k's centre (fractions of the frame) among [n] prints; lower
  /// on a page that [opens] a chapter.
  static (double, double) pos(int n, int k, {bool opens = false}) {
    final row = (opens ? _openPos : _pos)[(n.clamp(1, 3)) - 1];
    return k < row.length ? row[k] : (0.5, 0.5);
  }

  static double printWidth(int n, {bool opens = false}) =>
      _w * (n == 1 ? 0.44 : (opens && n >= 3 ? 0.3 : 0.34));

  /// The grade of [spec] (its photos' mean hour).
  static SkGrade gradeOf(SkSceneSpec spec) =>
      SkGrade.ofHours([for (final p in spec.photos) p.hour ?? 13]);

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final p = skSat(u / spec.dur);
    return SkCamera(s: 1.02 + p * 0.06, cy: 0.52 - p * 0.04).clamped;
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) {
    final c = cam(spec, u);
    final n = spec.photos.length;
    final q = pos(n, k, opens: spec.opens);
    final sp = c.toScreen(q.$1 * _w, q.$2 * _h);
    return SkSlot(
      sp.dx,
      sp.dy,
      printWidth(n, opens: spec.opens) * c.s,
      _rot[k.clamp(0, 2)],
    );
  }

  @override
  void draw(SkSceneContext c) {
    final canvas = c.canvas;
    final u = c.u;
    final t = c.t;
    final d = c.d;
    final cam = this.cam(c.spec, u);
    final g = gradeOf(c.spec);
    canvas.save();
    canvas.transform(cam.matrix());
    SkDraw.plate(canvas, c.images.plate(SkPlate.p03));

    // The grade: a multiply gradient over everything, a dim at dusk.
    const big = ui.Rect.fromLTWH(-_w, -_h, _w * 3, _h * 3);
    canvas.drawRect(
      big,
      ui.Paint()
        ..blendMode = ui.BlendMode.multiply
        ..shader = ui.Gradient.linear(
          ui.Offset.zero,
          const ui.Offset(0, _h),
          [
            g.top.withValues(alpha: g.alpha),
            g.mid.withValues(alpha: g.alpha),
            g.bottom.withValues(alpha: g.alpha),
          ],
          const [0, 0.6, 1],
          ui.TileMode.clamp,
        ),
    );
    if (g.dark > 0) {
      canvas.drawRect(
        big,
        ui.Paint()..color = ui.Color.fromRGBO(30, 20, 50, g.dark),
      );
    }

    // The sun travels along an arc segment, clipped at the horizon.
    final p = skSat(u / d);
    final sx = (g.sunX + (p - 0.5) * 0.12) * _w;
    final sy =
        (g.sunY - math.sin(p * math.pi) * 0.015 + (p - 0.5) * g.sunSlope) * _h;
    const r = _w * 0.36;
    canvas.drawRect(
      ui.Rect.fromLTWH(sx - r, sy - r, r * 2, r * 2),
      ui.Paint()
        ..blendMode = ui.BlendMode.screen
        ..shader = ui.Gradient.radial(
          ui.Offset(sx, sy),
          r,
          [
            g.glow.withValues(alpha: g.glow.a * 0.9),
            const ui.Color.fromRGBO(255, 200, 150, 0),
          ],
        ),
    );
    canvas.save();
    canvas.clipRect(const ui.Rect.fromLTRB(-_w, -_h, _w * 2, _h * 0.82));
    canvas.drawCircle(
      ui.Offset(sx, sy),
      _w * 0.055,
      ui.Paint()
        ..color = g.sun
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 15),
    );
    canvas.drawCircle(ui.Offset(sx, sy), _w * 0.055, ui.Paint()..color = g.sun);
    canvas.restore();

    // Clouds drift.
    final cloud = c.images.sprite(SkSprite.cloud);
    if (cloud != null) {
      for (var i = 0; i < 4; i++) {
        final x =
            ((skH2(i, 21) * 1.4 + t * (0.012 + i * 0.004)) % 1.6 - 0.3) * _w;
        final y = _h * (0.08 + skH2(i, 22) * 0.45);
        canvas.drawImageRect(
          cloud,
          ui.Rect.fromLTWH(
            0,
            0,
            cloud.width.toDouble(),
            cloud.height.toDouble(),
          ),
          ui.Rect.fromLTWH(x, y, 300 * (0.7 + skH2(i, 23) * 0.5), 120 * 0.8),
          ui.Paint()
            ..color = ui.Color.fromRGBO(
              0,
              0,
              0,
              skSat(0.5 + 0.2 * math.sin(t * 0.3 + i)),
            )
            ..filterQuality = ui.FilterQuality.medium,
        );
      }
    }
    c.balloon(SkBalloonScene.day);

    final opens = c.spec.opens;
    if (opens) {
      // A chapter opener (#559): the day, a title of its notes, lines.
      skOpener(
        c,
        x: _w * 0.5,
        align: ui.TextAlign.center,
        labelY: 0.125,
        titleY: 0.2,
        linesY: 0.27,
        maxWidth: _w * 0.74,
        titleSize: 54,
        lineSize: 27,
        shadow: const ui.Color.fromRGBO(255, 240, 220, 0.9),
      );
    } else {
      // Its place: the first photo that wasn't carried in (#557, a short
      // label, never the caption the scene before just showed).
      final fresh = c.spec.photos.where((x) => x.id != c.spec.carryIn);
      final place = fresh.isNotEmpty
          ? skPlaceLabel(fresh.first)
          : c.spec.photos.isEmpty
          ? null
          : skPlaceLabel(c.spec.photos.first, carried: true);
      final day = c.spec.label ?? 'Day ${c.spec.day}';
      SkText.hand(
        canvas,
        place == null ? day : '$day · $place',
        _w * 0.5,
        _h * 0.2,
        54,
        SkEase.sine(skSeg(u, 0.2, 1.7)),
        shadow: const ui.Color.fromRGBO(255, 240, 220, 0.9),
      );
    }

    // Prints rise on warm air. A print carried in (#557) arrives settled:
    // no rise, drawn from the moment its flight lands (the end of the
    // transition window) at the pose it landed on, its drift easing in
    // over a second so nothing jumps; its caption is the place the flight
    // wrote, never the scene before's caption again.
    final n = c.spec.photos.length;
    for (var k = 0; k < n; k++) {
      final photo = c.spec.photos[k];
      if (c.hide == photo.id) continue;
      final carried = photo.id == c.spec.carryIn;
      final q = pos(n, k, opens: opens);
      final t0 = d * 0.18 + k * 0.45;
      final a = carried ? 1.0 : SkEase.out(skSeg(u, t0, t0 + 1.9));
      if (a <= 0) continue;
      final drift = carried ? skCarryDrift(u) : 1.0;
      final x = q.$1 * _w + math.sin(u * 0.8 + k) * 4 * drift;
      final y =
          skLerp(_h * 1.08, q.$2 * _h, a) +
          math.sin(u * 1.1 + k * 2) * 4 * drift;
      SkPrint.draw(
        canvas,
        c.print(photo),
        x,
        y,
        printWidth(n, opens: opens),
        _rot[k.clamp(0, 2)] +
            (1 - a) * 0.4 * (k.isOdd ? 1 : -1) +
            math.sin(u * 0.9 + k) * 0.015 * drift,
        style: SkPrintStyle(
          caption: carried ? photo.place : photo.caption,
          capP: carried ? 1 : skSeg(u, t0 + 1.4, t0 + 2.2),
          scale: 1 + 0.015 * math.sin(u * 1.3 + k) * drift,
        ),
      );
    }
    c.noteLine(_w * 0.5, _h * 0.855, from: d * 0.22 + 0.6);
    canvas.restore();
  }
}

/// 4 · Day page, two or more places (spec §2, plate 04, 8 / 10 / 12 beats,
/// 2–4 photos, one per stop): an airmail envelope with a dotted route, a
/// paper plane and a print sliding half out of a pocket at each stop.
class SkRouteScene extends SkSceneDef {
  const SkRouteScene();

  static const _stops = <int, List<(double, double)>>{
    2: [(0.30, 0.42), (0.68, 0.66)],
    3: [(0.28, 0.38), (0.70, 0.52), (0.34, 0.70)],
    4: [(0.26, 0.36), (0.72, 0.44), (0.30, 0.60), (0.72, 0.74)],
  };

  // A chapter opener's envelope (#559): the stops sit lower, so the
  // words (y 0.10–0.31) end above the first print.
  static const _openStops = <int, List<(double, double)>>{
    2: [(0.30, 0.52), (0.68, 0.74)],
    3: [(0.28, 0.51), (0.70, 0.63), (0.34, 0.77)],
    4: [(0.26, 0.49), (0.72, 0.58), (0.30, 0.715), (0.72, 0.81)],
  };

  /// Stop k's centre (fractions of the frame) among [n] stops; lower on
  /// an envelope that [opens] a chapter.
  static (double, double) pos(int n, int k, {bool opens = false}) {
    final row = (opens ? _openStops : _stops)[n.clamp(2, 4)]!;
    return k < row.length ? row[k] : (0.5, 0.5);
  }

  /// When the plane reaches stop [k] (seconds into the scene).
  static double arrival(SkSceneSpec spec, int k) {
    final n = spec.photos.length;
    final d = spec.dur;
    return d * 0.12 + k * (d * 0.68 / math.max(1, n - 1));
  }

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final p = skSat(u / spec.dur);
    // An opener's words stay in view (#559): a wider frame and a shorter
    // pan down, so the words at the top and the last stop both stay in.
    final opens = spec.opens;
    return SkCamera(
      s: opens ? 1.04 + p * 0.04 : 1.08 + p * 0.05,
      cx: 0.5 + math.sin(u * 0.4) * 0.02,
      cy: opens
          ? skLerp(0.44, 0.48, (SkEase.sine(p) + p) / 2)
          : skLerp(0.44, 0.58, (SkEase.sine(p) + p) / 2),
    ).clamped;
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) {
    final c = cam(spec, u);
    final q = pos(spec.photos.length, k, opens: spec.opens);
    final sp = c.toScreen(q.$1 * _w, (q.$2 - 0.09) * _h);
    return SkSlot(sp.dx, sp.dy, _w * 0.25 * c.s, 0.08 * (k.isOdd ? -1 : 1));
  }

  static ui.Offset _quad(List<ui.Offset> s, double t) => ui.Offset(
    (1 - t) * (1 - t) * s[0].dx + 2 * (1 - t) * t * s[1].dx + t * t * s[2].dx,
    (1 - t) * (1 - t) * s[0].dy + 2 * (1 - t) * t * s[1].dy + t * t * s[2].dy,
  );

  @override
  void draw(SkSceneContext c) {
    final canvas = c.canvas;
    final u = c.u;
    final t = c.t;
    final n = c.spec.photos.length;
    final cam = this.cam(c.spec, u);
    canvas.save();
    canvas.transform(cam.matrix());
    SkDraw.plate(canvas, c.images.plate(SkPlate.p04));
    SkDraw.leafShadow(canvas, c.images, t, 0.95, 0.12, 1.4, 0.16, 5);
    SkDraw.leafShadow(canvas, c.images, t, 0.05, 0.85, 1.4, 0.16, 6);
    c.balloon(SkBalloonScene.route);

    // The airmail border scrolls (10 px/s).
    final off = (t * 10) % 40;
    const bw = 13.0;
    canvas.save();
    canvas.clipPath(
      ui.Path()
        ..fillType = ui.PathFillType.evenOdd
        ..addRect(const ui.Rect.fromLTWH(0, 0, _w, _h))
        ..addRect(const ui.Rect.fromLTWH(bw, bw, _w - bw * 2, _h - bw * 2)),
    );
    final band = ui.Paint();
    for (var i = -2; i < 60; i++) {
      band.color = (i.isOdd ? SkColors.turquoise : SkColors.coral).withValues(
        alpha: 0.85,
      );
      final y = i * 40 + off - 40;
      canvas.drawPath(
        ui.Path()
          ..moveTo(0, y)
          ..lineTo(_w + 40, y - 30)
          ..lineTo(_w + 40, y - 14)
          ..lineTo(0, y + 16)
          ..close(),
        band,
      );
    }
    canvas.restore();

    final opens = c.spec.opens;
    if (opens) {
      // A chapter opener (#559), under the day label at x 0.14, ending
      // above the first stop.
      skOpener(
        c,
        x: _w * 0.14,
        align: ui.TextAlign.left,
        labelY: 0.105,
        titleY: 0.165,
        linesY: 0.215,
        maxWidth: _w * 0.72,
        titleSize: 46,
        lineSize: 26,
      );
    } else {
      SkText.hand(
        canvas,
        c.spec.label ?? 'Day ${c.spec.day}',
        _w * 0.14,
        _h * 0.23,
        52,
        SkEase.sine(skSeg(u, 0.1, 1.0)),
        align: ui.TextAlign.left,
      );
    }

    // The route: dotted quadratic segments, drawn on behind the plane.
    final pts = [
      for (var k = 0; k < n; k++)
        ui.Offset(
          pos(n, k, opens: opens).$1 * _w,
          pos(n, k, opens: opens).$2 * _h,
        ),
    ];
    final segs = <List<ui.Offset>>[];
    for (var k = 1; k < pts.length; k++) {
      final a = pts[k - 1];
      final b = pts[k];
      segs.add([
        a,
        ui.Offset(
          (a.dx + b.dx) / 2 + (k.isOdd ? 50 : -50),
          (a.dy + b.dy) / 2 - 30,
        ),
        b,
      ]);
    }
    (ui.Offset, double)? plane;
    final dots = ui.Paint()
      ..color = SkColors.ink.withValues(alpha: 0.65)
      ..isAntiAlias = true;
    for (var k = 0; k < segs.length; k++) {
      final p = SkEase.io(
        skSeg(u, arrival(c.spec, k) + 0.5, arrival(c.spec, k + 1)),
      );
      for (var s = 0.0; s <= p; s += 0.035) {
        canvas.drawCircle(_quad(segs[k], s), 1.8, dots);
      }
      if (p > 0 && p < 1) {
        final q = _quad(segs[k], p);
        final q2 = _quad(segs[k], math.min(1, p + 0.02));
        plane = (q, math.atan2(q2.dy - q.dy, q2.dx - q.dx));
      }
    }
    if (plane == null && pts.isNotEmpty) {
      final k0 = skSeg(u, 0, arrival(c.spec, 0) + 0.5);
      final last = u > arrival(c.spec, n - 1);
      final pp = last ? pts[n - 1] : pts[0];
      final over = u - arrival(c.spec, n - 1);
      plane = last
          ? (ui.Offset(pp.dx + over * 60, pp.dy - over * 70 - 20), -0.85)
          : (
              ui.Offset(
                skLerp(-40, pp.dx, SkEase.out(k0)),
                skLerp(pp.dy + 80, pp.dy, SkEase.out(k0)) - 20,
              ),
              -0.3,
            );
    }

    // Stops: a pocket slit, the print sliding half out, the place name.
    for (var k = 0; k < n; k++) {
      final photo = c.spec.photos[k];
      final q = pts[k];
      final ta = arrival(c.spec, k);
      final sl = photo.id == c.spec.carryIn
          ? 1.0
          : SkEase.back(skSeg(u, ta + 0.35, ta + 1.05));
      canvas.drawCircle(
        ui.Offset(q.dx, q.dy + 14),
        5 * skSat((u - ta) * 3),
        ui.Paint()..color = SkColors.coral,
      );
      if (c.hide != photo.id && sl > 0) {
        canvas.save();
        canvas.clipRect(
          ui.Rect.fromLTWH(
            q.dx - _w * 0.25,
            q.dy - _h * 0.4,
            _w * 0.5,
            _h * 0.4,
          ),
        );
        SkPrint.draw(
          canvas,
          c.print(photo),
          q.dx + math.sin(u + k) * 1.5,
          q.dy + skLerp(_h * 0.12, -_h * 0.09, sl),
          _w * 0.25,
          0.08 * (k.isOdd ? -1 : 1) * skSat(sl),
          style: const SkPrintStyle(shadow: 8),
        );
        canvas.restore();
      }
      final half = _w * 0.15 * skSat((u - ta + 0.3) * 3);
      canvas.drawLine(
        ui.Offset(q.dx - half, q.dy),
        ui.Offset(q.dx + half, q.dy),
        ui.Paint()
          ..color = const ui.Color.fromRGBO(90, 60, 40, 0.55)
          ..strokeWidth = 2,
      );
      // A place name (#557: never the long caption), on the side of the
      // stop away from the nearer edge; SkText keeps it in the safe area.
      final place = skPlaceLabel(
        photo,
        carried: photo.id == c.spec.carryIn,
      );
      if (place != null) {
        final leftHalf = q.dx < _w * 0.5;
        SkText.hand(
          canvas,
          place,
          leftHalf ? q.dx - 24 : q.dx + 24,
          q.dy + 40,
          26,
          skSeg(u, ta + 0.4, ta + 1.3),
          align: leftHalf ? ui.TextAlign.left : ui.TextAlign.right,
          maxWidth: _w * 0.42,
        );
      }
    }

    c.noteLine(_w * 0.5, _h * 0.87, from: arrival(c.spec, 0) + 1.2);
    if (plane != null) {
      canvas.save();
      canvas.translate(plane.$1.dx, plane.$1.dy);
      canvas.rotate(plane.$2);
      final dart = ui.Path()
        ..moveTo(18, 0)
        ..lineTo(-14, -11)
        ..lineTo(-8, 0)
        ..lineTo(-14, 11)
        ..close();
      canvas.drawPath(
        dart.shift(const ui.Offset(0, 6)),
        ui.Paint()
          ..color = const ui.Color.fromRGBO(80, 50, 30, 0.35)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 3),
      );
      canvas.drawPath(dart, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
      canvas.drawPath(
        ui.Path()
          ..moveTo(18, 0)
          ..lineTo(-8, 0)
          ..lineTo(-14, 11)
          ..close(),
        ui.Paint()..color = const ui.Color(0xFFE6DCCB),
      );
      canvas.restore();
    }
    canvas.restore();
  }
}
