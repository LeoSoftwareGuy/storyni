import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui';

import '../export/film_text_canvas.dart';
import '../../../domain/entities/wrap_up_first_snow.dart';
import 'fs_draw.dart';
import 'fs_motion.dart';
import 'fs_random.dart';
import 'fs_timeline.dart';
import 'fs_tokens.dart';

/// Which of the balloon's flights play (#544, spec §5) — the one switch.
///
/// [all]: a flight at every scene change, the opening's handoff and the
/// last flight in the ending. [daysAndEnds]: only the opening's handoff,
/// the flights into a day transition and the last one. [off]: none (the
/// opening's balloon then hangs there to the end of the opening).
enum FsFlightMode { all, daysAndEnds, off }

/// First Snow's motion switches. Change [flights] to limit the balloon
/// after testing on a phone; nothing else reads a flight setting.
abstract final class FsMotionSwitches {
  static const FsFlightMode flights = FsFlightMode.all;
}

/// The four themed transitions (spec §6), replacing the crossfades.
enum FsTransitionKind {
  gust(0.75, 0.75),
  frost(1, 1),
  breath(0.75, 1),
  shatter(0.25, 1.1);

  const FsTransitionKind(this.preBeats, this.postBeats);

  /// Beats before the cut / after it.
  final double preBeats;
  final double postBeats;
}

/// One transition: the cut falls on the new scene's first beat.
class FsTransition {
  const FsTransition({
    required this.k,
    required this.cut,
    required this.kind,
    required this.pre,
    required this.post,
    required this.dir,
    required this.seed,
  });

  /// The index of the scene it leads into.
  final int k;
  final double cut;
  final FsTransitionKind kind;

  /// Seconds before / after the cut.
  final double pre;
  final double post;
  final int dir;
  final String seed;
}

/// One flight of the frost-glass balloon (spec §5): a cubic Bézier from
/// [t0] to [t1].
class FsFlight {
  const FsFlight({
    required this.k,
    required this.t0,
    required this.t1,
    required this.r,
    required this.s0,
    required this.s1,
    required this.p,
    this.fade = false,
  });

  final int k;
  final double t0;
  final double t1;
  final double r;
  final double s0;
  final double s1;
  final bool fade;
  final List<Offset> p;

  Offset at(double u) {
    final m = 1 - u;
    return Offset(
      m * m * m * p[0].dx +
          3 * m * m * u * p[1].dx +
          3 * m * u * u * p[2].dx +
          u * u * u * p[3].dx,
      m * m * m * p[0].dy +
          3 * m * m * u * p[1].dy +
          3 * m * u * u * p[2].dy +
          u * u * u * p[3].dy,
    );
  }
}

/// The engine's `planMotion` (v2): the transitions between scenes, the
/// gusts (random ones plus a strong one in every gust transition) and the
/// balloon's flights — all from the timeline alone, so every frame is
/// still a pure function of film time.
class FsMotionPlan {
  FsMotionPlan._(this.transitions, this.gusts, this.flights);

