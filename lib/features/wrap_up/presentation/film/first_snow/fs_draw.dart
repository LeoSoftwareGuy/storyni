import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui';

import '../field_notes/fn_ctx.dart';
import 'fs_images.dart';
import 'fs_random.dart';
import 'fs_text.dart';
import 'fs_tokens.dart';

typedef FsCtx = FnCtx;
typedef FsShadow = FnShadow;

/// The engine's easing and timing helpers (`E`, `seg`, `clamp`, `lerp`).
abstract final class FsEase {
  static double clamp(double x, [double a = 0, double b = 1]) =>
      x < a ? a : (x > b ? b : x);

  static double lerp(double a, double b, double t) => a + (b - a) * t;

  /// 0 before [a], 1 after [b], linear between.
  static double seg(double t, double a, double b) => clamp((t - a) / (b - a));

  static double out(double t) => 1 - math.pow(1 - t, 3).toDouble();

  static double inCubic(double t) => t * t * t;

  static double inOut(double t) =>
      t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3).toDouble() / 2;

  static double sine(double t) => -(math.cos(math.pi * t) - 1) / 2;

  /// Back ease-out (overshoot 1.5).
  static double back(double t) {
    const c1 = 1.5;
    const c3 = c1 + 1;
    return 1 + c3 * math.pow(t - 1, 3) + c1 * math.pow(t - 1, 2);
  }

  /// The reading-time rule: 0.8 s + 1 s per 12 characters.
  static double readSec(String? s) =>
      s == null || s.isEmpty ? 0 : 0.8 + s.runes.length / 12;
}

/// A quad slot's centre, angle and size (the engine's `quad`).
class FsQuad {
  FsQuad(this.pts)
    : cx = (pts[0].dx + pts[1].dx + pts[2].dx + pts[3].dx) / 4,
      cy = (pts[0].dy + pts[1].dy + pts[2].dy + pts[3].dy) / 4,
      a = math.atan2(pts[1].dy - pts[0].dy, pts[1].dx - pts[0].dx),
      w = (pts[1] - pts[0]).distance,
      h = (pts[3] - pts[0]).distance;

  factory FsQuad.of(List<FsPoint> q) => FsQuad(FsFrame.quad(q));

  final List<Offset> pts;
  final double cx;
  final double cy;
  final double a;
  final double w;
  final double h;

  /// The engine's `polyClip`: the quad grown [grow] px outwards.
  Path path([double grow = 0]) {
    final p = Path();
    for (final (i, q) in pts.indexed) {
      final x = q.dx + (q.dx - cx).sign * grow;
      final y = q.dy + (q.dy - cy).sign * grow;
      i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    return p..close();
  }
}

/// A pre-defined ice crack (spec §5 "Ice cracks"): 11 radial polylines of
/// 15 points from the impact, 2 rings, and the 33 shards between them.
class FsCracks {
  /// The engine's `crackSet(seed, cx, cy, R)`, cached by seed.
  factory FsCracks.of(String seed, double cx, double cy, double r) =>
      _cache['$seed:$cx:$cy:$r'] ??= _make(seed, cx, cy, r);
  FsCracks._(this.rays, this.shards, this.rings, this.cx, this.cy);

  static final _cache = <String, FsCracks>{};

  static FsCracks _make(String seed, double cx, double cy, double big) {
    final r = fsRng('crack:$seed');
    const n = 11;
    const ringAt = [0.0, 0.16, 0.42, 1.0];
    final rays = <List<Offset>>[];
    for (var i = 0; i < n; i++) {
      final a = (i + r.next() * 0.6) / n * math.pi * 2;
      final pts = <Offset>[];
      var ang = a;
      for (var j = 0; j <= 14; j++) {
        final d = j / 14 * big * 1.5;
        ang += (r.next() - 0.5) * 0.18;
        pts.add(Offset(cx + math.cos(ang) * d, cy + math.sin(ang) * d));
      }
      rays.add(pts);
    }
    Offset at(List<Offset> ray, double f) =>
        ray[(FsEase.clamp(f / 1.5) * 14).round()];
    final shards = <FsShard>[];
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < ringAt.length - 1; j++) {
        final a = rays[i];
        final b = rays[(i + 1) % n];
        shards.add(
          FsShard(
            [
              at(a, ringAt[j]),
              at(a, ringAt[j + 1]),
              at(b, ringAt[j + 1]),
              at(b, ringAt[j]),
            ],
            j,
            (r.next() - 0.5) * 2,
            (r.next() - 0.5) * 2,
          ),
        );
      }
    }
    final rings = [
      for (var j = 1; j < 3; j++)
        [for (var i = 0; i <= n; i++) at(rays[i % n], ringAt[j])],
    ];
    return FsCracks._(rays, shards, rings, cx, cy);
  }

  final List<List<Offset>> rays;
  final List<FsShard> shards;
  final List<List<Offset>> rings;
  final double cx;
  final double cy;

  /// The engine's `polyLen`: the drawn prefix of [pl] at [p].
  static List<Offset> prefix(List<Offset> pl, double p) {
    final n = math.max(1, (p * (pl.length - 1)).floor());
    return pl.sublist(0, math.min(pl.length, n + 1));
  }
}

class FsShard {
  const FsShard(this.poly, this.ring, this.vx, this.vr);

  final List<Offset> poly;
  final int ring;
  final double vx;
  final double vr;
}

