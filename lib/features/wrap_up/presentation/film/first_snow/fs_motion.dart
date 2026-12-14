import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui';

import '../../../domain/entities/wrap_up_first_snow.dart';
import 'fs_draw.dart';
import 'fs_random.dart';
import 'fs_tokens.dart';

/// How many particles a film draws (#544). Chosen **once** when the film
/// starts, from the device — never adapted per frame, so every frame stays
/// a pure function of film time. An MP4 export always uses [full].
enum FsQuality {
  full(1),
  light(0.55);

  const FsQuality(this.particles);

  /// Multiplies every flake / puff / burst count.
  final double particles;

  int count(int n) => math.max(1, (n * particles).round());
}

/// The v2 beat clock (spec §2): an accent after every beat, a bigger one
/// on beat 1 of every bar.
abstract final class FsPulse {
  /// The fraction of the current beat, 0 ≤ f < 1.
  static double beatF(double t, double b) {
    final x = t / b + 1e-6;
    return x - x.floorToDouble();
  }

  /// `exp(−k · fraction of the beat)`: a decaying accent after every beat.
  static double pulse(double t, double b, [double k = 5]) =>
      math.exp(-beatF(t, b) * k);

  /// [pulse] on beat 1 of every bar of four, else 0.
  static double bar(double t, double b) =>
      ((t / b + 1e-6).floor() % 4 == 0) ? pulse(t, b, 4) : 0;
}

/// One gust of wind (spec §2): starts on a downbeat, lasts [d] s, with
/// velocity `a · sin²(π u)`.
class FsGust {
  const FsGust(this.t0, this.d, this.dir, this.a);

  final double t0;
  final double d;
  final int dir;
  final double a;
}

/// The film's gusts and the wind they make. The offset is the closed-form
/// integral of the velocity bump, so it is identical frame by frame and in
/// export.
class FsGusts {
  const FsGusts(this.list);

  /// On about 30 % of bars (seeded), a 2-beat gust of 520 px/s.
  factory FsGusts.forFilm({
    required double total,
    required double beat,
    List<FsGust> transitions = const [],
  }) {
    final out = <FsGust>[];
    final bars = (total / (4 * beat)).floor();
    for (var m = 1; m < bars; m++) {
      if (fsRnd(['gust', m]) < 0.3) {
        out.add(
          FsGust(m * 4 * beat, 2 * beat, fsRnd(['gd', m]) < 0.5 ? -1 : 1, 520),
        );
      }
    }
    // Every gust transition adds a strong one (900 px/s); of two that
    // overlap, the later one goes (the engine's filter compares each with
    // its predecessor in the sorted list, kept or not).
    out.addAll(transitions);
    out.sort((a, b) => a.t0.compareTo(b.t0));
    return FsGusts([
      for (final (i, g) in out.indexed)
        if (i == 0 || g.t0 >= out[i - 1].t0 + out[i - 1].d) g,
    ]);
  }

  static const empty = FsGusts([]);

  final List<FsGust> list;

  /// The engine's `windX`: px of sideways drift accumulated by [t].
  double windX(double t) {
    var x = 0.0;
    for (final g in list) {
      if (t <= g.t0) break;
      final u = FsEase.clamp((t - g.t0) / g.d);
      x +=
          g.dir *
          g.a *
          g.d *
          (u / 2 - math.sin(2 * math.pi * u) / (4 * math.pi));
    }
    return x;
  }

  /// The engine's `gustEnv`: the gust blowing at [t] — its strength
  /// `e = sin²(π u)`, direction and start — or null.
  ({double e, int dir, double t0})? env(double t) {
    for (final g in list) {
      if (t > g.t0 && t < g.t0 + g.d) {
        final u = (t - g.t0) / g.d;
        return (
          e: math.pow(math.sin(math.pi * u), 2).toDouble(),
          dir: g.dir,
          t0: g.t0,
        );
      }
    }
    return null;
  }
}

/// A scene's camera (spec §4).
class FsCam {
  const FsCam(this.s, this.x, this.y, this.r);

  static const still = FsCam(1, 0, 0, 0);

  final double s;
  final double x;
  final double y;
  final double r;

  FsCam withX(double nx) => FsCam(s, nx, y, r);
}