  factory FsMotionPlan.forTimeline(
    FsTimeline timeline, {
    FsFlightMode flights = FsMotionSwitches.flights,
  }) {
    final sc = timeline.scenes;
    final b = timeline.beat.beat;
    final trans = <FsTransition>[];
    FsTransitionKind? last;
    for (var k = 1; k < sc.length; k++) {
      final kind = _pick(sc[k - 1].scene.type, sc[k].scene.type, last, k);
      last = kind;
      trans.add(
        FsTransition(
          k: k,
          cut: sc[k].start,
          kind: kind,
          pre: kind.preBeats * b,
          post: kind.postBeats * b,
          dir: k.isOdd ? 1 : -1,
          seed: 'tr$k',
        ),
      );
    }
    final gusts = FsGusts.forFilm(
      total: timeline.total,
      beat: b,
      transitions: [
        for (final x in trans)
          if (x.kind == FsTransitionKind.gust)
            FsGust(x.cut - x.pre, x.pre + x.post, x.dir, 900),
      ],
    );
    final all = <FsFlight>[];
    for (final x in trans) {
      if (sc[x.k].scene.type == WrapUpFsSceneType.ending) continue;
      final t0 = x.cut - 1.25 * b;
      final t1 = x.cut + 1.75 * b;
      if (x.k == 1) {
        all.add(
          FsFlight(
            k: 1,
            t0: t0,
            t1: t1,
            r: 210,
            s0: 1,
            s1: 0.45,
            p: [
              balloonHome,
              Offset(balloonHome.dx + 60, balloonHome.dy - 300),
              const Offset(FsFrame.width * .85, 260),
              const Offset(FsFrame.width + 220, 60),
            ],
          ),
        );
        continue;
      }
      final y0 = 380 + fsRnd(['fy', x.k]) * 700;
      final y1 = y0 - 150 - fsRnd(['fy1', x.k]) * 250;
      final xa = x.dir > 0 ? -200.0 : FsFrame.width + 200;
      final xb = x.dir > 0 ? FsFrame.width + 200 : -200.0;
      all.add(
        FsFlight(
          k: x.k,
          t0: t0,
          t1: t1,
          r: 82,
          s0: 0.85,
          s1: 1.05,
          p: [
            Offset(xa, y0),
            Offset(FsEase.lerp(xa, xb, .33), y0 - 220),
            Offset(FsEase.lerp(xa, xb, .66), y1 - 160),
            Offset(xb, y1),
          ],
        ),
      );
    }
    final end = sc.last;
    if (end.scene.type == WrapUpFsSceneType.ending) {
      all.add(
        FsFlight(
          k: sc.length - 1,
          t0: end.start + 2.5 * b,
          t1: end.start + 6.5 * b,
          r: 90,
          s0: 1,
          s1: 0.25,
          fade: true,
          p: const [
            Offset(230, 1560),
            Offset(300, 1100),
            Offset(620, 640),
            Offset(790, 420),
          ],
        ),
      );
    }
    final kept = switch (flights) {
      FsFlightMode.all => all,
      FsFlightMode.off => const <FsFlight>[],
      FsFlightMode.daysAndEnds => [
        for (final f in all)
          if (f.k == 1 ||
              f.k == sc.length - 1 &&
                  sc.last.scene.type == WrapUpFsSceneType.ending ||
              _isDay(sc[f.k].scene.type))
            f,
      ],
    };
    return FsMotionPlan._(trans, gusts, kept);
  }

  /// The balloon's home in the opening (spec §5).
  static const balloonHome = Offset(540, 690);

  static bool _isDay(WrapUpFsSceneType t) =>
      t == WrapUpFsSceneType.snowday || t == WrapUpFsSceneType.footprints;

  static const _reveals = {
    WrapUpFsSceneType.hero,
    WrapUpFsSceneType.frozen,
    WrapUpFsSceneType.pair,
  };

  /// The engine's `pickTransition`, in the spec's order: into a day
  /// transition → gust; out of a reveal → shatter; into a window, note,
  /// list or the ending → breath; into a reveal or the finale → frost;
  /// never the same twice in a row (then the cycle gust → breath → frost →
  /// shatter).
  static FsTransitionKind _pick(
    WrapUpFsSceneType prev,
    WrapUpFsSceneType next,
    FsTransitionKind? last,
    int k,
  ) {
    FsTransitionKind? pick;
    if (_isDay(next)) {
      pick = FsTransitionKind.gust;
    } else if (_reveals.contains(prev)) {
      pick = FsTransitionKind.shatter;
    } else if (const {
      WrapUpFsSceneType.window,
      WrapUpFsSceneType.note,
      WrapUpFsSceneType.list,
      WrapUpFsSceneType.ending,
    }.contains(next)) {
      pick = FsTransitionKind.breath;
    } else if (_reveals.contains(next) || next == WrapUpFsSceneType.finale) {
      pick = FsTransitionKind.frost;
    }
    if (pick == null || pick == last) {
      final cycle = const [
        FsTransitionKind.gust,
        FsTransitionKind.breath,
        FsTransitionKind.frost,
        FsTransitionKind.shatter,
      ].where((x) => x != last).toList();
      pick = cycle[k % cycle.length];
    }
    return pick;
  }

  final List<FsTransition> transitions;
  final FsGusts gusts;
  final List<FsFlight> flights;

  /// The transition running at [t], or null. [reduce]: every transition
  /// is a ½-beat crossfade, handled by the painter.
  FsTransition? at(double t) {
    for (final x in transitions) {
      if (t >= x.cut - x.pre && t < x.cut + x.post) return x;
    }
    return null;
  }