/// First Snow's shared drawing (#508): the engine's helpers over the
/// decoded images and the film's text. Every one is a pure function of its
/// arguments and time; randomness is seeded.
class FsKit {
  FsKit(this.images, this.text);

  final FsImageSource images;
  final FsText text;

  static const double w = FsFrame.width;
  static const double h = FsFrame.height;

  /// A vertical gradient over the frame.
  void gradV(
    FsCtx ctx,
    double y0,
    double y1,
    List<(double, Color)> stops, [
    Rect? r,
  ]) {
    if (ctx.alpha <= 0) return;
    ctx.canvas.drawRect(
      r ?? FsFrame.rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, y0),
          Offset(0, y1),
          [for (final s in stops) ctx.tint(s.$2)],
          [for (final s in stops) s.$1],
        ),
    );
  }

  /// The engine's `cover`: [im] covering the box, zoomed, focused at
  /// ([fx], [fy]); a missing photo is a cold grey.
  void cover(
    FsCtx ctx,
    ui.Image? im,
    double x,
    double y,
    double bw,
    double bh, {
    double zoom = 1,
    double fx = 0.5,
    double fy = 0.45,
  }) {
    if (im == null) {
      ctx.fillRect(Rect.fromLTWH(x, y, bw, bh), const Color(0xFF9FB3C8));
      return;
    }
    final iw = im.width.toDouble();
    final ih = im.height.toDouble();
    final s = math.max(bw / iw, bh / ih) * zoom;
    final sw = bw / s;
    final sh = bh / s;
    ctx.drawImageRect(
      im,
      Rect.fromLTWH(
        FsEase.clamp((iw - sw) * fx, 0, math.max(0, iw - sw)),
        FsEase.clamp((ih - sh) * fy, 0, math.max(0, ih - sh)),
        sw,
        sh,
      ),
      Rect.fromLTWH(x, y, bw, bh),
    );
  }

  double aspectOf(ui.Image? im) => im == null ? 1 : im.width / im.height;

  /// A plate over the whole frame; a missing one is the film's navy.
  void plate(FsCtx ctx, FsPlate p) {
    final im = images.plate(p);
    if (im == null) {
      ctx.fillRect(FsFrame.rect, FsColors.navy2);
      return;
    }
    ctx.drawImageRect(
      im,
      Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
      FsFrame.rect,
    );
  }

  void texture(FsCtx ctx, FsTexture t, Rect dst) {
    final im = images.texture(t);
    if (im == null) return;
    ctx.drawImageRect(
      im,
      Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
      dst,
    );
  }

  /// The engine's `snowSurface`: fresh snow seen from above — a cool
  /// gradient with soft seeded hollows and highlights — where its plate
  /// (`snow_fresh_topdown`) isn't drawn. The film's grain adds the noise.
  void snowSurface(FsCtx ctx, String variant, int seed) {
    final blue = variant == 'blue';
    gradV(ctx, 0, h, [
      (0, blue ? const Color(0xFF9FB4D6) : const Color(0xFFF3F7FB)),
      (1, blue ? const Color(0xFF7E97C0) : const Color(0xFFDDE7F1)),
    ], FsFrame.rect);
    if (ctx.alpha <= 0) return;
    final r = fsRng('snow$seed$variant');
    // The engine draws at 540 × 960: twice that here.
    for (var i = 0; i < 40; i++) {
      final cx = r.next() * w;
      final cy = r.next() * h;
      final rad = (40 + r.next() * 160) * 2;
      final dark = r.next() < 0.5;
      ctx.canvas.drawCircle(
        Offset(cx, cy),
        rad,
        Paint()
          ..shader = ui.Gradient.radial(Offset(cx, cy), rad, [
            ctx.tint(
              dark
                  ? const Color.fromRGBO(60, 90, 140, 0.07)
                  : const Color.fromRGBO(255, 255, 255, 0.18),
            ),
            ctx.tint(const Color(0x00000000)),
          ]),
      );
    }
  }

  /// The engine's push-in about ([cx], [cy]) by [k].
  void push(FsCtx ctx, double k, {double cx = w / 2, double cy = h / 2}) {
    ctx.translate(cx, cy);
    ctx.scale(k);
    ctx.translate(-cx, -cy);
  }

  // ------------------------------------------------------------ snowfall

  /// The engine's `snowfall`: three depth layers of the dot sprite and
  /// optional big crystals, a pure function of [t]. At density 1 it draws
  /// 175 flakes (spec: ≤ 180; the finale's 1.4 → 245, ≤ 250).
  void snowfall(
    FsCtx ctx,
    double t, {
    String seed = 'sf',
    double density = 1,
    double wind = 14,
    double speed = 1,
    double alpha = 1,
    bool bokeh = true,
    int crystals = 0,
  }) {
    final dot = images.texture(FsTexture.dot);
    if (dot == null || ctx.alpha <= 0) return;
    const layers = [
      (n: 110, r0: 2.0, r1: 4.0, v0: 55.0, v1: 80.0, a: 0.85),
      (n: 55, r0: 5.0, r1: 9.0, v0: 95.0, v1: 140.0, a: 0.8),
      (n: 10, r0: 26.0, r1: 46.0, v0: 190.0, v1: 260.0, a: 0.35),
    ];
    for (final (li, l) in layers.indexed) {
      if (li == 2 && !bokeh) continue;
      final n = (l.n * density).round();
      if (n <= 0) continue;
      final xf = <RSTransform>[];
      final rects = <Rect>[];
      final colors = <Color>[];
      for (var i = 0; i < n; i++) {
        final r = FsEase.lerp(l.r0, l.r1, fsRnd([seed, li, i, 'r']));
        final v = FsEase.lerp(l.v0, l.v1, fsRnd([seed, li, i, 'v'])) * speed;
        final y =
            ((fsRnd([seed, li, i, 'y']) * (h + 200) + v * t) % (h + 200)) - 100;
        final x =
            (((fsRnd([seed, li, i, 'x']) * (w + 200) +
                            wind * (li + 1) * 0.6 * t +
                            math.sin(
                                  t * (0.6 + fsRnd([seed, li, i, 'w'])) + i,
                                ) *
                                18 *
                                (li + 1)) %
                        (w + 200)) +
                    w +
                    200) %
                (w + 200) -
            100;
        final a =
            l.a * alpha * (0.6 + 0.4 * fsRnd([seed, li, i, 'a'])) * ctx.alpha;
        xf.add(
          RSTransform.fromComponents(
            rotation: 0,
            scale: r * 2 / dot.width,
            anchorX: dot.width / 2,
            anchorY: dot.height / 2,
            translateX: x,
            translateY: y,
          ),
        );
        rects.add(
          Rect.fromLTWH(0, 0, dot.width.toDouble(), dot.height.toDouble()),
        );
        colors.add(Color.fromRGBO(255, 255, 255, a.clamp(0, 1)));
      }
      ctx.canvas.drawAtlas(
        dot,
        xf,
        rects,
        colors,
        BlendMode.modulate,
        null,
        Paint()..filterQuality = FilterQuality.low,
      );
    }
    final flake = images.texture(FsTexture.flake);
    if (crystals <= 0 || flake == null) return;
    for (var i = 0; i < crystals; i++) {
      final s = 110 + fsRnd([seed, 'c', i]) * 120;
      final v = (40 + fsRnd([seed, 'cv', i]) * 40) * speed;
      final y =
          ((fsRnd([seed, 'cy', i]) * (h + 400) + v * t) % (h + 400)) - 200;
      final x = fsRnd([seed, 'cx', i]) * w + math.sin(t * 0.4 + i) * 30;
      ctx.scoped(() {
        ctx.fade(0.38 * alpha);
        ctx.translate(x, y);
        ctx.rotate(t * 0.15 * (i.isOdd ? 1 : -1) + i);
        ctx.drawImageRect(
          flake,
          Rect.fromLTWH(0, 0, flake.width.toDouble(), flake.height.toDouble()),
          Rect.fromLTWH(-s / 2, -s / 2, s, s),
        );
      });
    }
  }

  /// The engine's `sparkle`: four-point glints that wink on their own
  /// periods.
  void sparkle(
    FsCtx ctx,
    double t,
    String seed, {
    int n = 60,
    Rect area = FsFrame.rect,
    Color color = const Color(0xFFFFFFFF),
  }) {
    for (var i = 0; i < n; i++) {
      final ph = fsRnd([seed, i, 'p']) * 6.28;
      final sp = 1.5 + fsRnd([seed, i, 's']) * 2.5;
      final a = math.pow(math.max(0, math.sin(t * sp + ph)), 12).toDouble();
      if (a < 0.05) continue;
      final x = area.left + fsRnd([seed, i, 'x']) * area.width;
      final y = area.top + fsRnd([seed, i, 'y']) * area.height;
      final s = 2 + fsRnd([seed, i, 'r']) * 5;
      final c = color.withValues(alpha: a);
      ctx.fillPath(
        Path()
          ..moveTo(x - s, y)
          ..lineTo(x, y - s * 0.25)
          ..lineTo(x + s, y)
          ..lineTo(x, y + s * 0.25)
          ..close(),
        c,
      );
      ctx.fillPath(
        Path()
          ..moveTo(x, y - s)
          ..lineTo(x + s * 0.25, y)
          ..lineTo(x, y + s)
          ..lineTo(x - s * 0.25, y)
          ..close(),
        c,
      );
    }
  }

  /// The dot sprite at ([x], [y]), [r] its radius.
  void dot(FsCtx ctx, double x, double y, double r) {
    final im = images.texture(FsTexture.dot);
    if (im == null) return;
    ctx.drawImageRect(
      im,
      Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
      Rect.fromLTWH(x - r, y - r, r * 2, r * 2),
    );
  }

  /// A six-armed ice crystal, stroked.
  void crystal(FsCtx ctx, double cx, double cy, double r, double lw) {
    final p = Path();
    for (var k = 0; k < 6; k++) {
      final a = k * math.pi / 3;
      p
        ..moveTo(cx, cy)
        ..lineTo(cx + math.cos(a) * r, cy + math.sin(a) * r);
      for (final f in const [0.45, 0.7]) {
        final bx = cx + math.cos(a) * r * f;
        final by = cy + math.sin(a) * r * f;
        final l = r * (f == 0.45 ? 0.32 : 0.22);
        for (final s in const [-1, 1]) {
          p
            ..moveTo(bx, by)
            ..lineTo(
              bx + math.cos(a + s * 0.8) * l,
              by + math.sin(a + s * 0.8) * l,
            );
        }
      }
    }
    ctx.strokePath(p, const Color(0xFFFFFFFF), lw, cap: StrokeCap.round);
  }

  // ------------------------------------------------------------- balloon

  /// The envelope's outline at radius [s] (a thin outline on light plates).
  static Path balloonOutline(double s) => _balloonPath(s);

  static Path _balloonPath(double s) {
    final m = Matrix4Lite.scale(s);
    return (Path()
          ..moveTo(0, -1.05)
          ..cubicTo(0.62, -1.05, 0.9, -0.68, 0.86, -0.3)
          ..cubicTo(0.82, 0.04, 0.42, 0.34, 0.2, 0.6)
          ..lineTo(-0.2, 0.6)
          ..cubicTo(-0.42, 0.34, -0.82, 0.04, -0.86, -0.3)
          ..cubicTo(-0.9, -0.68, -0.62, -1.05, 0, -1.05)
          ..close())
        .transform(m);
  }

  static Path _balloonLines(double s) {
    final p = Path();
    for (final k in const [-0.66, -0.33, 0.0, 0.33, 0.66]) {
      p
        ..moveTo(0, -1.05)
        ..cubicTo(k * 1.25, -1.0, k * 1.45, -0.25, k * 0.3, 0.6);
    }
    p
      ..moveTo(-0.2, 0.6)
      ..lineTo(-0.15, 0.82)
      ..moveTo(0.2, 0.6)
      ..lineTo(0.15, 0.82)
      ..moveTo(-0.07, 0.6)
      ..lineTo(-0.06, 0.82)
      ..moveTo(0.07, 0.6)
      ..lineTo(0.06, 0.82);
    return p.transform(Matrix4Lite.scale(s));
  }

  static Path _rr(double x, double y, double rw, double rh, double r) => Path()
    ..addRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, rw, rh), Radius.circular(r)),
    );

  /// The engine's `flame`: a flickering amber flame with its glow.
  void flame(
    FsCtx ctx,
    double x,
    double y,
    double s,
    double t, [
    double glow = 1,
  ]) {
    final f = 1 + 0.08 * math.sin(t * 13) + 0.05 * math.sin(t * 21 + 1);
    final gr = s * 5 * glow;
    if (ctx.alpha > 0) {
      ctx.canvas.drawCircle(
        Offset(x, y),
        gr,
        Paint()
          ..shader = ui.Gradient.radial(Offset(x, y), gr, [
            ctx.tint(const Color.fromRGBO(255, 190, 110, 0.55)),
            ctx.tint(const Color.fromRGBO(255, 170, 80, 0)),
          ]),
      );
    }
    ctx.scoped(() {
      ctx.translate(x, y);
      ctx.scale(1, f);
      final p = Path()
        ..moveTo(0, -s * 1.6)
        ..cubicTo(s * 0.7, -s * 0.6, s * 0.6, s * 0.5, 0, s * 0.55)
        ..cubicTo(-s * 0.6, s * 0.5, -s * 0.7, -s * 0.6, 0, -s * 1.6);
      if (ctx.alpha <= 0) return;
      ctx.canvas.drawPath(
        p,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, -s * 1.6),
            Offset(0, s * 0.5),
            [
              ctx.tint(const Color(0xFFFFF1C9)),
              ctx.tint(FsColors.amber),
              ctx.tint(FsColors.amberDeep),
            ],
            const [0, 0.6, 1],
          ),
      );
    });
  }

  /// The engine's `balloon`: `glass` (the frost-glass emblem), `pressed`
  /// (an imprint in snow) or `mark` (a frost line drawing). [s] is the
  /// envelope's radius.
  void balloon(
    FsCtx ctx,
    double cx,
    double cy,
    double s,
    FsBalloon style,
    double t, {
    double glow = 1,
    bool sparkles = false,
    Color col = const Color.fromRGBO(255, 255, 255, 0.9),
    bool withFlame = false,
  }) {
    ctx.scoped(() {
      ctx.translate(cx, cy);
      final env = _balloonPath(s);
      final lines = _balloonLines(s);
      final basket = _rr(-s * 0.17, s * 0.82, s * 0.34, s * 0.2, s * 0.04);
      switch (style) {
        case FsBalloon.glass:
          if (ctx.alpha > 0) {
            ctx.canvas.drawPath(
              env,
              Paint()
                ..shader = ui.Gradient.radial(
                  Offset(0, -s * 0.2),
                  s * 1.1,
                  [
                    ctx.tint(const Color.fromRGBO(240, 248, 255, 0.55)),
                    ctx.tint(const Color.fromRGBO(190, 215, 240, 0.22)),
                    ctx.tint(const Color.fromRGBO(160, 190, 225, 0.35)),
                  ],
                  const [0, 0.6, 1],
                  TileMode.clamp,
                  null,
                  Offset(-s * 0.3, -s * 0.55),
                  s * 0.1,
                ),
            );
          }
          ctx.scoped(() {
            ctx.canvas.clipPath(env);
            ctx.fade(0.55);
            texture(
              ctx,
              FsTexture.frostFull,
              Rect.fromLTWH(-s, -s * 1.1, s * 2, s * 3.6),
            );
          });
          ctx.strokePath(
            env,
            const Color.fromRGBO(255, 255, 255, 0.85),
            s * 0.035,
          );
          ctx.strokePath(
            lines,
            const Color.fromRGBO(255, 255, 255, 0.55),
            s * 0.022,
          );
          for (var i = 0; i < 40; i++) {
            final a = -math.pi / 2 + (fsRnd(['bp', i]) - 0.5) * 2;
            final rr2 = s * (0.92 + fsRnd(['bpr', i]) * 0.1);
            ctx.fillCircle(
              Offset(math.cos(a) * rr2 * 0.85, math.sin(a) * rr2 - s * 0.2),
              s * (0.015 + fsRnd(['bps', i]) * 0.02),
              Color.fromRGBO(255, 255, 255, 0.5 + fsRnd(['bpa', i]) * 0.5),
            );
          }
          ctx.fillPath(basket, const Color.fromRGBO(220, 235, 250, 0.55));
          ctx.strokePath(
            basket,
            const Color.fromRGBO(255, 255, 255, 0.8),
            s * 0.02,
          );
          flame(ctx, 0, s * 0.74, s * 0.045, t, glow);
        case FsBalloon.pressed:
          ctx.fillPath(env, const Color.fromRGBO(40, 70, 120, 0.22));
          ctx.strokePath(
            env.shift(Offset(s * 0.03, s * 0.035)),
            const Color.fromRGBO(240, 246, 255, 0.85),
            s * 0.045,
          );
          ctx.strokePath(env, const Color.fromRGBO(25, 45, 90, 0.6), s * 0.035);
          ctx.strokePath(
            lines,
            const Color.fromRGBO(30, 55, 100, 0.28),
            s * 0.025,
          );
          ctx.fillPath(basket, const Color.fromRGBO(70, 100, 150, 0.2));
          ctx.strokePath(
            basket,
            const Color.fromRGBO(30, 55, 100, 0.45),
            s * 0.025,
          );
          if (sparkles) {
            sparkle(
              ctx,
              t,
              'bsp',
              n: 14,
              area: Rect.fromLTWH(-s, -s * 1.1, s * 2, s * 2),
            );
          }
        case FsBalloon.mark:
          ctx.strokePath(env, col, s * 0.06);
          ctx.strokePath(lines, col, s * 0.04);
          ctx.strokePath(basket, col, s * 0.05);
          if (withFlame) flame(ctx, 0, s * 0.74, s * 0.06, t, 0.8);
      }
    });
  }

  // -------------------------------------------------------------- prints

  /// The engine's `print`: a polaroid (or thin-bordered print) of [photo]
  /// centred at ([cx], [cy]), [pw] wide, turned [rot], its caption on the
  /// border fitted to one line (smaller, never cut). Returns its height.
  double print(
    FsCtx ctx,
    ui.Image? photo,
    double cx,
    double cy,
    double pw,
    double rot, {
    bool thin = false,
    double? ar,
    double scale = 1,
    double alpha = 1,
    double? shadow,
    Color shadowCol = const Color.fromRGBO(30, 50, 90, 0.35),
    Color paper = FsColors.printPaper,
    Color? rim,
    Color? warm,
    double? flakes,
    String flakeSeed = '',
    String? caption,
    double? capSize,
    Color capCol = FsColors.printInk,
  }) {
    final b = thin ? pw * 0.025 : pw * 0.06;
    final iw = pw - b * 2;
    final ih = thin
        ? iw / (ar ?? aspectOf(photo))
        : iw * (ar != null ? 1 / ar : 0.92);
    final bottom = thin ? b : math.max(pw * 0.2, b);
    final ph = ih + b + bottom;
    ctx.scoped(() {
      ctx.translate(cx, cy);
      ctx.rotate(rot);
      if (scale != 1) ctx.scale(scale);
      ctx.fade(alpha);
      final sb = shadow ?? 28;
      final card = Rect.fromLTWH(-pw / 2, -ph / 2, pw, ph);
      ctx.fillRect(
        card,
        paper,
        shadow: FsShadow(shadowCol, sb, dy: shadow == null ? 12 : sb * 0.4),
      );
      if (rim != null) {
        ctx.canvas.drawRect(
          card,
          Paint()
            ..color = ctx.tint(rim)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
        );
        ctx.strokePath(Path()..addRect(card), rim, 3);
      }
      cover(ctx, photo, -pw / 2 + b, -ph / 2 + b, iw, ih);
      if (warm != null) {
        ctx.fillRect(Rect.fromLTWH(-pw / 2 + b, -ph / 2 + b, iw, ih), warm);
      }
      if (flakes != null) {
        meltFlakes(ctx, -pw / 2 + b, -ph / 2 + b, iw, ih, flakes, flakeSeed);
      }
      final cap = caption;
      if (cap != null && cap.isNotEmpty) {
        final fsz = capSize ?? pw * 0.11;
        final f = text.fit(cap, FsFont.marker, pw - b * 2.4, 1, fsz, fsz * 0.6);
        // A caption too long for one line at the smallest size takes two.
        final lh = f.size * 1.02;
        final y0 = ph / 2 - bottom / 2 + 2 - (f.lines.length - 1) * lh / 2;
        for (final (i, l) in f.lines.indexed) {
          text.line(
            ctx,
            l,
            FsFont.marker,
            f.size,
            capCol,
            0,
            y0 + i * lh,
            align: FsAlign.center,
            baseline: FsBaseline.middle,
          );
        }
      }
    });
    return ph;
  }

  /// The engine's `meltFlakes`: flakes settle on a print, then melt into
  /// droplets ([t] seconds after it landed).
  void meltFlakes(
    FsCtx ctx,
    double x,
    double y,
    double bw,
    double bh,
    double t,
    String seed,
  ) {
    for (var i = 0; i < 7; i++) {
      final t0 = fsRnd([seed, i, 't']) * 2.5;
      final lt = t - t0;
      if (lt < 0) continue;
      final px = x + fsRnd([seed, i, 'x']) * bw;
      final py = y + fsRnd([seed, i, 'y']) * bh;
      final s = 5 + fsRnd([seed, i, 's']) * 7;
      final m = FsEase.seg(lt, 0.6, 1.8);
      if (m < 1) {
        ctx.scoped(() {
          ctx.fade((1 - m) * 0.95);
          ctx.translate(px, py);
          ctx.rotate(i.toDouble());
          crystal(ctx, 0, 0, s, 1.6);
        });
      }
      if (m > 0) {
        final dr = s * 0.45 * m;
        ctx.fillCircle(
          Offset(px, py),
          dr,
          Color.fromRGBO(255, 255, 255, 0.15 * m),
        );
        ctx.strokePath(
          Path()..addOval(Rect.fromCircle(center: Offset(px, py), radius: dr)),
          Color.fromRGBO(255, 255, 255, 0.55 * m),
          1.2,
        );
        ctx.fillCircle(
          Offset(px - dr * 0.35, py - dr * 0.35),
          dr * 0.25,
          Color.fromRGBO(255, 255, 255, 0.9 * m),
        );
      }
    }
  }

  /// The engine's `labelStrip`: a paper strip with a mono caption (or the
  /// time), up to 2 lines. Returns its height.
  double labelStrip(FsCtx ctx, double x, double y, double sw, String label) {
    // Never an empty strip: no label, no strip (#544).
    if (label.isEmpty) return 0;
    final f = text.fit(label, FsFont.mono, sw - 44, 2, 30, 20);
    final sh = 30 + f.lines.length * f.size * 1.25;
    ctx.fillRect(
      Rect.fromLTWH(x, y, sw, sh),
      FsColors.labelPaper,
      shadow: const FsShadow(Color.fromRGBO(30, 50, 90, 0.18), 10, dy: 3),
    );
    for (final (i, l) in f.lines.indexed) {
      text.line(
        ctx,
        l,
        FsFont.mono,
        f.size,
        FsColors.labelInk,
        x + sw / 2,
        y + 15 + f.size * 0.62 + i * f.size * 1.25,
        align: FsAlign.center,
        baseline: FsBaseline.middle,
      );
    }
    return sh;
  }

  // ------------------------------------------------------------------ ice

  /// The engine's `drawCracks`: each ray's prefix at [p], then the rings.
  void drawCracks(FsCtx ctx, FsCracks cs, double p) {
    if (p <= 0) return;
    final path = Path();
    void add(List<Offset> pl) {
      for (final (k, q) in pl.indexed) {
        k == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
      }
    }

    for (final (i, ray) in cs.rays.indexed) {
      add(FsCracks.prefix(ray, FsEase.clamp(p * 1.3 - i * 0.02)));
    }
    for (final (j, ring) in cs.rings.indexed) {
      final rp = FsEase.clamp(p * 2 - 0.5 - j * 0.3);
      if (rp > 0) add(FsCracks.prefix(ring, rp));
    }
    ctx.strokePath(
      path,
      const Color.fromRGBO(40, 70, 110, 0.35),
      4,
      join: StrokeJoin.round,
    );
    ctx.strokePath(
      path,
      const Color.fromRGBO(255, 255, 255, 0.95),
      1.8,
      join: StrokeJoin.round,
    );
  }

  /// The engine's `iceSlab`: a frosted ice slab over the box — the photo
  /// blurred under a blue tint, a sheen and frost — that cracks ([crack]
  /// 0–1) and shatters ([shatter] 0–1) into its 33 shards, which fall.
  /// Reduce motion: the ice only fades.
  void iceSlab(
    FsCtx ctx,
    String photoId,
    double x,
    double y,
    double bw,
    double bh, {
    required String seed,
    double crack = 0,
    double shatter = 0,
    double frost = 1,
    double ix = 0.55,
    double iy = 0.45,
    bool reduce = false,
  }) {
    final cs = FsCracks.of(seed, x + bw * ix, y + bh * iy, math.max(bw, bh));
    final bl = images.blurred(photoId);
    final box = Rect.fromLTWH(x, y, bw, bh);
    void drawIce() {
      if (bl != null) {
        ctx.drawImageRect(
          bl,
          Rect.fromLTWH(0, 0, bl.width.toDouble(), bl.height.toDouble()),
          Rect.fromLTWH(x - 10, y - 10, bw + 20, bh + 20),
        );
      }
      ctx.fillRect(box, const Color.fromRGBO(190, 215, 238, 0.45));
      if (ctx.alpha > 0) {
        ctx.canvas.drawRect(
          box,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(x, y),
              Offset(x + bw, y + bh),
              [
                ctx.tint(const Color.fromRGBO(255, 255, 255, 0.45)),
                ctx.tint(const Color.fromRGBO(255, 255, 255, 0.05)),
                ctx.tint(const Color.fromRGBO(255, 255, 255, 0.3)),
              ],
              const [0, 0.45, 1],
            ),
        );
      }
      ctx.scoped(() {
        ctx.canvas.clipRect(box);
        ctx.fade(0.8 * frost);
        texture(
          ctx,
          FsTexture.frostBorder,
          Rect.fromLTWH(x - bw * 0.05, y - bh * 0.05, bw * 1.1, bh * 1.1),
        );
      });
    }

    if (reduce) {
      ctx.scoped(() {
        ctx.fade(1 - shatter);
        drawIce();
      });
      return;
    }
    if (shatter <= 0) {
      ctx.scoped(() {
        ctx.canvas.clipRect(box);
        drawIce();
        drawCracks(ctx, cs, crack);
      });
      ctx.strokePath(
        Path()..addRect(box.deflate(1.5)),
        const Color.fromRGBO(255, 255, 255, 0.8),
        3,
      );
      return;
    }
    for (final (k, s) in cs.shards.indexed) {
      final d = FsEase.clamp(
        shatter * 1.25 - s.ring * 0.12 - fsRnd([seed, k]) * 0.1,
      );
      if (d >= 1) continue;
      final g = FsEase.inCubic(d);
      final cx = (s.poly[0].dx + s.poly[2].dx) / 2;
      final cy = (s.poly[0].dy + s.poly[2].dy) / 2;
      final dx = (cx - cs.cx) * 0.5 * g + s.vx * 80 * g;
      final dy = (cy - cs.cy) * 0.3 * g + 900 * g * g;
      ctx.scoped(() {
        ctx.fade(1 - d);
        ctx.translate(cx + dx, cy + dy);
        ctx.rotate(s.vr * g * 1.5);
        ctx.translate(-cx, -cy);
        final poly = Path()..addPolygon(s.poly, true);
        ctx.scoped(() {
          ctx.canvas.clipPath(poly);
          ctx.canvas.clipRect(box);
          drawIce();
        });
        ctx.strokePath(poly, const Color.fromRGBO(255, 255, 255, 0.9), 2);
      });
    }
  }

  /// The engine's `shardsOnSnow`: fragments that land under a print and
  /// stay, glinting.
  void shardsOnSnow(
    FsCtx ctx,
    String seed,
    double x,
    double y,
    double sw,
    double t,
    double time,
  ) {
    for (var i = 0; i < 16; i++) {
      final lt = FsEase.clamp((t - fsRnd([seed, i, 'd']) * 0.3) / 0.5);
      if (lt <= 0) continue;
      final px = x + fsRnd([seed, i, 'x']) * sw;
      final py = y + 10 + fsRnd([seed, i, 'y']) * 140 * FsEase.out(lt);
      final s = 5 + fsRnd([seed, i, 's']) * 12;
      ctx.scoped(() {
        ctx.translate(px, py);
        ctx.rotate(fsRnd([seed, i, 'r']) * 6);
        final p = Path()
          ..moveTo(-s, 0)
          ..lineTo(0, -s * 0.6)
          ..lineTo(s * 0.8, s * 0.2)
          ..lineTo(-s * 0.2, s * 0.5)
          ..close();
        ctx.fillPath(p, const Color.fromRGBO(235, 245, 255, 0.85));
        ctx.strokePath(p, const Color.fromRGBO(120, 150, 190, 0.5), 1);
      });
    }
    sparkle(ctx, time, '${seed}ss', n: 10, area: Rect.fromLTWH(x, y, sw, 150));
  }

  /// The engine's `rectPerim`: a point on a rectangle's edge at [u] 0–1
  /// and its outward normal.
  static (double, double, double, double) Function(double u) rectPerim(
    double x,
    double y,
    double rw,
    double rh,
  ) => (u) {
    final per = 2 * (rw + rh);
    var d = u * per;
    if (d < rw) return (x + d, y, 0, -1);
    d -= rw;
    if (d < rh) return (x + rw, y + d, 1, 0);
    d -= rh;
    if (d < rw) return (x + rw - d, y + rh, 0, 1);
    d -= rw;
    return (x, y + rh - d, -1, 0);
  };

  /// The engine's `powder`: a burst of powder snow off [pts] ([t] 0–1).
  void powder(
    FsCtx ctx,
    String seed,
    double t,
    (double, double, double, double) Function(double u) pts, {
    int n = 220,
    double spread = 260,
  }) {
    if (t <= 0 || t >= 1) return;
    final im = images.texture(FsTexture.dot);
    if (im == null) return;
    final e = FsEase.out(t);
    final xf = <RSTransform>[];
    final rects = <Rect>[];
    final colors = <Color>[];
    for (var i = 0; i < n; i++) {
      final (px, py, nx, ny) = pts(fsRnd([seed, i, 'p']));
      final a = fsRnd([seed, i, 'a']) * 6.28;
      final v = spread * (0.3 + fsRnd([seed, i, 'v']));
      final x = px + (nx * 0.7 + math.cos(a) * 0.5) * v * e;
      final y = py + (ny * 0.7 + math.sin(a) * 0.5) * v * e + 60 * t * t;
      final r = 2 + fsRnd([seed, i, 'r']) * 9;
      xf.add(
        RSTransform.fromComponents(
          rotation: 0,
          scale: r * 2 / im.width,
          anchorX: im.width / 2,
          anchorY: im.height / 2,
          translateX: x,
          translateY: y,
        ),
      );
      rects.add(Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()));
      final al = (1 - t) * (0.5 + 0.5 * fsRnd([seed, i, 'o'])) * ctx.alpha;
      colors.add(Color.fromRGBO(255, 255, 255, al.clamp(0, 1)));
    }
    ctx.canvas.drawAtlas(
      im,
      xf,
      rects,
      colors,
      BlendMode.modulate,
      null,
      Paint(),
    );
  }

  /// The engine's `steam`: four soft wisps rising over a mug.
  void steam(
    FsCtx ctx,
    double x,
    double y,
    double t,
    String seed, [
    double a = 0.35,
  ]) {
    for (var i = 0; i < 4; i++) {
      final ph = fsRnd([seed, i]) * 6;
      final p = Path();
      for (var k = 0; k <= 30; k++) {
        final u = k / 30;
        final yy = y - u * 300;
        final xx = x + (i - 1.5) * 22 + math.sin(u * 5 + t * 1.3 + ph) * 26 * u;
        k == 0 ? p.moveTo(xx, yy) : p.lineTo(xx, yy);
      }
      if (ctx.alpha <= 0) continue;
      ctx.canvas.drawPath(
        p,
        Paint()
          ..color = ctx.tint(
            Color.fromRGBO(255, 240, 225, a * (0.6 + 0.4 * math.sin(t + i))),
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
  }

  /// The engine's `lineBand`: a user's line in serif italic on a soft band
  /// (snow-white or navy) for ≥ 4.5:1 contrast, up to 3 lines, [a] faded.
  void lineBand(FsCtx ctx, String line, double a, FsBand kind, double y) {
    if (a <= 0) return;
    ctx.scoped(() {
      ctx.fade(a);
      final f = text.fit(line, FsFont.serif, 900, 3, 62, 44);
      final bh = f.lines.length * f.size * 1.2 + 70;
      final top = math.min(y - 40, h - bh - 60);
      final snow = kind == FsBand.snow;
      final c = snow
          ? const Color.fromRGBO(240, 245, 250, 1)
          : const Color.fromRGBO(20, 34, 62, 1);
      final mid = snow ? 0.82 : 0.62;
      gradV(
        ctx,
        top,
        top + bh,
        [
          (0, c.withValues(alpha: 0)),
          (0.25, c.withValues(alpha: mid)),
          (0.75, c.withValues(alpha: mid)),
          (1, c.withValues(alpha: 0)),
        ],
        Rect.fromLTWH(0, top - 30, w, bh + 60),
      );
      for (final (i, l) in f.lines.indexed) {
        text.line(
          ctx,
          l,
          FsFont.serif,
          f.size,
          snow ? FsColors.ink : FsColors.cream,
          w / 2,
          top + 50 + f.size * 0.8 + i * f.size * 1.2,
          align: FsAlign.center,
        );
      }
    });
  }

  /// The engine's `inQuad`: [photo] in a plate's quad hole, turned with it,
  /// on [fill] paper, [alpha] faded.
  FsQuad inQuad(
    FsCtx ctx,
    ui.Image? photo,
    List<FsPoint> q, {
    bool hasPhoto = true,
    double zoom = 1,
    double alpha = 1,
    Color? fill,
  }) {
    final quad = FsQuad.of(q);
    ctx.scoped(() {
      ctx.canvas.clipPath(quad.path(3));
      ctx.translate(quad.cx, quad.cy);
      ctx.rotate(quad.a);
      final r = Rect.fromLTWH(
        -quad.w / 2 - 6,
        -quad.h / 2 - 6,
        quad.w + 12,
        quad.h + 12,
      );
      if (fill != null) ctx.fillRect(r, fill);
      ctx.fade(alpha);
      if (hasPhoto) {
        cover(ctx, photo, r.left, r.top, r.width, r.height, zoom: zoom);
      }
    });
    return quad;
  }

  /// The engine's `trailPts`: the footprint trail's first [p] of its
  /// length.
  static List<Offset> trailPts(double p) {
    final pts = [for (final q in FsSlots.trail) FsFrame.at(q)];
    final lens = <double>[];
    var tot = 0.0;
    for (var i = 1; i < pts.length; i++) {
      final d = (pts[i] - pts[i - 1]).distance;
      lens.add(d);
      tot += d;
    }
    var rem = tot * p;
    final out = [pts[0]];
    for (var i = 1; i < pts.length; i++) {
      if (rem >= lens[i - 1]) {
        out.add(pts[i]);
        rem -= lens[i - 1];
      } else {
        out.add(Offset.lerp(pts[i - 1], pts[i], rem / lens[i - 1])!);
        break;
      }
    }
    return out;
  }

  /// A blob (the engine's `blobPath`): a wobbly ellipse.
  static Path blob(
    double cx,
    double cy,
    double rx,
    double ry,
    String seed, [
    double wob = 0.08,
  ]) {
    final p = Path();
    const n = 48;
    for (var i = 0; i <= n; i++) {
      final a = i / n * math.pi * 2;
      final k =
          1 +
          wob *
              (math.sin(a * 3 + fsRnd([seed, 1]) * 6) * 0.6 +
                  math.sin(a * 5 + fsRnd([seed, 2]) * 6) * 0.4);
      final x = cx + math.cos(a) * rx * k;
      final y = cy + math.sin(a) * ry * k;
      i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    return p..close();
  }
}

enum FsBalloon { glass, pressed, mark }

enum FsBand { snow, blue }

/// A uniform scale as a column-major 4 × 4 matrix, for [Path.transform].
abstract final class Matrix4Lite {
  static Float64List scale(double s) => Float64List.fromList([
    s, 0, 0, 0, //
    0, s, 0, 0, //
    0, 0, 1, 0, //
    0, 0, 0, 1, //
  ]);
}