/// Every scene's camera: start → end over the scene, sine-eased, plus a
/// +0.8 % bump on every bar (spec §4). `withCam` moves each layer by its
/// factor `f` — plate 1, free photos ≈ 1.12–1.3, near snow 1.45.
abstract final class FsCamera {
  // scale0, scale1, x0, x1, y0, y1, roll0, roll1
  static const _table = <WrapUpFsSceneType, List<double>>{
    WrapUpFsSceneType.opening: [1.04, 1.12, 0, 0, 10, -40, 0, 0],
    WrapUpFsSceneType.snowday: [1.1, 1.16, -25, 25, 50, -60, -.01, .01],
    WrapUpFsSceneType.footprints: [1.1, 1.16, -25, 25, 50, -60, -.01, .01],
    WrapUpFsSceneType.list: [1.06, 1.11, 25, -25, 0, -20, 0, 0],
    WrapUpFsSceneType.hero: [1.16, 1.06, 0, 0, 30, 0, .015, 0],
    WrapUpFsSceneType.frozen: [1.07, 1.14, -40, 40, 20, -20, 0, 0],
    WrapUpFsSceneType.pair: [1.07, 1.13, 40, -40, -10, 10, 0, 0],
    WrapUpFsSceneType.scattered: [1.12, 1.04, 0, 0, -30, 20, .015, -.01],
    WrapUpFsSceneType.icicle: [1.12, 1.12, 0, 0, 0, 0, 0, 0],
    WrapUpFsSceneType.strip: [1.08, 1.14, 30, -30, -50, 50, 0, 0],
    WrapUpFsSceneType.window: [1.06, 1.12, 0, 0, 25, -25, 0, 0],
    WrapUpFsSceneType.note: [1.04, 1.16, 0, 0, 0, -30, 0, 0],
    WrapUpFsSceneType.warm: [1.08, 1.12, 30, -30, 0, 0, 0, 0],
    WrapUpFsSceneType.finale: [1.18, 1.04, 0, 0, 0, 0, 0, 0],
    WrapUpFsSceneType.ending: [1.06, 1.14, -20, 20, 40, -20, 0, 0],
  };

  /// The engine's `camOf`: [t] is scene-local time, [dur] the scene's
  /// length, [film] the film time (for the bar bump), [b] one beat.
  static FsCam of(
    WrapUpFsSceneType type,
    double t,
    double dur,
    double film,
    double b,
  ) {
    final c = _table[type] ?? const [1.05, 1.1, 0, 0, 0, 0, 0, 0];
    final u = FsEase.sine(FsEase.clamp(t / dur));
    final bump = 1 + 0.008 * FsPulse.bar(film, b);
    final scale = FsEase.lerp(c[0], c[1], u);
    // "Every pan stays inside (s − 1) · W / 2" (spec §1): a table value a
    // couple of px past it (frozen, pair) is held there, so a plate never
    // shows its edge.
    final maxX = (scale - 1) * FsFrame.width / 2;
    final maxY = (scale - 1) * FsFrame.height / 2;
    return FsCam(
      scale * bump,
      FsEase.lerp(c[2], c[3], u).clamp(-maxX, maxX),
      FsEase.lerp(c[4], c[5], u).clamp(-maxY, maxY),
      FsEase.lerp(c[6], c[7], u),
    );
  }

  /// The engine's `withCam`: translate by `(x·f, y·f)` about the centre,
  /// rotate by `r·f`, scale by `1 + (s − 1)·f`.
  static void withCam(FsCtx ctx, FsCam c, double f, void Function() draw) {
    ctx.scoped(() {
      ctx.translate(FsFrame.width / 2 + c.x * f, FsFrame.height / 2 + c.y * f);
      ctx.rotate(c.r * f);
      final s = 1 + (c.s - 1) * f;
      ctx.scale(s);
      ctx.translate(-FsFrame.width / 2, -FsFrame.height / 2);
      draw();
    });
  }
}

/// Which scenes sit on a bright plate: their snow is a slate-blue shadow
/// with a white core, so it reads on white (spec §3).
abstract final class FsTone {
  static bool isLight(WrapUpFsSceneType t) => switch (t) {
    WrapUpFsSceneType.opening ||
    WrapUpFsSceneType.hero ||
    WrapUpFsSceneType.warm => false,
    _ => true,
  };
}

/// The always-on ambient layer (spec §3): snow in three depths with
/// parallax, gust streaks, the light sweep, beat glints and breath blooms.
/// Everything is a pure function of film time.
class FsAmbient {
  FsAmbient(this.kit, this.gusts, {this.quality = FsQuality.full});