  /// When the opening's balloon hands over to its flight (scene-local
  /// seconds), or null while no flight takes it.
  double? openingFlyAt(FsTimeline timeline) {
    for (final f in flights) {
      if (f.k == 1) return f.t0 - timeline.scenes.first.start;
    }
    return null;
  }
}

/// The balloon's flights and the themed transitions (spec §5–6), drawn
/// over the film's scenes. A shatter needs the outgoing scene as it was
/// at the cut: it is recorded into a [Picture] once per transition and
/// replayed for every shard.
class FsTransitions {
  FsTransitions(this.kit, this.ambient);

  final FsKit kit;
  final FsAmbient ambient;

  /// The outgoing scene at its cut, by transition index (≤ 1 live).
  final _snapshots = <int, Picture>{};

  /// Lets go of a shatter's recorded scene once its transition is over
  /// (#642): the [Picture] holds the scene's photos, which the scene window
  /// has let go by then. Recorded again if the transition comes round.
  void release({int? except}) {
    if (_snapshots.isEmpty) return;
    for (final k in [..._snapshots.keys]) {
      if (k != except) _snapshots.remove(k)?.dispose();
    }
  }

  static const _w = FsFrame.width;
  static const _h = FsFrame.height;

  /// Draws the transition [x] at film time [t]. [drawA] / [drawB] draw the
  /// outgoing / incoming scene at a film time.
  void composite(
    FsCtx ctx,
    FsTransition x,
    double t,
    double b,
    void Function(FsCtx ctx, double t) drawA,
    void Function(FsCtx ctx, double t) drawB,
  ) {
    final u = (t - (x.cut - x.pre)) / (x.pre + x.post);
    release(except: x.k);
    switch (x.kind) {
      case FsTransitionKind.gust:
        _gust(ctx, x, t, u, drawA, drawB);
      case FsTransitionKind.frost:
        _frost(ctx, x, t, drawA, drawB);
      case FsTransitionKind.breath:
        _breath(ctx, x, t, drawA, drawB);
      case FsTransitionKind.shatter:
        _shatter(ctx, x, t, b, drawA, drawB);
    }
  }

  // ---------------------------------------------------------------- gust