  final FsKit kit;
  final FsGusts gusts;
  final FsQuality quality;

  static const double w = FsFrame.width;
  static const double h = FsFrame.height;

  static const _layers = [
    (n: 90, r0: 2.5, r1: 4.5, v0: 50.0, v1: 75.0, f: 0.35, a: 0.8),
    (n: 46, r0: 6.0, r1: 10.0, v0: 95.0, v1: 140.0, f: 0.7, a: 0.9),
    (n: 9, r0: 26.0, r1: 44.0, v0: 190.0, v1: 260.0, f: 1.45, a: 0.0),
  ];

  /// Each flake's fixed numbers, made once: layer → flakes.
  static final List<List<_Flake>> _flakes = [
    for (final (li, l) in _layers.indexed)
      [
        for (var i = 0; i < l.n; i++)
          _Flake(
            r: FsEase.lerp(l.r0, l.r1, fsRnd(['amb', li, i, 'r'])),
            v: FsEase.lerp(l.v0, l.v1, fsRnd(['amb', li, i, 'v'])),
            y: fsRnd(['amb', li, i, 'y']),
            x: fsRnd(['amb', li, i, 'x']),
            sway: fsRnd(['amb', li, i, 'w']),
            a: 0.6 + 0.4 * fsRnd(['amb', li, i, 'a']),
          ),
      ],
  ];

  /// The engine's `ambient`: snow, light sweep, beat glints and, for glass
  /// scenes, breath blooms. [density] scales the snow; [glint] is where the
  /// beat glints land.
  void draw(
    FsCtx ctx,
    WrapUpFsSceneType type,
    double film,
    double b,
    FsCam cam, {
    double density = 1,
    bool sweep = true,
    Rect glint = const Rect.fromLTWH(60, 220, w - 120, h - 440),
    Rect? breath,
  }) {
    final light = FsTone.isLight(type);
    snow(ctx, film, light: light, cam: cam, density: density);
    if (sweep) lightSweep(ctx, film, b, light);
    beatGlints(ctx, film, b, glint, light);
    if (breath != null) breathBloom(ctx, film, b, 'br${type.name}', breath);
  }

  /// The engine's `snow2`.
  void snow(
    FsCtx ctx,
    double t, {
    required bool light,
    required FsCam cam,
    double density = 1,
  }) {
    final dot = kit.images.texture(FsTexture.flakeDot);
    final shade = kit.images.texture(FsTexture.flakeShade);
    if (dot == null || shade == null || ctx.alpha <= 0) return;
    final wx = gusts.windX(t);
    const sy = h + 240;
    const sx = w + 240;
    for (final (li, l) in _layers.indexed) {
      final n = (l.n * density * quality.particles).round();
      final layer = _flakes[li];
      final dotX = <RSTransform>[], dotR = <Rect>[], dotC = <Color>[];
      final shX = <RSTransform>[], shR = <Rect>[], shC = <Color>[];
      final la = li == 2 ? (light ? 0.45 : 0.32) : l.a;
      for (var i = 0; i < math.min(n, layer.length); i++) {
        final fl = layer[i];
        final y =
            (((fl.y * sy + fl.v * t - cam.y * l.f * 2) % sy) + sy) % sy - 120;
        final x =
            (((fl.x * sx +
                            (14 * t + wx) * l.f +
                            math.sin(t * (0.5 + fl.sway) + i) * 16 * (li + 1) -
                            cam.x * l.f * 2) %
                        sx) +
                    sx) %
                sx -
            120;
        final a = la * fl.a * ctx.alpha;
        final r = fl.r;
        if (light) {
          _add(
            shX,
            shR,
            shC,
            shade,
            x - r * 0.85,
            y - r * 0.7,
            r * 2.2,
            a * (li == 0 ? 0.85 : 0.6),
          );
          if (li > 0) {
            _add(dotX, dotR, dotC, dot, x - r * 0.8, y - r * 0.8, r * 1.6, a);
          }
        } else {
          _add(dotX, dotR, dotC, dot, x - r, y - r, r * 2, a);
        }
      }
      _atlas(ctx, shade, shX, shR, shC);
      _atlas(ctx, dot, dotX, dotR, dotC);
    }
    final g = gusts.env(t);
    if (g != null && g.e > 0.03) {
      streaks(ctx, t - g.t0, g.dir, g.e, light, 'gs${g.t0.toStringAsFixed(2)}');
    }
  }