  void _gust(
    FsCtx ctx,
    FsTransition x,
    double t,
    double u,
    void Function(FsCtx, double) drawA,
    void Function(FsCtx, double) drawB,
  ) {
    drawA(ctx, t);
    final e = FsEase.lerp(-420, _w + 420, FsEase.inOut(FsEase.clamp(u)));
    final ex = x.dir > 0 ? e : _w - e;
    // The new scene, behind a moving feathered edge.
    ctx.layer(FsFrame.rect, () {
      drawB(ctx, t);
      ctx.canvas.drawRect(
        FsFrame.rect,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            Offset(ex - x.dir * 260, 0),
            Offset(ex + x.dir * 60, 0),
            const [Color(0xFF000000), Color(0x00000000)],
          ),
      );
    });
    final band = math.sin(math.pi * FsEase.clamp(u));
    final fog = kit.images.texture(FsTexture.breathFog);
    if (fog != null) {
      ctx.scoped(() {
        ctx.fade(.85 * band);
        for (var i = 0; i < 9; i++) {
          final yy = i / 8 * _h + math.sin(t * 3 + i) * 40;
          ctx.drawImageRect(
            fog,
            Rect.fromLTWH(0, 0, fog.width.toDouble(), fog.height.toDouble()),
            Rect.fromLTWH(ex - 260, yy - 260, 520, 520),
          );
        }
      });
    }
    ambient.streaks(
      ctx,
      t - x.cut + x.pre,
      x.dir,
      band,
      true,
      x.seed,
      n: ambient.quality.count(26),
    );
  }

  // --------------------------------------------------------------- frost

  /// The fern frost over a pale haze, [p] 0–1 (the engine's `frostLayer`).
  void _frostLayer(FsCtx ctx, double p) {
    ctx.scoped(() {
      ctx.fade(.92 * FsEase.clamp(p * 1.2));
      ctx.fillRect(FsFrame.rect, const Color(0xFFE4EDF6));
    });
    final fern = kit.images.texture(FsTexture.frostFull);
    if (fern != null) {
      ctx.scoped(() {
        ctx.fade(.8 * FsEase.clamp(p * 1.4));
        ctx.drawImageRect(
          fern,
          Rect.fromLTWH(0, 0, fern.width.toDouble(), fern.height.toDouble()),
          FsFrame.rect,
        );
      });
    }
  }

  void _frost(
    FsCtx ctx,
    FsTransition x,
    double t,
    void Function(FsCtx, double) drawA,
    void Function(FsCtx, double) drawB,
  ) {
    if (t < x.cut) {
      drawA(ctx, t);
      final p = FsEase.inOut(FsEase.seg(t, x.cut - x.pre, x.cut));
      // Grows from the edges inward: the frost is kept where the radial
      // gradient is opaque, which closes in on the centre.
      ctx.layer(FsFrame.rect, () {
        _frostLayer(ctx, p);
        final r0 = (1 - p) * 1000;
        ctx.canvas.drawRect(
          FsFrame.rect,
          Paint()
            ..blendMode = BlendMode.dstIn
            ..shader = ui.Gradient.radial(
              const Offset(_w / 2, _h / 2),
              r0 + 420,
              const [Color(0x00000000), Color(0xFF000000)],
              [r0 / (r0 + 420), 1],
            ),
        );
      });
      return;
    }
    drawB(ctx, t);
    final melt = FsEase.out(FsEase.seg(t, x.cut, x.cut + x.post));
    // Melts from the centre outward.
    ctx.layer(FsFrame.rect, () {
      _frostLayer(ctx, 1);
      final r0 = melt * 1300;
      ctx.canvas.drawRect(
        FsFrame.rect,
        Paint()
          ..blendMode = BlendMode.dstOut
          ..shader = ui.Gradient.radial(
            const Offset(_w / 2, _h * .45),
            r0 + 380,
            const [Color(0xFF000000), Color(0x00000000)],
            [r0 / (r0 + 380), 1],
          ),
      );
    });
    for (var i = 0; i < 14; i++) {
      final px = fsRnd([x.seed, i]) * _w;
      final y0 = fsRnd([x.seed, i, 'y']) * _h * .7;
      final l = melt * (200 + fsRnd([x.seed, i, 'l']) * 500);
      ctx.strokePath(
        Path()
          ..moveTo(px, y0)
          ..lineTo(px + 3, y0 + l),
        Color.fromRGBO(235, 243, 250, .5 * (1 - melt)),
        6,
      );
    }
  }

  // -------------------------------------------------------------- breath

  void _breath(
    FsCtx ctx,
    FsTransition x,
    double t,
    void Function(FsCtx, double) drawA,
    void Function(FsCtx, double) drawB,
  ) {
    final before = t < x.cut;
    final fogA = before
        ? FsEase.inCubic(FsEase.seg(t, x.cut - x.pre, x.cut)) // E.in
        : 1 - FsEase.out(FsEase.seg(t, x.cut, x.cut + x.post));
    before ? drawA(ctx, t) : drawB(ctx, t);
    final s = FsEase.seg(t, x.cut, x.cut + x.post);
    final r = before ? FsEase.lerp(200, 1700, fogA) : 1700 + 300 * s;
    final yy = before ? _h * .85 : _h * .85 - 200 * s;
    ctx.scoped(() {
      ctx.fade(math.min(1, fogA * 1.15));
      ctx.scoped(() {
        ctx.fade(fogA * .75);
        ctx.fillRect(FsFrame.rect, const Color(0xFFECF2F8));
      });
      final fog = kit.images.texture(FsTexture.breathFog);
      if (fog == null) return;
      for (var i = 0; i < 4; i++) {
        ctx.drawImageRect(
          fog,
          Rect.fromLTWH(0, 0, fog.width.toDouble(), fog.height.toDouble()),
          Rect.fromLTWH(_w / 2 - r + (i - 1.5) * 120, yy - r, r * 2, r * 2),
        );
      }
    });
  }

  // ------------------------------------------------------------- shatter

  void _shatter(
    FsCtx ctx,
    FsTransition x,
    double t,
    double b,
    void Function(FsCtx, double) drawA,
    void Function(FsCtx, double) drawB,
  ) {
    final cs = FsCracks.of(
      x.seed,
      _w * (.4 + fsRnd([x.seed, 'cx']) * .2),
      _h * (.35 + fsRnd([x.seed, 'cy']) * .3),
      1500,
    );
    if (t < x.cut) {
      drawA(ctx, t);
      kit.drawCracks(ctx, cs, FsEase.out(FsEase.seg(t, x.cut - x.pre, x.cut)));
      return;
    }
    drawB(ctx, t);
    // The old frame at its cut, recorded once.
    final snap = _snapshots.putIfAbsent(x.k, () {
      final rec = PictureRecorder();
      final c = FsCtx(FilmTextCanvas.recording(rec, FsFrame.rect));
      c.fillRect(FsFrame.rect, FsColors.base);
      drawA(c, x.cut);
      return rec.endRecording();
    });
    final sp = FsEase.seg(t, x.cut, x.cut + x.post);
    for (final (i, s) in cs.shards.indexed) {
      final d = FsEase.clamp(
        sp * 1.3 - s.ring * .12 - fsRnd([x.seed, i]) * .12,
      );
      if (d >= 1) continue;
      final g = FsEase.inCubic(d);
      final scx = (s.poly[0].dx + s.poly[2].dx) / 2;
      final scy = (s.poly[0].dy + s.poly[2].dy) / 2;
      ctx.scoped(() {
        ctx.fade(1 - d * d);
        ctx.translate(
          scx + (scx - cs.cx) * .6 * g + s.vx * 120 * g,
          scy + (scy - cs.cy) * .3 * g + 1500 * g * g,
        );
        ctx.rotate(s.vr * g * 1.4);
        ctx.translate(-scx, -scy);
        final poly = Path()..addPolygon(s.poly, true);
        ctx.layer(poly.getBounds().inflate(4), () {
          ctx.canvas.clipPath(poly);
          ctx.canvas.drawPicture(snap);
        });
        ctx.strokePath(poly, const Color.fromRGBO(255, 255, 255, .9), 2.5);
      });
    }
    final fl = 1 - FsEase.seg(t, x.cut, x.cut + .25 * b);
    if (fl > 0) {
      ctx.fillRect(FsFrame.rect, Color.fromRGBO(240, 246, 252, .4 * fl));
    }
  }

  // ------------------------------------------------------------- flights

  /// The engine's `drawFlight`: the balloon at film time [t].
  void flight(FsCtx ctx, FsFlight f, double t, double b, bool light) {
    final u = FsEase.clamp((t - f.t0) / (f.t1 - f.t0));
    if (u <= 0 || u >= 1) return;
    final e = FsEase.inOut(u);
    final q = f.at(e);
    final q2 = f.at(math.min(1, e + .01));
    final tilt = math.atan2(q2.dy - q.dy, q2.dx - q.dx);
    final s =
        f.r * FsEase.lerp(f.s0, f.s1, e) * (1 + .12 * math.sin(math.pi * u));
    final a = f.fade ? FsEase.clamp(math.min(u * 6, (1 - u) * 4)) : 1.0;
    // The ember trail.
    for (var i = 1; i <= 6; i++) {
      final qq = f.at(math.max(0, e - i * .018));
      ctx.fillCircle(
        Offset(qq.dx, qq.dy + s * .8),
        3 + (6 - i) * .6,
        Color.fromRGBO(255, 210, 150, .35 * a * (1 - i / 7)),
      );
    }
    ctx.scoped(() {
      ctx.fade(a);
      ctx.translate(q.dx, q.dy);
      ctx.rotate(.06 * math.sin(t * 2.1) + math.cos(tilt) * .1);
      // A soft navy shadow below it.
      ctx.scoped(() {
        ctx.fade(light ? .35 : .2);
        ctx.canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(10, 18),
            width: s * 1.6,
            height: s * 2,
          ),
          Paint()
            ..color = ctx.tint(const Color(0xFF1E3157))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      });
      kit.balloon(
        ctx,
        0,
        0,
        s,
        FsBalloon.glass,
        t,
        glow: 1.2 + .6 * FsPulse.pulse(t, b, 3),
      );
      if (light) {
        ctx.strokePath(
          FsKit.balloonOutline(s),
          const Color.fromRGBO(30, 50, 90, .35),
          2,
        );
      }
    });
  }
}