  static void _add(
    List<RSTransform> xf,
    List<Rect> rects,
    List<Color> colors,
    ui.Image im,
    double x,
    double y,
    double size,
    double alpha,
  ) {
    xf.add(
      RSTransform.fromComponents(
        rotation: 0,
        scale: size / im.width,
        anchorX: 0,
        anchorY: 0,
        translateX: x,
        translateY: y,
      ),
    );
    rects.add(Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()));
    colors.add(Color.fromRGBO(255, 255, 255, alpha.clamp(0, 1)));
  }

  static void _atlas(
    FsCtx ctx,
    ui.Image im,
    List<RSTransform> xf,
    List<Rect> rects,
    List<Color> colors,
  ) {
    if (xf.isEmpty) return;
    ctx.canvas.drawAtlas(
      im,
      xf,
      rects,
      colors,
      BlendMode.modulate,
      null,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  /// The engine's `gustStreaks`: 16 streaks fly across during a gust.
  void streaks(
    FsCtx ctx,
    double lt,
    int dir,
    double e,
    bool light,
    String seed, {
    int n = 16,
  }) {
    final ws = kit.images.texture(FsTexture.gustStreak);
    final ss = kit.images.texture(FsTexture.gustStreakShade);
    if (ws == null || ss == null) return;
    for (var i = 0; i < n; i++) {
      final len = 220 + fsRnd([seed, i, 'l']) * 360;
      final y = fsRnd([seed, i, 'y']) * h;
      final sp = 2200 + fsRnd([seed, i, 's']) * 1200;
      final span = w + len * 2;
      final x0 = fsRnd([seed, i, 'x']) * span;
      final x = dir > 0
          ? ((x0 + sp * lt) % span) - len
          : w + len - ((x0 + sp * lt) % span);
      final th = 8 + fsRnd([seed, i, 't']) * 14;
      ctx.scoped(() {
        ctx.translate(x, y);
        if (dir < 0) ctx.scale(-1, 1);
        ctx.rotate(0.05);
        if (light) {
          ctx.scoped(() {
            ctx.fade(e * 0.5);
            ctx.drawImageRect(
              ss,
              Rect.fromLTWH(0, 0, ss.width.toDouble(), ss.height.toDouble()),
              Rect.fromLTWH(-len / 2, -th / 2 + 3, len, th),
            );
          });
        }
        ctx.fade(e * (light ? 0.8 : 0.55));
        ctx.drawImageRect(
          ws,
          Rect.fromLTWH(0, 0, ws.width.toDouble(), ws.height.toDouble()),
          Rect.fromLTWH(-len / 2, -th / 2, len, th),
        );
      });
    }
  }

  /// The engine's `lightSweep`: every 8 beats, from beat 1 of a bar, a soft
  /// diagonal band crosses the frame in 2.5 beats.
  void lightSweep(FsCtx ctx, double t, double b, bool light) {
    final ph = (((t / b - 1) % 8) + 8) % 8;
    if (ph > 2.5 || ctx.alpha <= 0) return;
    final u = FsEase.inOut(ph / 2.5);
    final a = (light ? 0.2 : 0.14) * ctx.alpha;
    ctx.scoped(() {
      ctx.translate(FsEase.lerp(-600, w + 600, u), h / 2);
      ctx.rotate(0.35);
      ctx.canvas.drawRect(
        const Rect.fromLTWH(-200, -h * 1.2, 400, h * 2.4),
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = ui.Gradient.linear(
            const Offset(-200, 0),
            const Offset(200, 0),
            [
              const Color.fromRGBO(255, 250, 240, 0),
              Color.fromRGBO(255, 250, 240, a),
              const Color.fromRGBO(255, 250, 240, 0),
            ],
            const [0, 0.5, 1],
          ),
      );
    });
  }

  /// The engine's `beatGlints`: [n] four-point stars land on every beat.
  void beatGlints(
    FsCtx ctx,
    double t,
    double b,
    Rect area,
    bool light, {
    int n = 3,
  }) {
    final beat = (t / b + 1e-6).floor();
    for (var k = beat - 1; k <= beat; k++) {
      if (k < 0) continue;
      final lt = (t - k * b) / (0.45 * b);
      if (lt < 0 || lt > 1) continue;
      for (var j = 0; j < n; j++) {
        final x = area.left + fsRnd(['gl', k, j, 'x']) * area.width;
        final y = area.top + fsRnd(['gl', k, j, 'y']) * area.height;
        final s = (14 + fsRnd(['gl', k, j, 's']) * 22) * math.sin(math.pi * lt);
        if (s < 1) continue;
        ctx.scoped(() {
          ctx.translate(x, y);
          ctx.rotate(fsRnd(['gl', k, j]) * 0.6);
          if (light) {
            ctx.fillPath(
              _star(s * 1.35),
              const Color.fromRGBO(90, 130, 195, 0.7 * 0.55),
            );
          }
          ctx.fillPath(_star(s), const Color(0xFFFFFFFF));
        });
      }
    }
  }

  static Path _star(double s) => Path()
    ..moveTo(-s, 0)
    ..lineTo(-s * .12, -s * .12)
    ..lineTo(0, -s)
    ..lineTo(s * .12, -s * .12)
    ..lineTo(s, 0)
    ..lineTo(s * .12, s * .12)
    ..lineTo(0, s)
    ..lineTo(-s * .12, s * .12)
    ..close();

  /// The engine's `breathBloom`: every 8 beats from beat 3 of a bar, a
  /// cloud of breath grows from 150 to 350 px over 3 beats and fades.
  void breathBloom(FsCtx ctx, double t, double b, String seed, Rect area) {
    final fog = kit.images.texture(FsTexture.breathFog);
    if (fog == null) return;
    const p = 8;
    final k = (t / b / p).floor();
    for (var m = k - 1; m <= k; m++) {
      final t0 = (m * p + 2) * b;
      final lt = (t - t0) / (3 * b);
      if (lt < 0 || lt > 1) continue;
      final x = area.left + fsRnd([seed, m, 'x']) * area.width;
      final y = area.top + fsRnd([seed, m, 'y']) * area.height;
      final r = 150 + 200 * FsEase.out(FsEase.clamp(lt * 2.5));
      ctx.scoped(() {
        ctx.fade(math.sin(math.pi * math.pow(lt, 0.55)) * 0.55);
        ctx.drawImageRect(
          fog,
          Rect.fromLTWH(0, 0, fog.width.toDouble(), fog.height.toDouble()),
          Rect.fromLTWH(x - r, y - r * 0.8, r * 2, r * 1.6),
        );
      });
    }
  }

  /// The engine's `puff`: a small burst of powder at ([x], [y]) — [lt] 0→1.
  void puff(
    FsCtx ctx,
    String seed,
    double lt,
    double x,
    double y,
    double r,
    bool light, {
    double dirx = 0,
  }) {
    if (lt <= 0 || lt >= 1) return;
    final dot = kit.images.texture(FsTexture.flakeDot);
    final shade = kit.images.texture(FsTexture.flakeShade);
    if (dot == null || shade == null) return;
    final n = quality.count(26);
    final dx = <RSTransform>[], dr = <Rect>[], dc = <Color>[];
    final sx = <RSTransform>[], sr = <Rect>[], sc = <Color>[];
    for (var i = 0; i < n; i++) {
      final a = fsRnd([seed, i, 'a']) * 6.28;
      final d = r * (0.3 + 0.7 * fsRnd([seed, i, 'd'])) * FsEase.out(lt);
      final px = x + math.cos(a) * d * 1.5 + dirx * r * lt;
      final py = y + math.sin(a) * d * 0.55 - 20 * lt;
      final s = 3 + fsRnd([seed, i, 's']) * 8;
      if (light) {
        _add(
          sx,
          sr,
          sc,
          shade,
          px - s,
          py - s * 0.6,
          s * 2,
          (1 - lt) * 0.45 * ctx.alpha,
        );
      }
      _add(dx, dr, dc, dot, px - s, py - s, s * 2, (1 - lt) * 0.9 * ctx.alpha);
    }
    _atlas(ctx, shade, sx, sr, sc);
    _atlas(ctx, dot, dx, dr, dc);
  }
}

class _Flake {
  const _Flake({
    required this.r,
    required this.v,
    required this.y,
    required this.x,
    required this.sway,
    required this.a,
  });

  final double r;
  final double v;
  final double y;
  final double x;
  final double sway;
  final double a;
}
