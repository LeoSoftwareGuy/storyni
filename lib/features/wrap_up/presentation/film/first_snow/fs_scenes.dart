import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui';

import '../../../domain/entities/wrap_up_first_snow.dart';
import 'first_snow_story.dart';
import 'fs_draw.dart';
import 'fs_motion.dart';
import 'fs_random.dart';
import 'fs_text.dart';
import 'fs_tokens.dart';

/// First Snow's scenes (#508, spec §5): the engine's plate renderers, each
/// a pure function of the scene's local time [t] (s) and the beat [b].
/// Coordinates are the 1080 × 1920 frame's; slots come from [FsSlots].
/// Under [reduce] (spec §9) nothing drifts, pushes, turns or shakes, ice
/// only fades, and snow falls at half speed; order and timing stay.
///
/// The design review's fixes (#508): the hero's small-caps title and
/// counter sit on a navy band (≥ 4.5:1), the opening's dates on a soft
/// dark band, the ending's words on the clean snow right of the trail, and
/// the note page's drips stop short of its words.
class FsScenes {
  FsScenes(this.kit, this.ambient);

  final FsKit kit;

  /// The v2 ambient layer (#544).
  final FsAmbient ambient;

  /// The film time of the scene being drawn (the scenes' local `t` plus
  /// its start): the ambient layer and gusts run on it. Set by [draw].
  double _time = 0;

  /// Scene-local seconds at which the opening's balloon hands over to its
  /// first flight (null: no flight takes it, it stays). Set by the painter.
  double? openingFlyAt;

  FsText get _text => kit.text;

  static const double w = FsFrame.width;
  static const double h = FsFrame.height;

  static double _seg(double t, double a, double b) => FsEase.seg(t, a, b);

  void draw(
    FsCtx ctx,
    FirstSnowStory film,
    FsScene sc,
    int idx,
    double t,
    double b, {
    required double time,
    bool reduce = false,
  }) {
    _time = time;
    final s = (
      film: film,
      sc: sc,
      idx: idx,
      t: math.max(0.0, t),
      b: b,
      reduce: reduce,
    );
    switch (sc.type) {
      case WrapUpFsSceneType.opening:
        _opening(ctx, s);
      case WrapUpFsSceneType.list:
        _list(ctx, s);
      case WrapUpFsSceneType.snowday:
        _snowday(ctx, s);
      case WrapUpFsSceneType.footprints:
        _footprints(ctx, s);
      case WrapUpFsSceneType.hero:
        _hero(ctx, s);
      case WrapUpFsSceneType.frozen:
        _frozen(ctx, s);
      case WrapUpFsSceneType.pair:
        _pair(ctx, s);
      case WrapUpFsSceneType.scattered:
        _scattered(ctx, s);
      case WrapUpFsSceneType.icicle:
        _icicle(ctx, s);
      case WrapUpFsSceneType.strip:
        _strip(ctx, s);
      case WrapUpFsSceneType.window:
        _window(ctx, s);
      case WrapUpFsSceneType.note:
        _note(ctx, s);
      case WrapUpFsSceneType.warm:
        _warm(ctx, s);
      case WrapUpFsSceneType.finale:
        _finale(ctx, s);
      case WrapUpFsSceneType.ending:
        _ending(ctx, s);
    }
  }

  /// Where the glass balloon hangs in the opening (spec §5).
  static const _balloonHome = Offset(540, 690);

  FsCam _cam(_S s) => FsCamera.of(s.sc.type, s.t, s.sc.beats * s.b, _time, s.b);

  ui.Image? _photo(FsPhoto p) => kit.images.photo(p.id);

  /// The finale's tiles draw their own small decode (#642).
  ui.Image? _finalePhoto(FsPhoto p) => kit.images.finalePhoto(p.id);

  // ------------------------------------------------------- v2 motion (#544)

  /// The engine's `popText`: [draw] pops in (scale 1.18 → 1, fading in)
  /// at ([x], [y]); [lt] is beats since it started.
  void _pop(FsCtx ctx, double lt, double x, double y, void Function() draw) {
    if (lt <= 0) return;
    final k = 1 + 0.18 * (1 - FsEase.out(FsEase.clamp(lt / 0.5)));
    ctx.scoped(() {
      ctx.fade(FsEase.clamp(lt * 3));
      ctx.translate(x, y);
      ctx.scale(k);
      ctx.translate(-x, -y);
      draw();
    });
  }

  /// The footprint trail's reach at [t]: footsteps land in pairs on every
  /// half beat (the engine's `trailProgress`).
  static double _trailProgress(double t, double b, double beats) {
    final hb = math.max(0.0, t / (b / 2) - 1);
    final k = hb.floorToDouble();
    final n = math.max(1.0, (beats - 1.5) * 2);
    return FsEase.clamp((k + FsEase.out(FsEase.clamp((hb - k) / 0.35))) / n);
  }

  /// Frame 05 with the trail stamped in up to [p] (the engine's
  /// `drawTrail`).
  void _drawTrail(FsCtx ctx, double p) {
    kit.plate(ctx, FsPlate.p05Clean);
    final pts = FsKit.trailPts(p);
    final trail = kit.images.plate(FsPlate.p05Trail);
    if (p <= 0 || trail == null || pts.length < 2) return;
    ctx.layer(FsFrame.rect, () {
      final path = Path()..moveTo(pts[0].dx, pts[0].dy);
      for (final q in pts.skip(1)) {
        path.lineTo(q.dx, q.dy);
      }
      ctx.strokePath(
        path,
        const Color(0xFF000000),
        120,
        cap: StrokeCap.round,
        join: StrokeJoin.round,
      );
      ctx.drawImageRect(
        trail,
        Rect.fromLTWH(0, 0, trail.width.toDouble(), trail.height.toDouble()),
        FsFrame.rect,
        blend: BlendMode.srcIn,
      );
    });
  }

  /// A day transition under v2 motion (spec §7): footsteps stamp in on
  /// the half beats with a powder puff at the trail head, the day is
  /// pressed in with a pop, places pop beside the trail; the camera tilts
  /// up along it. False when v2 doesn't apply (Reduce Motion, plates).
  bool _dayV2(FsCtx ctx, _S s, {required bool multi}) {
    final (:sc, :t, :b, :reduce, :idx, film: _) = s;
    if (reduce ||
        kit.images.plate(FsPlate.p05Clean) == null ||
        kit.images.plate(FsPlate.p05Trail) == null) {
      return false;
    }
    final cam = _cam(s);
    final p = _trailProgress(t, b, sc.beats);
    FsCamera.withCam(ctx, cam, 1, () {
      _drawTrail(ctx, p);
      final head = FsKit.trailPts(math.max(0.001, p)).last;
      final hb = t / (b / 2) - 1;
      if (hb > 0) {
        ambient.puff(
          ctx,
          'tp${hb.floor()}',
          FsEase.clamp((hb - hb.floor()) / 0.8),
          head.dx,
          head.dy,
          50,
          true,
        );
      }
      kit.sparkle(ctx, _time, 'd5', n: 50);
      final lab = sc.big ?? '';
      if (lab.isNotEmpty) {
        final isDay = RegExp(r'\d').hasMatch(lab);
        final lt = (t - 0.5 * b) / b;
        _pop(ctx, lt, 260, 280, () {
          _text.pressedBlock(
            ctx,
            lab,
            120,
            320,
            isDay ? 600 : 860,
            isDay ? 124 : 104,
            64,
            2,
            FsAlign.left,
          );
        });
        ambient.puff(ctx, 'dl$idx', lt, 280, 300, 160, true);
      }
      if (multi) {
        final names = [for (final n in sc.places) ?n];
        final first = sc.places.isEmpty ? null : sc.places.first;
        if (first != null) {
          _text.pressedBlock(
            ctx,
            first,
            180,
            1812,
            600,
            78,
            48,
            1,
            FsAlign.left,
          );
        }
        final mids = names.length < 2
            ? <String>[]
            : names.sublist(first != null ? 1 : 0, names.length - 1);
        final last = names.isEmpty ? null : names.last;
        for (final (i, nm) in mids.indexed) {
          final f = (i + 1) / (mids.length + 1) * 0.9;
          if (p < f) continue;
          final q = FsKit.trailPts(f).last;
          _pop(ctx, (p - f) * 6, q.dx + 70, q.dy, () {
            _text.pressedBlock(
              ctx,
              nm,
              q.dx + 70,
              q.dy + 20,
              520,
              62,
              40,
              1,
              FsAlign.left,
            );
          });
        }
        if (last != null && last != first && p > 0.85) {
          _pop(ctx, (p - 0.85) * 5, 760, 790, () {
            _text.pressedBlock(
              ctx,
              last,
              760,
              790,
              300,
              80,
              44,
              2,
              FsAlign.left,
            );
          });
        }
        final small = sc.small;
        if (small != null) {
          _pop(ctx, (t - 1.3 * b) / b, 124, 410, () {
            final f = _text.fit(small, FsFont.serif, 560, 2, 56, 40);
            for (final (i, l) in f.lines.indexed) {
              _text.line(
                ctx,
                l,
                FsFont.serif,
                f.size,
                FsColors.ink,
                124,
                410 + i * f.size * 1.1,
              );
            }
          });
        }
      } else {
        final small = sc.small;
        if (small != null) {
          final lt = (t - 1.3 * b) / b;
          _pop(ctx, lt, 600, 800, () {
            _text.pressedBlock(
              ctx,
              small,
              600,
              800,
              440,
              68,
              44,
              2,
              FsAlign.left,
            );
          });
          ambient.puff(ctx, 'ds$idx', lt, 700, 790, 140, true);
        }
      }
    });
    ambient.draw(ctx, sc.type, _time, b, cam);
    return true;
  }

  /// The engine's `slideIn`: a print travelling from [from] to [to]
  /// (x, y, rotation) over [dur] s from [t0], easing out; `u` is 0 → 1.
  static ({double x, double y, double r, double u}) _slideIn(
    double t,
    double t0,
    double dur,
    List<double> from,
    List<double> to,
  ) {
    final u = FsEase.clamp((t - t0) / dur);
    final e = FsEase.out(u);
    return (
      x: FsEase.lerp(from[0], to[0], e),
      y: FsEase.lerp(from[1], to[1], e),
      r: FsEase.lerp(from[2], to[2], e),
      u: u,
    );
  }

  /// The engine's `groove`: the soft track a sliding print leaves in the
  /// snow, fading over 3 beats ([lt] is beats since it started).
  void _groove(
    FsCtx ctx,
    List<double> from,
    ({double x, double y, double r, double u}) pos,
    double lt,
    double width,
  ) {
    if (lt <= 0 || lt > 3 || ctx.alpha <= 0) return;
    ctx.canvas.drawPath(
      Path()
        ..moveTo(
          FsEase.lerp(from[0], pos.x, 0.35),
          FsEase.lerp(from[1], pos.y, 0.35),
        )
        ..lineTo(pos.x, pos.y),
      ctx.strokePaint(
        Color.fromRGBO(70, 95, 140, 0.22 * (1 - lt / 3)),
        width,
        cap: StrokeCap.round,
      )..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
  }

  /// A paper print on the snow, centred on the origin (`paperPrint`).
  void _paperPrint(FsCtx ctx, ui.Image? im, double pw, double ph, double bd) {
    ctx.fillRect(
      Rect.fromLTWH(-pw / 2, -ph / 2, pw, ph),
      FsColors.printPaper,
      shadow: const FsShadow(Color.fromRGBO(40, 60, 100, 0.3), 26, dy: 12),
    );
    kit.cover(ctx, im, -pw / 2 + bd, -ph / 2 + bd, pw - 2 * bd, ph - 2 * bd);
  }

  /// `strip2`: a label strip dropping in by 30 px as [a] goes 0 → 1.
  void _dropStrip(FsCtx ctx, FsQuad st, String label, double a) {
    if (a <= 0 || label.isEmpty) return;
    ctx.scoped(() {
      ctx.fade(a);
      ctx.translate(0, (1 - FsEase.out(a)) * 30);
      ctx.fillRect(
        Rect.fromLTWH(st.cx - st.w / 2, st.cy - st.h / 2, st.w, st.h),
        FsColors.labelPaper,
        shadow: const FsShadow(Color.fromRGBO(30, 50, 90, 0.18), 10, dy: 3),
      );
      // One line on the strip, two smaller ones before anything is cut.
      final f = _text.fit(label, FsFont.mono, st.w - 30, 2, 30, 20);
      final lh = f.size * 1.05;
      final y0 = st.cy + 1 - (f.lines.length - 1) * lh / 2;
      for (final (k, l) in f.lines.indexed) {
        _text.line(
          ctx,
          l,
          FsFont.mono,
          f.size,
          FsColors.labelInk,
          st.cx,
          y0 + k * lh,
          align: FsAlign.center,
          baseline: FsBaseline.middle,
        );
      }
    });
  }

  // v2 pair (spec §7): both prints slide in across the snow and land with
  // a puff; the frozen one cracks from b2.5 and is clear by b3.5.
  bool _pairV2(FsCtx ctx, _S s) {
    final (:sc, :t, :b, :reduce, :idx, film: _) = s;
    if (reduce || kit.images.plate(FsPlate.p03Single) == null) return false;
    final cam = _cam(s);
    final crack = 2.5 * b;
    final sh = 2.9 * b;
    FsCamera.withCam(ctx, cam, 1, () => kit.plate(ctx, FsPlate.p03Single));
    FsCamera.withCam(ctx, cam, 1.12, () {
      for (final (i, p) in sc.photos.take(2).indexed) {
        final q = FsQuad.of(FsSlots.pair[i]);
        final land = (0.75 + i * 0.75) * b;
        final from = i == 1
            ? [w + 420, q.cy + 180, 0.45]
            : [-420.0, q.cy + 140, -0.5];
        final pos = _slideIn(t, land - 0.7 * b, 0.7 * b, from, [
          q.cx,
          q.cy,
          i == 1 ? 0.012 : -0.012,
        ]);
        if (pos.u <= 0) continue;
        _groove(ctx, from, pos, (t - land + 0.7 * b) / b, q.w * 0.8);
        final ice = i == sc.frozenIdx;
        ctx.scoped(() {
          ctx.translate(pos.x, pos.y);
          ctx.rotate(pos.r);
          _paperPrint(ctx, _photo(p), q.w, q.h, 14);
          if (ice) {
            kit.iceSlab(
              ctx,
              p.id,
              -q.w / 2,
              -q.h / 2,
              q.w,
              q.h,
              seed: 'pr$idx',
              crack: _seg(t, crack, sh),
              shatter: _seg(t, sh, sh + 0.6 * b),
              ix: 0.5,
              iy: 0.5,
            );
          }
        });
        if (ice && t > sh) {
          kit.shardsOnSnow(
            ctx,
            'ps$idx',
            q.cx - q.w / 2,
            q.cy + q.h / 2 + 70,
            q.w,
            (t - sh) / b,
            _time,
          );
        }
        ambient.puff(
          ctx,
          'pp$idx$i',
          (t - land) / (1.1 * b),
          q.cx + (i == 1 ? -1 : 1) * q.w * 0.3,
          q.cy + q.h / 2,
          170,
          true,
          dirx: i == 1 ? -1 : 1,
        );
        _dropStrip(
          ctx,
          FsQuad.of(FsSlots.pairStrips[i]),
          p.captionOrTime,
          ice ? _seg(t, sh, sh + 0.5 * b) : _seg(t, land, land + 0.5 * b),
        );
      }
    });
    ambient.draw(ctx, sc.type, _time, b, cam);
    final line = sc.line;
    if (line != null) {
      kit.lineBand(
        ctx,
        line,
        _seg(t, sh + 0.6 * b, sh + 1.6 * b),
        FsBand.snow,
        1560,
      );
    }
    return true;
  }

  // v2 frozen photo: slides in (lands b1), frost b1–1.8, crack b1.8–2.2,
  // clear by b2.8; its label strip lands with the reveal.
  bool _frozenV2(FsCtx ctx, _S s) {
    final (:sc, :t, :b, :reduce, :idx, film: _) = s;
    if (reduce || kit.images.plate(FsPlate.p03Single) == null) return false;
    final cam = _cam(s);
    final p = sc.photos.first;
    final im = _photo(p);
    final ar = kit.aspectOf(im);
    final pw0 = ar > 1 ? 840.0 : 640.0;
    final ph0 = math.min(1000.0, pw0 / ar);
    final pw = pw0 + 32;
    final ph = ph0 + 32;
    const cx = w / 2;
    const cy = 830.0;
    final land = b;
    final crack = 1.8 * b;
    final sh = 2.2 * b;
    FsCamera.withCam(ctx, cam, 1, () => kit.plate(ctx, FsPlate.p03Single));
    FsCamera.withCam(ctx, cam, 1.12, () {
      final from = [w + 520, cy + 420, 0.55];
      final pos = _slideIn(t, 0, land, from, [cx, cy, -0.015]);
      _groove(ctx, from, pos, t / b, pw * 0.8);
      final box = Rect.fromLTWH(-pw0 / 2, -ph0 / 2, pw0, ph0);
      ctx.scoped(() {
        ctx.translate(pos.x, pos.y);
        ctx.rotate(pos.r);
        _paperPrint(ctx, im, pw, ph, 16);
        if (t < crack) _creep(ctx, box, _seg(t, land, crack));
        kit.iceSlab(
          ctx,
          p.id,
          box.left,
          box.top,
          pw0,
          ph0,
          seed: 'fz$idx',
          crack: _seg(t, crack, sh),
          shatter: _seg(t, sh, sh + 0.6 * b),
          frost: _seg(t, land * 0.6, crack),
        );
      });
      ambient.puff(
        ctx,
        'fzp$idx',
        (t - land) / (1.1 * b),
        cx + pw * 0.3,
        cy + ph / 2,
        220,
        true,
        dirx: -1,
      );
      if (t > sh) {
        kit.shardsOnSnow(
          ctx,
          'fs$idx',
          cx - pw0 / 2,
          cy + ph / 2 + 10,
          pw0,
          (t - sh) / b,
          _time,
        );
      }
      // The label strip: the caption, else the time (never empty).
      final la = _seg(t, sh + 0.2 * b, sh + 0.7 * b);
      if (la > 0 && p.captionOrTime.isNotEmpty) {
        ctx.scoped(() {
          ctx.fade(la);
          ctx.translate(0, (1 - FsEase.out(la)) * 40);
          kit.labelStrip(
            ctx,
            cx - pw / 2,
            cy + ph / 2 + 50,
            pw,
            p.captionOrTime,
          );
        });
      }
    });
    ambient.draw(ctx, sc.type, _time, b, cam);
    final line = sc.line;
    if (line != null) {
      kit.lineBand(
        ctx,
        line,
        _seg(t, sh + 0.6 * b, sh + 1.6 * b),
        FsBand.snow,
        cy + ph / 2 + 170,
      );
    }
    return true;
  }

  // v2 scattered: each print flies in from outside and slides across the
  // snow, landing on a beat with a puff and a groove.
  bool _scatteredV2(FsCtx ctx, _S s) {
    final (:sc, :t, :b, :reduce, :idx, film: _) = s;
    if (reduce) return false;
    final cam = _cam(s);
    FsCamera.withCam(ctx, cam, 1, () {
      kit.snowSurface(ctx, 'day', 2);
      kit.sparkle(ctx, _time, 'scs', n: 70);
    });
    final n = sc.photos.length;
    final layout = FsSlots.scattered[n] ?? FsSlots.scattered[6]!;
    final pw = n >= 5 ? 440.0 : 470.0;
    FsCamera.withCam(ctx, cam, 1.3, () {
      for (final (i, p) in sc.photos.take(layout.length).indexed) {
        final land = (1 + i) * b;
        final slot = layout[i];
        final tx = slot.x * w;
        final ty = slot.y * h;
        final tr = slot.rot;
        final side = i % 3 == 0
            ? -1
            : i % 3 == 1
            ? 1
            : 0;
        final from = side != 0
            ? [tx + side * 900, ty + 260, tr + side * 0.7]
            : [tx + 200, h + 450, tr - 0.6];
        final pos = _slideIn(t, land - 0.8 * b, 0.8 * b, from, [tx, ty, tr]);
        if (pos.u <= 0) continue;
        _groove(ctx, from, pos, (t - land + 0.8 * b) / b, pw * 0.7);
        kit.print(
          ctx,
          _photo(p),
          pos.x,
          pos.y,
          pw,
          pos.r,
          caption: p.captionOrTime,
          capSize: 54,
          shadow: 18 + 18 * (1 - pos.u),
          flakes: t - land,
          flakeSeed: 'sc$idx$i',
        );
        ambient.puff(
          ctx,
          'scp$idx$i',
          (t - land) / (1.1 * b),
          tx - side * pw * 0.4,
          ty + pw * 0.5,
          150,
          true,
          dirx: -side.toDouble(),
        );
      }
    });
    ambient.draw(ctx, sc.type, _time, b, cam);
    final line = sc.line;
    if (line != null) {
      kit.lineBand(
        ctx,
        line,
        _seg(t, (n + 1) * b, (n + 2) * b),
        FsBand.snow,
        1760,
      );
    }
    return true;
  }

  // v2 icicle line: the print-free plate, only the n prints, each dropped
  // onto its own peg and swinging like a pendulum (gusts push them).
  bool _icicleV2(FsCtx ctx, _S s) {
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    if (reduce || kit.images.plate(FsPlate.p08Bare) == null) return false;
    final cam = _cam(s);
    final shown = sc.photos.take(5).toList();
    final n = shown.length;
    const sp = 340.0;
    const lineY = 823.0;
    final amp = n >= 5
        ? 190.0
        : n == 4
        ? 110.0
        : 40.0;
    final u = FsEase.sine(FsEase.clamp(t / (sc.beats * b)));
    final panX = FsEase.lerp(amp, -amp, u);
    FsCamera.withCam(ctx, cam.withX(panX * 0.35), 1, () {
      kit.plate(ctx, FsPlate.p08Bare);
      kit.gradV(ctx, 560, 760, const [
        (0, Color.fromRGBO(214, 228, 240, 0)),
        (0.5, Color.fromRGBO(214, 228, 240, 0.55)),
        (1, Color.fromRGBO(214, 228, 240, 0)),
      ], const Rect.fromLTWH(-200, 560, w + 400, 200));
      for (final (i, tip) in FsSlots.tips.indexed) {
        final per = 1.8 + fsRnd(['tip', i]) * 2.6;
        final ph = (_time + fsRnd(['tph', i]) * per) % per;
        if (ph >= 1.1) continue;
        final at = FsFrame.at(tip);
        ctx.fillPath(
          Path()..addOval(
            Rect.fromCenter(
              center: Offset(at.dx, at.dy + 6 + 1100 * ph * ph * 0.5),
              width: 12,
              height: 22,
            ),
          ),
          Color.fromRGBO(235, 245, 255, FsEase.clamp(1 - ph / 1.1) * 0.85),
        );
      }
      kit.sparkle(
        ctx,
        _time,
        'ics',
        n: 24,
        area: const Rect.fromLTWH(0, 30, w, 620),
      );
    });
    final g = ambient.gusts.env(_time);
    FsCamera.withCam(ctx, cam.withX(panX), 1, () {
      final x0 = w / 2 - (n - 1) * sp / 2;
      double px(int i) => x0 + i * sp;
      const sag = 26.0;
      final line = Path()..moveTo(-600, lineY - 30);
      for (var i = 0; i < n; i++) {
        line.quadraticBezierTo(px(i) - sp / 2, lineY + sag, px(i), lineY);
      }
      line.quadraticBezierTo(
        px(n - 1) + sp / 2,
        lineY + sag,
        w + 600,
        lineY - 30,
      );
      ctx.strokePath(line, const Color(0xFF9A7B58), 3.4);
      for (final (i, p) in shown.indexed) {
        final land = (0.5 + i * 0.75) * b;
        final lt = t - land;
        if (lt < -0.45 * b) continue;
        var yoff = 0.0;
        double ang;
        if (lt < 0) {
          final u2 = 1 + lt / (0.45 * b);
          yoff = -520 * (1 - FsEase.inCubic(u2));
          ang = i.isOdd ? 0.2 : -0.2;
        } else {
          final th0 = i.isOdd ? 0.3 : -0.3;
          ang =
              th0 * math.exp(-0.9 * lt) * math.cos(2 * math.pi * lt / 1.15) +
              0.035 * math.sin(_time * 1.3 + i * 1.7) +
              (g != null ? 0.14 * g.e * g.dir : 0);
        }
        ctx.scoped(() {
          ctx.translate(px(i), lineY + yoff);
          ctx.rotate(ang);
          kit.print(
            ctx,
            _photo(p),
            0,
            268,
            300,
            0,
            caption: p.captionOrTime,
            capSize: 44,
            shadow: 18,
          );
          // The peg: the pivot the print hangs from.
          ctx.fillPath(
            Path()..addRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(-14, -50, 28, 92),
                const Radius.circular(5),
              ),
            ),
            const Color(0xFFA88560),
          );
          ctx.fillRect(
            const Rect.fromLTWH(-2, -46, 4, 84),
            const Color.fromRGBO(0, 0, 0, 0.22),
          );
        });
      }
    });
    ambient.draw(ctx, sc.type, _time, b, cam);
    final line = sc.line;
    if (line != null) {
      kit.lineBand(ctx, line, _seg(t, 1.5 * b, 2.5 * b), FsBand.blue, 1520);
    }
    return true;
  }

  // v2 film strip: the film runs through the windows, advancing one frame
  // on every step (0.75 b, or 0.5 b from 9 photos); frames beyond the
  // photos stay frosted. The light leak pulses on every beat.
  bool _stripV2(FsCtx ctx, _S s) {
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    if (reduce) return false;
    final cam = _cam(s);
    final n = sc.photos.length;
    final sB = (n >= 5 ? 0.5 : 0.75) * b;
    final st = math.max(0.0, t / sB - 1);
    final k = st.floorToDouble();
    final off = -5 + k + FsEase.out(FsEase.clamp((st - k) / 0.4));
    final qs = [for (final q in FsSlots.strip) FsQuad.of(q)];
    final c0 = Offset(qs[0].cx, qs[0].cy);
    final d = Offset(qs[1].cx - qs[0].cx, qs[1].cy - qs[0].cy);
    final fw = qs[0].w + 12;
    FsCamera.withCam(ctx, cam, 1, () {
      ctx.fillRect(FsFrame.rect, const Color(0xFFC9D6E3));
      ctx.scoped(() {
        final hole = Path();
        for (final q in qs) {
          hole.addPath(q.path(), Offset.zero);
        }
        ctx.canvas.clipPath(hole);
        for (var j = off.floor() - 1; j <= off.ceil() + 6; j++) {
          final kk = j - off;
          ctx.scoped(() {
            ctx.translate(c0.dx + d.dx * kk, c0.dy + d.dy * kk);
            ctx.rotate(qs[0].a);
            final box = Rect.fromLTWH(-fw / 2, -fw / 2, fw, fw);
            if (j >= 0 && j < n) {
              kit.cover(
                ctx,
                _photo(sc.photos[j]),
                box.left,
                box.top,
                fw,
                fw,
                zoom: 1.04,
              );
            } else {
              ctx.fillRect(box, const Color(0xFFDCE6F0));
              ctx.scoped(() {
                ctx.fade(0.85);
                kit.texture(ctx, FsTexture.frostFull, box);
              });
            }
          });
        }
      });
      kit.plate(ctx, FsPlate.p01);
    });
    if (ctx.alpha > 0) {
      final lp = 0.08 + 0.1 * FsPulse.pulse(_time, b, 3);
      ctx.canvas.drawRect(
        FsFrame.rect,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = ui.Gradient.radial(
            const Offset(900, 900),
            560,
            [
              ctx.tint(const Color.fromRGBO(255, 200, 140, 0)),
              ctx.tint(const Color.fromRGBO(255, 200, 140, 0)),
              ctx.tint(Color.fromRGBO(255, 210, 150, lp)),
              ctx.tint(const Color.fromRGBO(255, 255, 255, 0)),
            ],
            const [0, 250 / 560, 250 / 560 + (1 - 250 / 560) * 0.85, 1],
          ),
      );
    }
    ambient.draw(ctx, sc.type, _time, b, cam);
    final mid = (off + 2).round();
    final cp = mid >= 0 && mid < n ? sc.photos[mid] : null;
    final cap = cp?.caption;
    if (cap != null) {
      ctx.scoped(() {
        ctx.fade(FsEase.clamp(1 - (off + 2 - mid).abs() * 3));
        final f = _text.fit(cap, FsFont.marker, 520, 2, 58, 40);
        for (final (i, l) in f.lines.indexed) {
          _text.line(
            ctx,
            l,
            FsFont.marker,
            f.size,
            FsColors.ink,
            1020,
            1500 + i * f.size * 1.1,
            align: FsAlign.right,
            glow: const FsGlow(Color.fromRGBO(255, 255, 255, 0.9), 12),
          );
        }
      });
    }
    final line = sc.line;
    if (line != null) {
      kit.lineBand(ctx, line, _seg(t, 1.5 * b, 2.5 * b), FsBand.snow, 1700);
    }
    return true;
  }

  /// The engine's `wipePath`: three zig-zag strokes across a patch.
  static List<Offset> _wipePath(double cx, double cy, double rx, double ry) => [
    Offset(cx - rx * 1.15, cy - ry * 0.55),
    Offset(cx + rx * 1.1, cy - ry * 0.5),
    Offset(cx - rx * 1.05, cy),
    Offset(cx + rx * 1.05, cy + ry * 0.05),
    Offset(cx - rx * 0.95, cy + ry * 0.55),
    Offset(cx + rx * 0.95, cy + ry * 0.6),
  ];

  /// The engine's `partial`: the first [p] of [path] by length.
  static List<Offset> _partial(List<Offset> path, double p) {
    final lens = [
      for (var i = 1; i < path.length; i++) (path[i] - path[i - 1]).distance,
    ];
    var rem = lens.fold<double>(0, (a, b) => a + b) * p;
    final out = [path.first];
    for (var i = 1; i < path.length; i++) {
      if (rem >= lens[i - 1]) {
        out.add(path[i]);
        rem -= lens[i - 1];
      } else {
        out.add(Offset.lerp(path[i - 1], path[i], rem / lens[i - 1])!);
        break;
      }
    }
    return out;
  }

  /// The engine's `wipedPatch`: a finger wipes the patch clear in three
  /// zig-zag strokes; behind the glass the photo slides in 90 px → 0 and
  /// zooms 1.04 → 1.12. [big] is the note page's blob (no pane overlay).
  void _wipedPatch(
    FsCtx ctx,
    FsPhoto p, {
    required double cx,
    required double cy,
    required double rx,
    required double ry,
    required double deg,
    required double wp,
    required double lt,
    required String seed,
    required bool big,
  }) {
    final dx = (1 - FsEase.out(FsEase.clamp(wp * 1.2))) * 90;
    final zoom = 1.04 + 0.08 * FsEase.clamp(lt / 6);
    final pane = kit.images.plate(FsPlate.p09);
    final patch = big ? FsKit.blob(cx, cy, rx, ry, 'note', 0.06) : null;
    void content() {
      ctx.scoped(() {
        ctx.canvas.clipPath(patch ?? _ellipse(cx, cy, rx + 6, ry + 6, deg));
        kit.cover(
          ctx,
          _photo(p),
          cx - rx - 20 + dx,
          cy - ry - 20,
          rx * 2 + 40,
          ry * 2 + 40,
          zoom: zoom,
        );
      });
      if (patch != null) {
        if (ctx.alpha > 0) {
          ctx.canvas.drawPath(
            patch,
            Paint()
              ..color = ctx.tint(const Color.fromRGBO(30, 42, 60, 0.55))
              ..style = PaintingStyle.stroke
              ..strokeWidth = 26
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
          );
        }
      } else if (pane != null) {
        ctx.scoped(() {
          ctx.canvas.clipPath(_ellipse(cx, cy, rx * 1.45, ry * 1.5 + 130, 0));
          ctx.drawImageRect(
            pane,
            Rect.fromLTWH(0, 0, pane.width.toDouble(), pane.height.toDouble()),
            FsFrame.rect,
          );
        });
      }
    }

    if (wp >= 1) {
      content();
    } else if (wp > 0) {
      final pts = _partial(_wipePath(cx, cy, rx, ry), wp);
      ctx.layer(FsFrame.rect, () {
        content();
        ctx.canvas.saveLayer(
          FsFrame.rect,
          Paint()..blendMode = BlendMode.dstIn,
        );
        final path = Path()..moveTo(pts.first.dx, pts.first.dy);
        for (final q in pts.skip(1)) {
          path.lineTo(q.dx, q.dy);
        }
        ctx.canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = ry * 0.95
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = const Color(0xFF000000),
        );
        ctx.canvas.restore();
      });
      // The fingertip's glow at the head of the stroke.
      final head = pts.last;
      if (ctx.alpha > 0) {
        ctx.canvas.drawCircle(
          head,
          ry * 0.55,
          Paint()
            ..shader = ui.Gradient.radial(
              head,
              ry * 0.55,
              [
                ctx.tint(const Color.fromRGBO(255, 255, 255, 0.28)),
                ctx.tint(const Color.fromRGBO(40, 60, 90, 0.18)),
                ctx.tint(const Color.fromRGBO(40, 60, 90, 0)),
              ],
              const [0, 0.6, 1],
            ),
        );
      }
    }
    if (big || wp <= 0.6) return;
    // Three drips per patch run down on a 2.4–4.4 s loop.
    for (var d = 0; d < 3; d++) {
      final per = 2.4 + fsRnd([seed, d]) * 2;
      final ph = ((lt + fsRnd([seed, d, 'p']) * per) % per) / per;
      final dx2 = cx + (d - 1) * rx * 0.55 + fsRnd([seed, d, 'x']) * 20;
      final y0 = cy + ry * 0.9;
      final y1 = y0 + 60 + ph * (180 + fsRnd([seed, d, 'l']) * 200);
      ctx.strokePath(
        Path()
          ..moveTo(dx2, y0)
          ..lineTo(dx2 + 2, y1),
        const Color.fromRGBO(40, 60, 90, 0.28),
        5,
        cap: StrokeCap.round,
      );
      ctx.fillPath(
        Path()..addOval(
          Rect.fromCenter(center: Offset(dx2 + 2, y1), width: 12, height: 18),
        ),
        const Color.fromRGBO(230, 240, 250, 0.7),
      );
    }
  }

  // v2 frosted window: a finger wipes each patch in three strokes; the
  // photo slides in behind the glass; captions are finger-written.
  bool _windowV2(FsCtx ctx, _S s) {
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    if (reduce) return false;
    final cam = _cam(s);
    final n = math.min(6, sc.photos.length);
    const step = 1.25;
    final order = _winOrder[n] ?? const <int>[];
    FsCamera.withCam(ctx, cam, 1, () {
      kit.plate(ctx, FsPlate.p09Frost);
      for (final (i, bi) in order.indexed) {
        final e = FsSlots.window[bi];
        final p = sc.photos[i];
        final t0 = (0.5 + i * step) * b;
        final wp = _seg(t, t0, t0 + 0.8 * b);
        if (wp <= 0) continue;
        _wipedPatch(
          ctx,
          p,
          cx: e.x * w,
          cy: e.y * h,
          rx: e.rx * w,
          ry: e.ry * w,
          deg: e.deg.toDouble(),
          wp: wp,
          lt: t - t0,
          seed: 'wd$bi',
          big: false,
        );
        final cap = p.caption;
        if (cap != null) {
          final f = _text.fit(cap, FsFont.hand, e.rx * w * 2.2, 2, 64, 44);
          _text.reveal(
            ctx,
            f,
            FsFont.hand,
            e.x * w,
            e.y * h + e.ry * w + 105,
            f.size * 1.02,
            FsAlign.center,
            _seg(t, t0 + 0.8 * b, t0 + 1.4 * b),
            (l, x, y) => _text.fingerInk(
              ctx,
              l,
              x,
              y,
              f.size,
              const Color.fromRGBO(38, 58, 88, 0.72),
            ),
          );
        }
      }
    });
    ambient.draw(
      ctx,
      sc.type,
      _time,
      b,
      cam,
      density: 0.55,
      breath: const Rect.fromLTWH(100, 300, 880, 1300),
    );
    final line = sc.line;
    if (line != null) {
      kit.lineBand(ctx, line, _seg(t, 1.6 * b, 2.6 * b), FsBand.blue, 1720);
    }
    return true;
  }

  // v2 note page: the large patch is wiped (b0.5–1.3), the line is written
  // in 2 s from b1.4, then the photo keeps zooming under falling snow.
  bool _noteV2(FsCtx ctx, _S s) {
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    if (reduce) return false;
    final cam = _cam(s);
    final line = sc.line ?? '';
    final ff = _text.fit(line, FsFont.hand, 920, 3, 108, 64);
    const cx = 540.0;
    const cy = 660.0;
    const rx = 400.0;
    const ry = 330.0;
    final t0 = 0.5 * b;
    final wp = _seg(t, t0, t0 + 0.8 * b);
    FsCamera.withCam(ctx, cam, 1, () {
      kit.plate(ctx, FsPlate.p09Frost);
      if (wp > 0 && sc.photos.isNotEmpty) {
        _wipedPatch(
          ctx,
          sc.photos.first,
          cx: cx,
          cy: cy,
          rx: rx,
          ry: ry,
          deg: 0,
          wp: wp,
          lt: t - t0,
          seed: 'nd',
          big: true,
        );
        // Drips run, but stop above the words.
        final dripTop = cy + ry * 0.9;
        final dripMax = math.max(0.0, 1240 - ff.size * 0.85 - 36 - dripTop);
        for (var d = 0; d < 4; d++) {
          final dl = math.min(
            dripMax,
            _seg(t, 1.2 * b, 3.5 * b) * (90 + fsRnd(['nd', d]) * 240),
          );
          if (dl <= 0 || wp < 1) continue;
          final dx = cx - rx * 0.7 + d * rx * 0.45 + fsRnd(['ndx', d]) * 30;
          ctx.strokePath(
            Path()
              ..moveTo(dx, dripTop)
              ..lineTo(dx + 3, dripTop + dl),
            const Color.fromRGBO(40, 60, 90, 0.35),
            7,
            cap: StrokeCap.round,
          );
        }
      }
    });
    ambient.draw(
      ctx,
      sc.type,
      _time,
      b,
      cam,
      density: 0.9,
      breath: const Rect.fromLTWH(100, 600, 880, 600),
      glint: const Rect.fromLTWH(140, 330, 800, 660),
    );
    if (line.isEmpty) return true;
    final start = 1.4 * b;
    _text.reveal(
      ctx,
      ff,
      FsFont.hand,
      w / 2,
      1240,
      ff.size * 1.08,
      FsAlign.center,
      // Written in 2 s whatever its length, or its reading time if longer.
      _seg(t, start, start + math.max(2.0, line.length * 0.045)),
      (l, x, y) => _text.fingerInk(
        ctx,
        l,
        x,
        y,
        ff.size,
        const Color.fromRGBO(30, 48, 78, 0.8),
      ),
    );
    return true;
  }

  // v2 warm evening: prints fall in like snowflakes, swaying and rolling
  // like leaves; the lamp glow pulses on the beat and the mug steams.
  bool _warmV2(FsCtx ctx, _S s) {
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    if (reduce) return false;
    final cam = _cam(s);
    FsCamera.withCam(ctx, cam, 1, () {
      kit.plate(ctx, FsPlate.p10);
      final lp = 0.25 + 0.35 * FsPulse.pulse(_time, b, 3);
      if (ctx.alpha > 0) {
        ctx.canvas.drawRect(
          const Rect.fromLTWH(0, 1300, 520, 620),
          Paint()
            ..shader = ui.Gradient.radial(const Offset(84, 1736), 420, [
              ctx.tint(Color.fromRGBO(255, 180, 95, lp)),
              ctx.tint(const Color.fromRGBO(255, 160, 80, 0)),
            ]),
        );
      }
      kit.steam(ctx, 548, 1560, _time, 'mug10', 0.45);
    });
    FsCamera.withCam(ctx, cam, 1.3, () {
      for (final (i, p) in sc.photos.indexed) {
        final slot = FsSlots.warm[i % 4];
        final lt = t - i * 1.1 * b;
        if (lt < 0) continue;
        final im = _photo(p);
        final ar = FsEase.clamp(kit.aspectOf(im), 0.75, 1.45);
        final fall = FsEase.out(FsEase.clamp(lt / (1.3 * b)));
        final pw = slot.w * w;
        // It keeps sinking at 26 px/s; sway and roll halve as it settles.
        final y = slot.y * h - (1 - fall) * 900 + lt * 26;
        final x = slot.x * w + math.sin(lt * 1.6 + i) * 38 * (1 - fall * 0.5);
        final rot = slot.rot + math.cos(lt * 1.6 + i) * 0.14 * (1 - fall * 0.4);
        kit.print(
          ctx,
          im,
          x,
          y,
          pw,
          rot,
          thin: true,
          ar: ar,
          alpha: FsEase.clamp(lt / (0.4 * b)),
          paper: const Color(0xFFD9CBB6),
          rim: const Color.fromRGBO(255, 180, 100, 0.45),
          shadow: 30,
          shadowCol: const Color.fromRGBO(0, 0, 0, 0.55),
          warm: const Color.fromRGBO(255, 160, 80, 0.10),
        );
        final cap = p.caption;
        if (cap != null) {
          ctx.scoped(() {
            ctx.fade(fall);
            final f = _text.fit(cap, FsFont.marker, 420, 2, 46, 30);
            for (final (k, l) in f.lines.indexed) {
              _text.line(
                ctx,
                l,
                FsFont.marker,
                f.size,
                FsColors.cream,
                x,
                y + pw / ar / 2 + 66 + k * f.size * 1.05,
                align: FsAlign.center,
                glow: const FsGlow(Color.fromRGBO(0, 0, 0, 0.7), 10),
              );
            }
          });
        }
      }
    });
    ambient.draw(
      ctx,
      sc.type,
      _time,
      b,
      cam,
      density: 0.8,
      glint: const Rect.fromLTWH(60, 120, 960, 900),
    );
    final line = sc.line;
    if (line != null) {
      ctx.scoped(() {
        ctx.fade(_seg(t, 1.5 * b, 2.5 * b));
        final f = _text.fit(line, FsFont.serif, 900, 3, 66, 46);
        for (final (i, l) in f.lines.indexed) {
          _text.line(
            ctx,
            l,
            FsFont.serif,
            f.size,
            FsColors.cream,
            w / 2,
            130 + i * f.size * 1.15,
            align: FsAlign.center,
            glow: const FsGlow(Color.fromRGBO(0, 0, 0, 0.7), 20),
          );
        }
      });
    }
    return true;
  }

  // v2 finale: the flake spins in, two arms land per beat (inner prints
  // first), each print spiralling in from 1500 px out.
  bool _finaleV2(FsCtx ctx, _S s) {
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    if (reduce) return false;
    final cam = _cam(s);
    FsCamera.withCam(ctx, cam, 1, () => kit.plate(ctx, FsPlate.p06));
    final all = sc.photos;
    final layout = flakeLayout(all.length);
    const cx = w / 2;
    const cy = 960.0;
    final spin = 1.6 * (1 - FsEase.out(_seg(t, 0, 3.6 * b))) + 0.07 * _time;
    final perArm = math.max(1, layout.items.length ~/ 6);
    FsCamera.withCam(ctx, cam, 1.15, () {
      ctx.scoped(() {
        ctx.translate(cx, cy);
        ctx.rotate(spin);
        final hp = FsEase.out(_seg(t, 3 * b, 3.8 * b));
        final hr = layout.unit * 0.62 * (1 + 0.06 * FsPulse.bar(_time, b));
        final glow = 0.7 + 0.3 * FsPulse.pulse(_time, b, 3);
        ctx.scoped(() {
          ctx.fade(hp);
          if (ctx.alpha > 0) {
            ctx.canvas.drawCircle(
              Offset.zero,
              hr * 2.4,
              Paint()
                ..shader = ui.Gradient.radial(Offset.zero, hr * 2.4, [
                  ctx.tint(Color.fromRGBO(255, 240, 215, glow)),
                  ctx.tint(const Color.fromRGBO(255, 240, 215, 0)),
                ]),
            );
          }
          final hex = Path();
          for (var i = 0; i < 6; i++) {
            final a = i * math.pi / 3 + math.pi / 6;
            i == 0
                ? hex.moveTo(math.cos(a) * hr, math.sin(a) * hr)
                : hex.lineTo(math.cos(a) * hr, math.sin(a) * hr);
          }
          hex.close();
          ctx.fillPath(hex, const Color.fromRGBO(210, 228, 245, 0.85));
          ctx.strokePath(hex, const Color.fromRGBO(255, 255, 255, 0.95), 5);
          ctx.rotate(-spin);
          kit.balloon(
            ctx,
            0,
            -hr * 0.08,
            hr * 0.55,
            FsBalloon.glass,
            _time,
            glow: 1.4 + 0.6 * FsPulse.pulse(_time, b, 3),
          );
        });
        for (final (i, it) in layout.items.indexed) {
          if (i >= all.length) break;
          final arm = i ~/ perArm;
          final j = i % perArm;
          final land = (0.5 + (arm ~/ 2) + j * 0.06) * b;
          final lt = (t - land + 1.1 * b) / (1.1 * b);
          if (lt <= 0) continue;
          final e = FsEase.out(FsEase.clamp(lt));
          final r1 = math.sqrt(it.x * it.x + it.y * it.y);
          final a1 = math.atan2(it.y, it.x);
          final r = FsEase.lerp(1500, r1, e);
          final a = a1 + 2.4 * (1 - e);
          kit.print(
            ctx,
            _finalePhoto(all[i]),
            math.cos(a) * r,
            math.sin(a) * r,
            it.size,
            it.rot + 1.8 * (1 - e),
            shadow: 12,
            alpha: FsEase.clamp(lt * 3),
          );
        }
      });
    });
    FsCamera.withCam(ctx, cam, 1.5, () {
      for (final (j, st) in layout.strays.indexed) {
        final k = layout.items.length + j;
        if (k >= all.length) break;
        final fp = FsEase.out(_seg(t, j * 0.3 * b, (j * 0.3 + 1.6) * b));
        kit.print(
          ctx,
          _finalePhoto(all[k]),
          st.x + (1 - fp) * (st.x < w / 2 ? -500 : 500),
          st.y + t * 16,
          st.size,
          st.rot + math.sin(_time * 0.7 + j) * 0.08,
          shadow: 30,
          alpha: fp,
        );
      }
    });
    ambient.draw(
      ctx,
      sc.type,
      _time,
      b,
      cam,
      density: 0.6 + 0.8 * _seg(t, 5 * b, 8 * b),
    );
    return true;
  }

  // v2 ending: each line of the name is pressed in on a beat with a pop and
  // a puff of powder; the dates, counts and signature follow.
  bool _endingV2(FsCtx ctx, _S s) {
    final (:film, :sc, :t, :b, :reduce, idx: _) = s;
    if (reduce || kit.images.plate(FsPlate.p05Trail) == null) return false;
    final cam = _cam(s);
    const cx = 700.0;
    FsCamera.withCam(ctx, cam, 1, () {
      kit.plate(ctx, FsPlate.p05Trail);
      kit.sparkle(ctx, _time, 'd5', n: 40);
      final f = _text.fit(film.title, FsFont.hand, 600, 3, 132, 72);
      for (final (i, l) in f.lines.indexed) {
        final y = 1060 + i * f.size * 1.05;
        final lt = (t - (0.5 + i) * b) / b;
        _pop(ctx, lt, cx, y, () {
          _text.pressed(ctx, l, cx, y, f.size, align: FsAlign.center);
        });
        ambient.puff(ctx, 'en$i', lt, cx, y, 260, true);
      }
      final yd = 1060 + (f.lines.length - 1) * f.size * 1.05 + 110;
      final dates = film.dateLabel;
      if (dates.isNotEmpty) {
        final dl = (t - (0.5 + f.lines.length) * b) / b;
        _pop(ctx, dl, cx, yd, () {
          _text.pressedBlock(
            ctx,
            dates,
            cx,
            yd,
            600,
            60,
            40,
            2,
            FsAlign.center,
            ink: const Color.fromRGBO(30, 55, 100, 0.9),
          );
        });
      }
      final counts = film.countsLabel;
      if (counts.isNotEmpty) {
        ctx.scoped(() {
          ctx.fade(
            _seg(t, (1.5 + f.lines.length) * b, (2.2 + f.lines.length) * b),
          );
          final fc = _text.fit(counts, FsFont.mono, 640, 2, 34, 24);
          for (final (i, l) in fc.lines.indexed) {
            _text.line(
              ctx,
              l,
              FsFont.mono,
              fc.size,
              const Color.fromRGBO(16, 32, 64, 0.95),
              cx,
              yd + 120 + i * fc.size * 1.4,
              align: FsAlign.center,
              glow: const FsGlow(Color.fromRGBO(255, 255, 255, 0.7), 8),
            );
          }
        });
      }
    });
    ambient.draw(
      ctx,
      sc.type,
      _time,
      b,
      cam,
      density: 0.7 * (1 - _seg(t, 5 * b, sc.beats * b) * 0.6),
    );
    ctx.scoped(() {
      ctx.fade(_seg(t, 4 * b, 5 * b));
      kit.gradV(ctx, 1600, 1920, const [
        (0, Color.fromRGBO(14, 26, 52, 0)),
        (0.35, Color.fromRGBO(14, 26, 52, 0.55)),
        (1, Color.fromRGBO(14, 26, 52, 0.7)),
      ], const Rect.fromLTWH(0, 1600, w, 320));
      kit.balloon(
        ctx,
        w / 2 - 150,
        1772,
        28,
        FsBalloon.mark,
        _time,
        col: FsColors.cream,
        withFlame: true,
      );
      _text.line(
        ctx,
        'Storyni',
        FsFont.serifUp,
        56,
        FsColors.cream,
        w / 2 - 108,
        1792,
      );
      final sig = film.signature;
      if (sig.isNotEmpty) {
        _text.line(
          ctx,
          sig,
          FsFont.serif,
          38,
          FsColors.cream,
          w / 2,
          1856,
          align: FsAlign.center,
        );
      }
    });
    return true;
  }

  // 5.1 Opening — frame 04 with the memory's name written in the frost.
  void _opening(FsCtx ctx, _S s) {
    final (:film, :sc, :t, :b, :reduce, idx: _) = s;
    final v2 = !reduce && kit.images.plate(FsPlate.p04Clean) != null;
    if (v2) {
      // v2 (#544): frame 04 without the baked balloon; the glass balloon
      // rises in and bobs until its first flight takes it over.
      final cam = _cam(s);
      FsCamera.withCam(ctx, cam, 1, () => kit.plate(ctx, FsPlate.p04Clean));
      final bp = FsEase.out(_seg(t, 0, 2 * b));
      final flyAt = openingFlyAt;
      if (flyAt == null || t < flyAt) {
        ctx.scoped(() {
          ctx.fade(bp);
          kit.balloon(
            ctx,
            _balloonHome.dx,
            _balloonHome.dy + (1 - bp) * 160 + math.sin(_time * 1.1) * 14,
            210,
            FsBalloon.glass,
            _time,
            glow: 1 + 0.7 * FsPulse.pulse(_time, b, 3),
          );
        });
      }
      ambient.draw(
        ctx,
        sc.type,
        _time,
        b,
        cam,
        glint: const Rect.fromLTWH(80, 160, 920, 560),
      );
    } else {
      ctx.scoped(() {
        kit.push(ctx, reduce ? 1 : 1 + 0.03 * _seg(t, 0, sc.beats * b));
        kit.plate(ctx, FsPlate.p04);
      });
      final fl = 0.55 + 0.25 * math.sin(t * 9) + 0.2 * math.sin(t * 23);
      if (ctx.alpha > 0) {
        ctx.canvas.drawRect(
          const Rect.fromLTWH(400, 820, 280, 280),
          Paint()
            ..shader = ui.Gradient.radial(const Offset(540, 955), 120, [
              ctx.tint(Color.fromRGBO(255, 190, 110, (0.35 * fl).clamp(0, 1))),
              ctx.tint(const Color.fromRGBO(255, 170, 80, 0)),
            ]),
        );
      }
      kit.snowfall(
        ctx,
        t + 3,
        seed: 'op',
        density: 0.55,
        bokeh: false,
        speed: reduce ? 0.5 : 1,
      );
    }
    final ff = _text.fit(film.title, FsFont.hand, 880, 3, 200, 96);
    final lh = ff.size;
    final y0 = 1420 - (ff.lines.length - 1) * lh / 2 + ff.size * 0.3;
    _text.reveal(
      ctx,
      ff,
      FsFont.hand,
      w / 2,
      y0,
      lh,
      FsAlign.center,
      v2
          ? _seg(t, b, b + math.min(1.4, film.title.length * 0.07))
          : _seg(t, 1.5 * b, 4.5 * b),
      (l, x, y) => _text.fingerInk(
        ctx,
        l,
        x,
        y,
        ff.size,
        const Color.fromRGBO(16, 30, 60, 0.78),
      ),
    );
    final dates = film.dateLabel;
    if (dates.isEmpty) return;
    ctx.scoped(() {
      final dp = v2 ? _seg(t, 2.5 * b, 3.3 * b) : _seg(t, 4.5 * b, 5.5 * b);
      ctx.fade(dp);
      final yd =
          math.max(1690.0, y0 + (ff.lines.length - 1) * lh + 150) +
          (v2 ? (1 - FsEase.out(dp)) * 30 : 0);
      final f = _text.fit(dates, FsFont.serif, 900, 2, 70, 48);
      // A soft dark band under the dates, so they read on the frost.
      kit.gradV(
        ctx,
        yd - f.size - 40,
        yd + f.lines.length * f.size * 1.1,
        const [
          (0, Color.fromRGBO(10, 20, 40, 0)),
          (0.35, Color.fromRGBO(10, 20, 40, 0.42)),
          (0.7, Color.fromRGBO(10, 20, 40, 0.42)),
          (1, Color.fromRGBO(10, 20, 40, 0)),
        ],
        Rect.fromLTWH(
          0,
          yd - f.size - 40,
          w,
          f.lines.length * f.size * 1.1 + f.size + 40,
        ),
      );
      for (final (i, l) in f.lines.indexed) {
        _text.line(
          ctx,
          l,
          FsFont.serif,
          f.size,
          FsColors.cream,
          w / 2,
          yd + i * f.size * 1.1,
          align: FsAlign.center,
          glow: const FsGlow(Color.fromRGBO(10, 20, 40, 0.85), 22),
        );
      }
    });
  }

  // Frame 05 under a day transition: [base], pushed in; with [reveal] the
  // trail of `p05_trail` is drawn over the clean snow step by step.
  void _dayBase(
    FsCtx ctx,
    _S s,
    FsPlate base, {
    double? reveal,
    bool still = false,
  }) {
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    ctx.scoped(() {
      kit.push(ctx, reduce || still ? 1 : 1 + 0.025 * _seg(t, 0, sc.beats * b));
      kit.plate(ctx, base);
      if (reveal == null) return;
      final pts = FsKit.trailPts(reveal);
      final trail = kit.images.plate(FsPlate.p05Trail);
      if (trail == null || pts.length < 2) return;
      ctx.layer(FsFrame.rect, () {
        final path = Path()..moveTo(pts[0].dx, pts[0].dy);
        for (final q in pts.skip(1)) {
          path.lineTo(q.dx, q.dy);
        }
        ctx.strokePath(
          path,
          const Color(0xFF000000),
          120,
          cap: StrokeCap.round,
          join: StrokeJoin.round,
        );
        ctx.drawImageRect(
          trail,
          Rect.fromLTWH(0, 0, trail.width.toDouble(), trail.height.toDouble()),
          FsFrame.rect,
          blend: BlendMode.srcIn,
        );
      });
    });
    kit.sparkle(ctx, t, 'd5', n: 40);
  }

  // 5.3 One-place transition: the day (or a one-day memory's chapter)
  // pressed into the snow.
  void _snowday(FsCtx ctx, _S s) {
    if (_dayV2(ctx, s, multi: false)) return;
    final (:sc, :t, :b, idx: _, film: _, reduce: _) = s;
    _dayBase(ctx, s, FsPlate.p05Trail);
    final big = sc.big ?? '';
    final isDay = RegExp(r'\d').hasMatch(big);
    if (big.isNotEmpty) {
      _text.pressedBlock(
        ctx,
        big,
        98,
        240,
        isDay ? 560 : 900,
        isDay ? 124 : 104,
        64,
        2,
        FsAlign.left,
        p: _seg(t, 0.2 * b, 1.2 * b),
      );
    }
    final small = sc.small;
    if (small != null) {
      _text.pressedBlock(
        ctx,
        small,
        600,
        800,
        440,
        68,
        44,
        2,
        FsAlign.left,
        p: _seg(t, 1.0 * b, 1.9 * b),
      );
    }
  }

  // 5.3 Footprints: the trail revealed step by step, places pressed as the
  // steps reach them.
  void _footprints(FsCtx ctx, _S s) {
    if (_dayV2(ctx, s, multi: true)) return;
    final (:sc, :t, :b, idx: _, film: _, reduce: _) = s;
    final p = _seg(t, 0.3 * b, (sc.beats - 1.2) * b);
    _dayBase(ctx, s, FsPlate.p05Clean, reveal: p);
    final label = sc.big;
    if (label != null) {
      _text.pressedBlock(
        ctx,
        label,
        98,
        240,
        600,
        124,
        70,
        1,
        FsAlign.left,
        p: _seg(t, 0, 1 * b),
      );
    }
    final names = [for (final n in sc.places) ?n];
    final first = sc.places.isEmpty ? null : sc.places.first;
    if (first != null) {
      _text.pressedBlock(ctx, first, 180, 1812, 600, 78, 48, 1, FsAlign.left);
    }
    final mids = names.length < 2
        ? <String>[]
        : names.sublist(first != null ? 1 : 0, names.length - 1);
    final last = names.isEmpty ? null : names.last;
    for (final (i, nm) in mids.indexed) {
      final f = (i + 1) / (mids.length + 1);
      final q = FsKit.trailPts(f * 0.9).last;
      ctx.scoped(() {
        ctx.fade(_seg(p, f * 0.9 - 0.05, f * 0.9));
        _text.pressedBlock(
          ctx,
          nm,
          q.dx + 70,
          q.dy + 20,
          520,
          62,
          40,
          1,
          FsAlign.left,
        );
      });
    }
    if (last != null && last != first) {
      ctx.scoped(() {
        ctx.fade(_seg(p, 0.85, 1));
        _text.pressedBlock(ctx, last, 760, 790, 300, 80, 44, 2, FsAlign.left);
      });
    }
    final small = sc.small;
    if (small != null) {
      ctx.scoped(() {
        ctx.fade(_seg(t, 1 * b, 2 * b));
        final f = _text.fit(small, FsFont.serif, 560, 2, 56, 40);
        for (final (i, l) in f.lines.indexed) {
          _text.line(
            ctx,
            l,
            FsFont.serif,
            f.size,
            FsColors.ink,
            104,
            330 + i * f.size * 1.1,
          );
        }
      });
    }
  }

  /// A draught through the frosted window once the last quest is written
  /// (#544): a gust of streaks crosses the glass for 1.5 beats, so the
  /// list's tail never stands still. Scene-local — it doesn't blow the
  /// film's snow — and gone before the next transition's own gust.
  void _draught(FsCtx ctx, double t, double b, double beats, int quests) {
    final start = (1 + 1.5 * (quests - 1) + 0.7 + 0.5) * b;
    final end = start + 1.5 * b;
    if (quests < 1 || end > (beats - 0.75) * b || t <= start || t >= end) {
      return;
    }
    final u = (t - start) / (end - start);
    final e = math.pow(math.sin(math.pi * u), 2).toDouble();
    final dir = quests.isEven ? 1 : -1;
    // Soft slate bands of wind-blown mist (on this bright glass the
    // ambient white streaks don't read), 2400+ px/s.
    final blur = const MaskFilter.blur(BlurStyle.normal, 14);
    for (var i = 0; i < ambient.quality.count(10); i++) {
      final len = 420 + fsRnd(['draught', i, 'l']) * 380;
      final y = 120 + fsRnd(['draught', i, 'y']) * (h - 240);
      final sp = 2400 + fsRnd(['draught', i, 's']) * 1200;
      final span = w + len * 2;
      final x0 = fsRnd(['draught', i, 'x']) * span;
      final travel = (x0 + sp * (t - start)) % span;
      final x = dir > 0 ? travel - len : w + len - travel;
      ctx.canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: len, height: 34),
        Paint()
          ..color = ctx.tint(Color.fromRGBO(60, 92, 134, 0.24 * e))
          ..maskFilter = blur,
      );
    }
  }

  void _list(FsCtx ctx, _S s) {
    final (:film, :sc, :t, :b, :reduce, idx: _) = s;
    final v2 = !reduce;
    final cam = v2 ? _cam(s) : FsCam.still;
    FsCamera.withCam(ctx, cam, 1, () {
      kit.plate(ctx, FsPlate.p09Frost);
      ctx.fillRect(
        FsFrame.rect,
        Color.fromRGBO(225, 235, 245, v2 ? 0.22 : 0.25),
      );
    });
    if (v2) {
      ambient.draw(
        ctx,
        sc.type,
        _time,
        b,
        cam,
        density: 0.6,
        breath: const Rect.fromLTWH(120, 500, 840, 900),
      );
    }
    kit.balloon(
      ctx,
      w / 2,
      300 + (v2 ? math.sin(_time * 1.2) * 8 : 0),
      95,
      FsBalloon.mark,
      t,
      col: const Color.fromRGBO(40, 60, 90, 0.6),
      withFlame: true,
    );
    final q = film.quests;
    if (q.isEmpty) return;
    const top = 560.0;
    final gap = math.min(220.0, 1100 / q.length);
    final items = [
      for (final (i, it) in q.indexed)
        (
          it: it,
          i: i,
          ff: _text.fit(it.text, FsFont.hand, 760, 2, 82, 54),
          y: top + i * gap,
          wp: _seg(t, (1 + i * 1.5) * b, ((v2 ? 1.7 : 2) + i * 1.5) * b),
          dp: it.done
              ? _seg(t, (2 + i * 1.5) * b, ((v2 ? 2.4 : 2.6) + i * 1.5) * b)
              : 0.0,
        ),
    ];
    // The frost layer: letters and wipes are cut out of it (destination
    // out), so the glass shows through them.
    ctx.layer(FsFrame.rect, () {
      ctx.fade(0.55);
      kit.texture(ctx, FsTexture.frostFull, FsFrame.rect);
      ctx.alpha = 1;
      for (final m in items) {
        if (m.dp > 0) {
          ctx.canvas.drawPath(
            FsKit.blob(
              170 + 380 * m.dp,
              m.y - m.ff.size * 0.32,
              400 * m.dp + 40,
              m.ff.size * 0.55 * m.ff.lines.length,
              'w${m.y}',
              0.12,
            ),
            Paint()
              ..blendMode = BlendMode.dstOut
              ..color = const Color.fromRGBO(0, 0, 0, 0.5)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
          );
        }
        _text.reveal(
          ctx,
          m.ff,
          FsFont.hand,
          210,
          m.y,
          m.ff.size * 1.05,
          FsAlign.left,
          m.wp,
          (l, x, y) {
            ctx.canvas.saveLayer(
              FsFrame.rect,
              Paint()..blendMode = BlendMode.dstOut,
            );
            _text.line(
              ctx,
              l,
              FsFont.hand,
              m.ff.size,
              const Color(0xFF000000),
              x,
              y,
              glow: FsGlow(const Color(0xFF000000), m.ff.size * 0.12),
            );
            ctx.canvas.restore();
          },
        );
      }
    });
    for (final m in items) {
      if (m.dp > 0) {
        ctx.scoped(() {
          ctx.fade(0.45);
          ctx.canvas.drawPath(
            FsKit.blob(
              170 + 380 * m.dp,
              m.y - m.ff.size * 0.32,
              400 * m.dp + 40,
              m.ff.size * 0.5 * m.ff.lines.length,
              'w${m.i}',
              0.12,
            ),
            Paint()
              ..color = ctx.tint(const Color(0xFF4A6283))
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
          );
        });
      }
      _text.reveal(
        ctx,
        m.ff,
        FsFont.hand,
        210,
        m.y,
        m.ff.size * 1.05,
        FsAlign.left,
        m.wp,
        (l, x, y) => _text.fingerInk(
          ctx,
          l,
          x,
          y,
          m.ff.size,
          const Color.fromRGBO(20, 34, 62, 0.8),
        ),
      );
      final cx = 130.0;
      final cy = m.y - m.ff.size * 0.3;
      ctx.scoped(() {
        ctx.fade(m.wp);
        ctx.strokePath(
          Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: 28)),
          const Color.fromRGBO(20, 34, 62, 0.55),
          5,
        );
      });
      if (m.dp > 0) {
        final a = FsEase.clamp(m.dp * 2);
        final b2 = FsEase.clamp(m.dp * 2 - 1);
        final tick = Path()
          ..moveTo(cx - 14, cy)
          ..lineTo(cx - 14 + 10 * a, cy + 12 * a);
        if (b2 > 0) tick.lineTo(cx - 4 + 26 * b2, cy + 12 - 30 * b2);
        ctx.scoped(() {
          if (v2) {
            // The tick pops (1.4 → 1) with an amber glow.
            ctx.translate(cx, cy);
            ctx.scale(1 + 0.4 * (1 - FsEase.out(FsEase.clamp(m.dp * 2))));
            ctx.translate(-cx, -cy);
            ctx.canvas.drawPath(
              tick,
              ctx.strokePaint(
                FsColors.amber,
                14,
                cap: StrokeCap.round,
                join: StrokeJoin.round,
              )..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
            );
          }
          ctx.strokePath(
            tick,
            FsColors.amberDeep,
            9,
            cap: StrokeCap.round,
            join: StrokeJoin.round,
          );
        });
      }
    }
    if (v2) _draught(ctx, t, b, sc.beats, q.length);
  }

  // 5.4 Hero — frame 02's ice frame; the photo under an ice slab that
  // cracks and shatters on b2 with a powder burst.
  void _hero(FsCtx ctx, _S s) {
    final (:sc, :t, :b, :reduce, :idx, film: _) = s;
    final p = sc.photos.first;
    final q = FsQuad.of(FsSlots.hero);
    final x = q.cx - q.w / 2;
    final y = q.cy - q.h / 2;
    // v2 (#544): a shorter reveal — cracks from b1, shatter b1.5–2.1, the
    // camera pulling back from 1.16 to reveal the photo.
    final v2 = !reduce;
    final burst = (v2 ? 1.5 : 2) * b;
    final crack = (v2 ? 1.0 : 0.6) * b;
    final cam = v2 ? _cam(s) : FsCam.still;
    final push = reduce
        ? 1.0
        : v2
        ? 1.12 -
              0.08 * FsEase.out(_seg(t, burst, burst + 2 * b)) +
              0.03 * _seg(t, burst, sc.beats * b)
        : 1 + 0.06 * _seg(t, burst, sc.beats * b);
    ctx.fillRect(FsFrame.rect, const Color(0xFF7D93B0));
    FsCamera.withCam(ctx, cam, 1, () {
      ctx.scoped(() {
        ctx.canvas.clipRect(Rect.fromLTWH(x - 4, y - 4, q.w + 8, q.h + 8));
        kit.cover(ctx, _photo(p), x - 4, y - 4, q.w + 8, q.h + 8, zoom: push);
        kit.iceSlab(
          ctx,
          p.id,
          x - 4,
          y - 4,
          q.w + 8,
          q.h + 8,
          seed: 'he$idx',
          crack: _seg(t, crack, burst),
          shatter: _seg(t, burst, burst + (v2 ? 0.6 : 1) * b),
          reduce: reduce,
        );
      });
      kit.plate(ctx, FsPlate.p02);
      if (!reduce) {
        kit.powder(
          ctx,
          'pw$idx',
          _seg(t, burst, burst + 1.6 * b),
          FsKit.rectPerim(x - 40, y - 40, q.w + 80, q.h + 80),
          n: ambient.quality.count(v2 ? 300 : 260),
          spread: v2 ? 340 : 300,
        );
      }
    });
    if (v2) {
      ambient.draw(ctx, sc.type, _time, b, cam);
    } else {
      kit.snowfall(
        ctx,
        t + 4,
        seed: 'herofg',
        density: 0.35,
        bokeh: false,
        speed: reduce ? 0.4 : 0.8,
      );
    }
    final title = (p.caption ?? p.clock).toUpperCase();
    if (title.isNotEmpty || sc.counter.isNotEmpty) {
      ctx.scoped(() {
        final tp = v2
            ? _seg(t, 2.2 * b, 3 * b)
            : _seg(t, burst + 0.5 * b, burst + 1.5 * b);
        ctx.fade(tp);
        final f = _text.fit(title, FsFont.caps, 900, 2, 50, 36);
        final n = title.isEmpty ? 0 : f.lines.length;
        final bottom = 1585 + math.max(0, n - 1) * f.size * 1.3 + 30;
        // A navy band under the small caps and the counter: white on it
        // reads at ≥ 4.5:1 over the pale ice.
        kit.gradV(ctx, 1440, bottom + 20, const [
          (0, Color.fromRGBO(20, 34, 62, 0)),
          (0.25, Color.fromRGBO(20, 34, 62, 0.68)),
          (0.75, Color.fromRGBO(20, 34, 62, 0.68)),
          (1, Color.fromRGBO(20, 34, 62, 0)),
        ], Rect.fromLTWH(0, 1440, w, bottom + 20 - 1440));
        const glow = FsGlow(Color.fromRGBO(10, 20, 45, 0.75), 14);
        for (var i = 0; i < n; i++) {
          _text.line(
            ctx,
            f.lines[i],
            FsFont.caps,
            f.size,
            const Color(0xFFFFFFFF),
            w / 2,
            1512 + i * f.size * 1.3,
            align: FsAlign.center,
            glow: glow,
            // The tracking tightens from 0.45 em to 0.12 em as it fades in.
            spacing:
                f.size * (v2 ? FsEase.lerp(0.45, 0.12, FsEase.out(tp)) : 0.12),
          );
        }
        if (v2) ctx.fade(_seg(t, 3 * b, 3.6 * b));
        _text.line(
          ctx,
          sc.counter,
          FsFont.mono,
          24,
          const Color(0xFFFFFFFF),
          w / 2,
          1585 + math.max(0, n - 1) * f.size * 1.3,
          align: FsAlign.center,
          glow: glow,
          spacing: 4,
        );
      });
    }
    final line = sc.line;
    if (line != null) {
      kit.lineBand(
        ctx,
        line,
        _seg(t, burst + 1.2 * b, burst + 2.2 * b),
        FsBand.blue,
        1680,
      );
    }
  }

  // 5.5 Frozen photo — frost creeps in, cracks, shatters on b3.
  void _frozen(FsCtx ctx, _S s) {
    if (_frozenV2(ctx, s)) return;
    final (:sc, :t, :b, :reduce, :idx, film: _) = s;
    kit.plate(ctx, FsPlate.p03Single);
    final p = sc.photos.first;
    final im = _photo(p);
    final ar = kit.aspectOf(im);
    final pw = ar > 1 ? 840.0 : 640.0;
    final ph = math.min(1000.0, pw / ar);
    final x = (w - pw) / 2;
    final y = 330 + (1000 - ph) / 2;
    ctx.fillRect(
      Rect.fromLTWH(x - 16, y - 16, pw + 32, ph + 32),
      FsColors.printPaper,
      shadow: const FsShadow(Color.fromRGBO(40, 60, 100, 0.35), 40, dy: 18),
    );
    final push = reduce ? 1.0 : 1 + 0.04 * _seg(t, 3 * b, sc.beats * b);
    final box = Rect.fromLTWH(x, y, pw, ph);
    ctx.scoped(() {
      ctx.canvas.clipRect(box);
      kit.cover(ctx, im, x, y, pw, ph, zoom: push);
    });
    final crackAt = 3 * b;
    final frost = _seg(t, 0, 2.2 * b);
    kit.iceSlab(
      ctx,
      p.id,
      x,
      y,
      pw,
      ph,
      seed: 'fz$idx',
      crack: _seg(t, 2.2 * b, crackAt),
      shatter: _seg(t, crackAt, crackAt + 1.1 * b),
      frost: frost,
      reduce: reduce,
    );
    if (t < crackAt && !reduce) _creep(ctx, box, frost);
    if (t > crackAt) {
      kit.shardsOnSnow(ctx, 'fs$idx', x, y + ph + 10, pw, (t - crackAt) / b, t);
    }
    ctx.scoped(() {
      ctx.fade(_seg(t, crackAt, crackAt + b));
      kit.labelStrip(ctx, x - 16, y + ph + 50, pw + 32, p.captionOrTime);
    });
    final line = sc.line;
    if (line != null) {
      kit.lineBand(
        ctx,
        line,
        _seg(t, crackAt + 0.5 * b, crackAt + 1.5 * b),
        FsBand.snow,
        y + ph + 170,
      );
    }
  }

  /// Frost creeping in from the edges of [box] (the engine's `frostGrow`):
  /// the frost texture with its middle still clear, closing as [p] grows.
  void _creep(FsCtx ctx, Rect box, double p) {
    if (p <= 0) return;
    ctx.scoped(() {
      ctx.canvas.clipRect(box);
      ctx.layer(box, () {
        ctx.fade(0.9);
        kit.texture(ctx, FsTexture.frostBorder, box);
        final r = math.max(box.width, box.height) * 0.75 * (1 - p * 0.85);
        ctx.canvas.drawRect(
          box,
          Paint()
            ..blendMode = BlendMode.dstOut
            ..shader = ui.Gradient.radial(
              box.center,
              math.max(1, r),
              const [
                Color(0xFF000000),
                Color(0xFF000000),
                Color(0x00000000),
              ],
              const [0, 0.55, 1],
            ),
        );
      });
    });
  }

  // 5.6 Pair — two prints on frame 03; the better one frozen, shattering
  // on b3.5.
  void _pair(FsCtx ctx, _S s) {
    if (_pairV2(ctx, s)) return;
    final (:sc, :t, :b, :reduce, :idx, film: _) = s;
    kit.plate(ctx, FsPlate.p03Pair);
    final crackAt = 3.5 * b;
    for (final (i, p) in sc.photos.take(2).indexed) {
      final q = FsQuad.of(FsSlots.pair[i]);
      final x = q.cx - q.w / 2;
      final y = q.cy - q.h / 2;
      final ice = i == sc.frozenIdx;
      ctx.fillRect(
        Rect.fromLTWH(x, y, q.w, q.h),
        const Color(0xFFF6F5F0),
        shadow: const FsShadow(Color.fromRGBO(40, 60, 100, 0.28), 26, dy: 12),
      );
      const bd = 14.0;
      kit.cover(ctx, _photo(p), x + bd, y + bd, q.w - 2 * bd, q.h - 2 * bd);
      if (ice) {
        kit.iceSlab(
          ctx,
          p.id,
          x,
          y,
          q.w,
          q.h,
          seed: 'pr$idx',
          crack: _seg(t, 1.5 * b, crackAt),
          shatter: _seg(t, crackAt, crackAt + 1.1 * b),
          ix: 0.5,
          iy: 0.5,
          reduce: reduce,
        );
        if (t > crackAt) {
          kit.shardsOnSnow(
            ctx,
            'ps$idx',
            x,
            y + q.h + 80,
            q.w,
            (t - crackAt) / b,
            t,
          );
        }
      }
      final st = FsQuad.of(FsSlots.pairStrips[i]);
      ctx.scoped(() {
        ctx.fade(
          ice ? _seg(t, crackAt, crackAt + b) : _seg(t, 0.5 * b, 1.5 * b),
        );
        // One line on the strip, two smaller ones before anything is cut.
        final f = _text.fit(p.captionOrTime, FsFont.mono, st.w - 30, 2, 30, 18);
        final lh = f.size * 1.05;
        final y0 = st.cy + 1 - (f.lines.length - 1) * lh / 2;
        for (final (k, l) in f.lines.indexed) {
          _text.line(
            ctx,
            l,
            FsFont.mono,
            f.size,
            FsColors.labelInk,
            st.cx,
            y0 + k * lh,
            align: FsAlign.center,
            baseline: FsBaseline.middle,
          );
        }
      });
    }
    final line = sc.line;
    if (line != null) {
      kit.lineBand(
        ctx,
        line,
        _seg(t, crackAt + 0.6 * b, crackAt + 1.6 * b),
        FsBand.snow,
        1560,
      );
    }
  }

  // 5.7 Scattered on snow — one print lands a beat, with a puff of powder;
  // flakes settle on it and melt.
  void _scattered(FsCtx ctx, _S s) {
    if (_scatteredV2(ctx, s)) return;
    final (:sc, :t, :b, :reduce, :idx, film: _) = s;
    kit.snowSurface(ctx, 'day', 2);
    kit.sparkle(ctx, t, 'scs', n: 70);
    final n = sc.photos.length;
    final layout = FsSlots.scattered[n] ?? FsSlots.scattered[6]!;
    final pw = n >= 5 ? 440.0 : 470.0;
    for (final (i, p) in sc.photos.take(layout.length).indexed) {
      final t0 = (1 + i) * b;
      final lt = t - t0 + 0.4 * b;
      if (lt < 0) continue;
      final land = FsEase.out(FsEase.clamp(lt / (0.45 * b)));
      final slot = layout[i];
      final cx = slot.x * w;
      final cy = slot.y * h;
      kit.print(
        ctx,
        _photo(p),
        cx,
        cy - (1 - land) * 60,
        pw,
        slot.rot * (reduce ? 1 : (1 + (1 - land) * 2)),
        scale: 1 + (1 - land) * 0.18,
        alpha: land,
        caption: p.captionOrTime,
        capSize: 54,
        shadow: 10 + 22 * (1 - land) + 8,
        flakes: reduce ? null : lt,
        flakeSeed: 'sc$idx$i',
      );
      if (!reduce) {
        kit.powder(
          ctx,
          'scp$idx$i',
          FsEase.clamp((lt - 0.35 * b) / (1.2 * b)),
          FsKit.rectPerim(cx - pw / 2, cy - pw / 2, pw, pw * 1.15),
          n: 70,
          spread: 140,
        );
      }
    }
    final line = sc.line;
    if (line != null) {
      kit.lineBand(
        ctx,
        line,
        _seg(t, (n + 1) * b, (n + 2) * b),
        FsBand.snow,
        1760,
      );
    }
  }

  // 5.8 Icicle line — prints develop one every 0.9 b under frame 08's
  // icicles; drops fall from its real tips.
  void _icicle(FsCtx ctx, _S s) {
    if (_icicleV2(ctx, s)) return;
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    final n = sc.photos.length;
    final plate = n >= 5
        ? FsPlate.p08x5
        : n == 4
        ? FsPlate.p08x4
        : FsPlate.p08x3;
    final slots = n >= 5
        ? FsSlots.icicle
        : n == 4
        ? FsSlots.icicle.sublist(0, 4)
        : FsSlots.icicle.sublist(1, 4);
    final shown = sc.photos.take(slots.length).toList();
    ctx.scoped(() {
      kit.push(
        ctx,
        reduce ? 1 : 1 + 0.035 * _seg(t, 0, sc.beats * b),
        cy: 1000,
      );
      for (final (i, p) in shown.indexed) {
        final dev = _seg(t, (0.3 + i * 0.9) * b, (1.3 + i * 0.9) * b);
        kit.inQuad(
          ctx,
          _photo(p),
          slots[i],
          alpha: reduce ? math.min(1, dev * 2) : FsEase.inOut(dev),
          fill: const Color(0xFFC7CDD3),
        );
      }
      kit.plate(ctx, plate);
      final twine = Path();
      if (n <= 3) {
        twine
          ..moveTo(-10, 806)
          ..quadraticBezierTo(150, 828, 312, 836);
      }
      if (n <= 4) {
        twine
          ..moveTo(800, 828)
          ..quadraticBezierTo(950, 815, 1090, 798);
      }
      ctx.strokePath(twine, const Color(0xFF9A7B58), 3.2);
      for (final (i, p) in shown.indexed) {
        final q = FsQuad.of(slots[i]);
        ctx.scoped(() {
          ctx.fade(_seg(t, (0.8 + i * 0.9) * b, (1.5 + i * 0.9) * b));
          ctx.translate(q.cx, q.cy + q.h / 2 + 34);
          ctx.rotate(q.a);
          final f = _text.fit(
            p.captionOrTime,
            FsFont.marker,
            q.w - 16,
            2,
            46,
            26,
          );
          final lh = f.size * 0.95;
          for (final (k, l) in f.lines.indexed) {
            _text.line(
              ctx,
              l,
              FsFont.marker,
              f.size,
              const Color(0xFF23262E),
              0,
              (k - (f.lines.length - 1) / 2) * lh,
              align: FsAlign.center,
              baseline: FsBaseline.middle,
            );
          }
        });
      }
      for (final (i, tip) in FsSlots.tips.indexed) {
        final per = 1.8 + fsRnd(['tip', i]) * 2.6;
        final ph = (t + fsRnd(['tph', i]) * per) % per;
        if (ph >= 1.1) continue;
        final at = FsFrame.at(tip);
        final dy = at.dy + 6 + 1100 * ph * ph * 0.5;
        ctx.fillPath(
          Path()..addOval(
            Rect.fromCenter(center: Offset(at.dx, dy), width: 12, height: 22),
          ),
          Color.fromRGBO(235, 245, 255, FsEase.clamp(1 - ph / 1.1) * 0.85),
        );
      }
    });
    final line = sc.line;
    if (line != null) {
      kit.lineBand(ctx, line, _seg(t, 1.5 * b, 2.5 * b), FsBand.blue, 1520);
    }
  }

  // 5.9 Film strip and montage — frame 01; sets of 5 swap every 3.5 b with
  // a frost flash; an empty frame stays frozen over.
  void _strip(FsCtx ctx, _S s) {
    if (_stripV2(ctx, s)) return;
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    final n = sc.photos.length;
    final sets = math.max(1, (n / 5).ceil());
    final setB = (sc.beats - 1) / sets;
    final k = math.min(sets - 1, (t / (setB * b)).floor());
    final lt = t - k * setB * b;
    const order = [2, 3, 1, 4, 0];
    final drift = reduce ? 0.0 : _seg(t, 0, sc.beats * b);
    ctx.scoped(() {
      ctx.translate(w / 2, h / 2);
      ctx.scale(1 + 0.03 * drift);
      ctx.translate(-w / 2 - 14 * drift, -h / 2 + 40 * drift);
      ctx.fillRect(FsFrame.rect, const Color(0xFFC9D6E3));
      for (final (fi, q) in FsSlots.strip.indexed) {
        final oi = order.indexOf(fi);
        final pi = k * 5 + oi;
        final p = pi < n && oi < math.min(5, n - k * 5) ? sc.photos[pi] : null;
        final appear = _seg(lt, oi * 0.35 * b, (oi * 0.35 + 0.7) * b);
        kit.inQuad(
          ctx,
          null,
          q,
          hasPhoto: false,
          fill: const Color(0xFFDCE6F0),
        );
        if (p != null) {
          kit.inQuad(
            ctx,
            _photo(p),
            q,
            zoom: 1.04 - 0.04 * appear,
            alpha: appear,
          );
        }
        final quad = FsQuad.of(q);
        ctx.scoped(() {
          ctx.canvas.clipPath(quad.path(3));
          ctx.translate(quad.cx, quad.cy);
          ctx.rotate(quad.a);
          ctx.fade(p != null ? (1 - appear) * 0.9 : 0.85);
          kit.texture(
            ctx,
            FsTexture.frostFull,
            Rect.fromLTWH(-quad.w / 2, -quad.h / 2, quad.w, quad.h),
          );
        });
      }
      kit.plate(ctx, FsPlate.p01);
    });
    if (sets > 1 && k > 0 && lt < 0.5 * b) {
      ctx.fillRect(
        FsFrame.rect,
        Color.fromRGBO(235, 243, 250, (1 - lt / (0.5 * b)) * 0.45),
      );
    }
    if (ctx.alpha > 0) {
      ctx.canvas.drawRect(
        FsFrame.rect,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = ui.Gradient.radial(
            const Offset(900, 900),
            560,
            [
              ctx.tint(const Color.fromRGBO(255, 200, 140, 0)),
              ctx.tint(const Color.fromRGBO(255, 200, 140, 0)),
              ctx.tint(
                Color.fromRGBO(255, 210, 150, 0.08 + 0.04 * math.sin(t)),
              ),
              ctx.tint(const Color.fromRGBO(255, 255, 255, 0)),
            ],
            const [0, 250 / 560, 250 / 560 + (1 - 250 / 560) * 0.85, 1],
          ),
      );
    }
    kit.snowfall(
      ctx,
      t + 30,
      seed: 'fsn',
      density: 0.35,
      bokeh: false,
      speed: reduce ? 0.5 : 1,
    );
    final set = sc.photos.skip(k * 5).take(5);
    final cp = set.where((p) => p.caption != null).firstOrNull;
    if (cp != null) {
      ctx.scoped(() {
        ctx.fade(_seg(lt, b, 1.6 * b));
        final f = _text.fit(cp.caption!, FsFont.marker, 520, 2, 58, 40);
        for (final (i, l) in f.lines.indexed) {
          _text.line(
            ctx,
            l,
            FsFont.marker,
            f.size,
            FsColors.ink,
            1020,
            1500 + i * f.size * 1.1,
            align: FsAlign.right,
            glow: const FsGlow(Color.fromRGBO(255, 255, 255, 0.9), 12),
          );
        }
      });
    }
    final line = sc.line;
    if (line != null) {
      kit.lineBand(ctx, line, _seg(t, 1.5 * b, 2.5 * b), FsBand.snow, 1700);
    }
  }

  static const _winOrder = {
    1: [0],
    2: [0, 3],
    3: [0, 3, 4],
    4: [0, 1, 2, 3],
    5: [0, 1, 2, 3, 4],
    6: [0, 1, 2, 3, 4, 5],
  };

  static Path _ellipse(double cx, double cy, double rx, double ry, double deg) {
    final p = Path()
      ..addOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
      );
    final a = deg * math.pi / 180;
    final c = math.cos(a);
    final s = math.sin(a);
    return p.transform(
      Float64List.fromList([c, s, 0, 0, -s, c, 0, 0, 0, 0, 1, 0, cx, cy, 0, 1]),
    );
  }

  // 5.10 Frosted window — one patch wiped clear per 1.25 b, showing a
  // photo behind the glass; captions finger-written under it.
  void _window(FsCtx ctx, _S s) {
    if (_windowV2(ctx, s)) return;
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    kit.plate(ctx, FsPlate.p09Frost);
    final n = math.min(6, sc.photos.length);
    const step = 1.25;
    final pane = kit.images.plate(FsPlate.p09);
    for (final (i, bi) in (_winOrder[n] ?? const <int>[]).indexed) {
      final e = FsSlots.window[bi];
      final p = sc.photos[i];
      final ex = e.x * w;
      final ey = e.y * h;
      final rx = e.rx * w;
      final ry = e.ry * w;
      final t0 = (0.6 + i * step) * b;
      final wp = FsEase.out(_seg(t, t0, t0 + 0.7 * b));
      if (wp <= 0) continue;
      final rx2 = rx * 1.45;
      final ry2 = ry * 1.5;
      ctx.scoped(() {
        ctx.canvas.clipRect(
          Rect.fromLTWH(ex - rx2, ey - ry2, rx2 * 2 * wp, ry2 * 2 + 260),
        );
        ctx.scoped(() {
          ctx.canvas.clipPath(
            _ellipse(ex, ey, rx + 6, ry + 6, e.deg.toDouble()),
          );
          kit.cover(
            ctx,
            _photo(p),
            ex - rx - 8,
            ey - ry - 8,
            rx * 2 + 16,
            ry * 2 + 16,
            zoom: reduce ? 1 : 1 + 0.03 * _seg(t, t0, sc.beats * b),
          );
        });
        ctx.canvas.clipPath(_ellipse(ex, ey, rx2, ry2 + 130, 0));
        if (pane != null) {
          ctx.drawImageRect(
            pane,
            Rect.fromLTWH(0, 0, pane.width.toDouble(), pane.height.toDouble()),
            FsFrame.rect,
          );
        }
      });
      final cap = p.caption;
      if (cap != null) {
        final f = _text.fit(cap, FsFont.hand, rx * 2.2, 2, 64, 44);
        _text.reveal(
          ctx,
          f,
          FsFont.hand,
          ex,
          ey + ry + 105,
          f.size * 1.02,
          FsAlign.center,
          _seg(t, t0 + 0.5 * b, t0 + 1.4 * b),
          (l, x, y) => _text.fingerInk(
            ctx,
            l,
            x,
            y,
            f.size,
            const Color.fromRGBO(38, 58, 88, 0.72),
          ),
        );
      }
    }
    final line = sc.line;
    if (line != null) {
      kit.lineBand(ctx, line, _seg(t, 1.6 * b, 2.6 * b), FsBand.blue, 1720);
    }
  }

  // 5.11 Note page — one large patch wiped clear, the strongest line
  // finger-written below it; its drips stop above the words.
  void _note(FsCtx ctx, _S s) {
    if (_noteV2(ctx, s)) return;
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    kit.plate(ctx, FsPlate.p09Frost);
    final line = sc.line ?? '';
    final ff = _text.fit(line, FsFont.hand, 920, 3, 108, 64);
    const cx = 540.0;
    const cy = 660.0;
    const rx = 400.0;
    const ry = 330.0;
    final wp = FsEase.out(_seg(t, 0.5 * b, 1.4 * b));
    if (wp > 0 && sc.photos.isNotEmpty) {
      final p = sc.photos.first;
      final dripTop = cy + ry * 0.9;
      // The words' top, less a margin: no drip runs into them.
      final dripMax = math.max(0.0, 1240 - ff.size * 0.85 - 36 - dripTop);
      ctx.scoped(() {
        ctx.canvas.clipRect(
          Rect.fromLTWH(
            cx - rx - 60,
            cy - ry - 60,
            (rx * 2 + 120) * wp,
            ry * 2 + 120 + dripMax + 20,
          ),
        );
        final patch = FsKit.blob(cx, cy, rx, ry, 'note', 0.06);
        ctx.scoped(() {
          ctx.canvas.clipPath(patch);
          kit.cover(
            ctx,
            _photo(p),
            cx - rx - 20,
            cy - ry - 20,
            rx * 2 + 40,
            ry * 2 + 40,
            zoom: reduce ? 1 : 1 + 0.03 * _seg(t, b, sc.beats * b),
          );
        });
        if (ctx.alpha > 0) {
          ctx.canvas.drawPath(
            patch,
            Paint()
              ..color = ctx.tint(const Color.fromRGBO(30, 42, 60, 0.55))
              ..style = PaintingStyle.stroke
              ..strokeWidth = 26
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
          );
        }
        ctx.strokePath(patch, const Color.fromRGBO(230, 240, 250, 0.35), 6);
        for (var d = 0; d < 4; d++) {
          final dl = math.min(
            dripMax,
            _seg(t, 1.2 * b, 3.5 * b) * (90 + fsRnd(['nd', d]) * 240),
          );
          if (dl <= 0) continue;
          final dx = cx - rx * 0.7 + d * rx * 0.45 + fsRnd(['ndx', d]) * 30;
          ctx.strokePath(
            Path()
              ..moveTo(dx, dripTop)
              ..lineTo(dx + 3, dripTop + dl),
            const Color.fromRGBO(40, 60, 90, 0.35),
            7,
            cap: StrokeCap.round,
          );
        }
      });
    }
    if (line.isEmpty) return;
    _text.reveal(
      ctx,
      ff,
      FsFont.hand,
      w / 2,
      1240,
      ff.size * 1.08,
      FsAlign.center,
      _seg(t, 1.6 * b, 1.6 * b + math.max(2 * b, line.length * 0.045)),
      (l, x, y) => _text.fingerInk(
        ctx,
        l,
        x,
        y,
        ff.size,
        const Color.fromRGBO(30, 48, 78, 0.78),
      ),
    );
  }

  // 5.12 Warm evening — prints drift down past the blue-hour window like
  // falling snow, the mug steaming.
  void _warm(FsCtx ctx, _S s) {
    if (_warmV2(ctx, s)) return;
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    kit.plate(ctx, FsPlate.p10);
    kit.steam(ctx, 548, 1560, t, 'mug10', 0.28);
    kit.snowfall(
      ctx,
      t + 40,
      seed: 'wes',
      density: 0.4,
      bokeh: false,
      speed: reduce ? 0.35 : 0.7,
    );
    for (final (i, p) in sc.photos.indexed) {
      final slot = FsSlots.warm[i % 4];
      final t0 = i * 1.1 * b;
      final lt = t - t0;
      if (lt < 0) continue;
      final im = _photo(p);
      final ar = FsEase.clamp(kit.aspectOf(im), 0.75, 1.45);
      final enter = FsEase.out(FsEase.clamp(lt / (1.2 * b)));
      final drift = reduce ? 0.0 : lt * 18;
      final pw = slot.w * w;
      final y = slot.y * h - (1 - enter) * 260 + drift;
      final rot = slot.rot + (reduce ? 0 : math.sin(lt * 0.6 + i) * 0.025);
      kit.print(
        ctx,
        im,
        slot.x * w,
        y,
        pw,
        rot,
        thin: true,
        ar: ar,
        alpha: enter,
        paper: const Color(0xFFD9CBB6),
        rim: const Color.fromRGBO(255, 180, 100, 0.45),
        shadow: 30,
        shadowCol: const Color.fromRGBO(0, 0, 0, 0.55),
        warm: const Color.fromRGBO(255, 160, 80, 0.10),
      );
      final cap = p.caption;
      if (cap != null) {
        ctx.scoped(() {
          ctx.fade(enter);
          final f = _text.fit(cap, FsFont.marker, 420, 2, 46, 30);
          for (final (k, l) in f.lines.indexed) {
            _text.line(
              ctx,
              l,
              FsFont.marker,
              f.size,
              FsColors.cream,
              slot.x * w,
              y + pw / ar / 2 + 66 + k * f.size * 1.05,
              align: FsAlign.center,
              glow: const FsGlow(Color.fromRGBO(0, 0, 0, 0.7), 10),
            );
          }
        });
      }
    }
    final line = sc.line;
    if (line != null) {
      ctx.scoped(() {
        ctx.fade(_seg(t, 1.5 * b, 2.5 * b));
        final f = _text.fit(line, FsFont.serif, 900, 3, 66, 46);
        for (final (i, l) in f.lines.indexed) {
          _text.line(
            ctx,
            l,
            FsFont.serif,
            f.size,
            FsColors.cream,
            w / 2,
            130 + i * f.size * 1.15,
            align: FsAlign.center,
            glow: const FsGlow(Color.fromRGBO(0, 0, 0, 0.7), 20),
          );
        }
      });
    }
  }

  /// The finale's snowflake for [n] prints (the engine's `flakeLayout`):
  /// ⌊n/6⌋ prints an arm in the spec's fill order, the rest strays.
  static FsFlakeLayout flakeLayout(int n) => _flakes[n] ??= () {
    final per = n ~/ 6;
    const order = [
      (1.0, 0.0),
      (2.0, 0.0),
      (3.0, 0.0),
      (2.75, -0.95),
      (2.75, 0.95),
      (4.0, 0.0),
      (3.85, -1.05),
      (3.85, 1.05),
      (5.0, 0.0),
      (1.95, -0.92),
      (1.95, 0.92),
      (6.0, 0.0),
    ];
    final arm = order.take(math.min(per, order.length)).toList();
    final maxR = arm.isEmpty
        ? 0.0
        : arm
              .map(
                (a) => math.sqrt(
                  math.pow(a.$1 + 0.55, 2) + math.pow(a.$2 * 0.92, 2),
                ),
              )
              .reduce(math.max);
    final unit = arm.isEmpty ? 250.0 : math.min(250.0, 515 / (maxR + 0.55));
    final items = <FsFlakeItem>[];
    for (var a = 0; a < 6; a++) {
      final ang = -math.pi / 2 + a * math.pi / 3;
      for (final q in arm) {
        final along = (q.$1 + 0.55) * unit;
        final side = q.$2 * unit * 0.92;
        items.add(
          FsFlakeItem(
            math.cos(ang) * along - math.sin(ang) * side,
            math.sin(ang) * along + math.cos(ang) * side,
            ang + math.pi / 2 + (q.$2 == 0 ? 0 : (q.$2 > 0 ? 0.35 : -0.35)),
            unit * (q.$2 != 0 ? 0.86 : (per <= 3 ? 1.08 : 0.98)),
          ),
        );
      }
    }
    final strays = [
      for (final s in FsSlots.strays.take(math.max(0, n - items.length)))
        FsFlakeItem(s.x * w, s.y * h, s.rot, 200),
    ];
    return FsFlakeLayout(items, strays, unit);
  }();

  static final _flakes = <int, FsFlakeLayout>{};

  // 5.14 Finale — every photo flies into a six-armed snowflake of prints
  // around a glowing hexagon; it turns slowly and snow thickens.
  void _finale(FsCtx ctx, _S s) {
    if (_finaleV2(ctx, s)) return;
    final (:sc, :t, :b, :reduce, idx: _, film: _) = s;
    kit.plate(ctx, FsPlate.p06);
    final all = sc.photos;
    final layout = flakeLayout(all.length);
    const cx = w / 2;
    const cy = 900.0;
    final spin = reduce ? 0.0 : _seg(t, 3 * b, sc.beats * b) * 0.12;
    ctx.scoped(() {
      ctx.translate(cx, cy);
      ctx.rotate(spin);
      final hp = FsEase.out(_seg(t, 2.5 * b, 4 * b));
      final hr = layout.unit * 0.62;
      ctx.scoped(() {
        ctx.fade(hp);
        if (ctx.alpha > 0) {
          ctx.canvas.drawCircle(
            Offset.zero,
            hr * 2.2,
            Paint()
              ..shader = ui.Gradient.radial(Offset.zero, hr * 2.2, [
                ctx.tint(const Color.fromRGBO(255, 240, 215, 0.9)),
                ctx.tint(const Color.fromRGBO(255, 240, 215, 0)),
              ]),
          );
        }
        final hex = Path();
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3 + math.pi / 6;
          i == 0
              ? hex.moveTo(math.cos(a) * hr, math.sin(a) * hr)
              : hex.lineTo(math.cos(a) * hr, math.sin(a) * hr);
        }
        hex.close();
        ctx.fillPath(hex, const Color.fromRGBO(210, 228, 245, 0.85));
        ctx.strokePath(hex, const Color.fromRGBO(255, 255, 255, 0.95), 5);
        ctx.rotate(-spin);
        kit.balloon(
          ctx,
          0,
          -hr * 0.08,
          hr * 0.55,
          FsBalloon.glass,
          t,
          glow: 1.4,
        );
      });
      final flyDur = 3 * b;
      for (final (i, it) in layout.items.indexed) {
        if (i >= all.length) break;
        final d0 = (i / layout.items.length) * flyDur * 0.7;
        final fp = FsEase.out(_seg(t, d0, d0 + 1.1 * b));
        if (fp <= 0) continue;
        final sx = (fsRnd(['fx', i]) - 0.5) * 2600;
        final sy = (fsRnd(['fy', i]) - 0.5) * 3400;
        kit.print(
          ctx,
          _finalePhoto(all[i]),
          FsEase.lerp(sx, it.x, fp),
          FsEase.lerp(sy, it.y, fp),
          it.size,
          FsEase.lerp(fsRnd(['fr', i]) * 3 - 1.5, it.rot, fp),
          shadow: 12,
          alpha: fp,
        );
      }
    });
    for (final (j, st) in layout.strays.indexed) {
      final k = layout.items.length + j;
      if (k >= all.length) break;
      final d0 = j * 0.3 * b;
      final fp = FsEase.out(_seg(t, d0, d0 + 1.6 * b));
      final dr = reduce ? 0.0 : t * 14;
      kit.print(
        ctx,
        _finalePhoto(all[k]),
        st.x + (1 - fp) * (st.x < w / 2 ? -500 : 500),
        st.y + dr,
        st.size,
        st.rot + (reduce ? 0 : math.sin(t * 0.5 + j) * 0.05),
        shadow: 30,
        alpha: fp,
      );
    }
    kit.snowfall(
      ctx,
      t + 50,
      seed: 'fin',
      density: 0.4 + 1.0 * _seg(t, 5 * b, 8 * b),
      speed: reduce ? 0.5 : 1,
    );
  }

  // 5.15 Ending — the name, dates and counts pressed into clean snow right
  // of the trail, then the signature band.
  void _ending(FsCtx ctx, _S s) {
    if (_endingV2(ctx, s)) return;
    final (:film, :sc, :t, :b, idx: _, reduce: _) = s;
    _dayBase(ctx, s, FsPlate.p05Clean, still: true);
    const cx = 700.0;
    const maxW = 600.0;
    final f = _text.pressedBlock(
      ctx,
      film.title,
      cx,
      1060,
      maxW,
      132,
      72,
      3,
      FsAlign.center,
      p: _seg(t, 0.4 * b, 2.4 * b),
    );
    final yd = 1060 + (f.lines.length - 1) * f.size * 1.05 + 110;
    final dates = film.dateLabel;
    if (dates.isNotEmpty) {
      ctx.scoped(() {
        ctx.fade(_seg(t, 2.2 * b, 3 * b));
        _text.pressedBlock(
          ctx,
          dates,
          cx,
          yd,
          maxW,
          60,
          40,
          2,
          FsAlign.center,
          ink: const Color.fromRGBO(30, 55, 100, 0.9),
        );
      });
    }
    final counts = film.countsLabel;
    if (counts.isNotEmpty) {
      ctx.scoped(() {
        ctx.fade(_seg(t, 3 * b, 4 * b));
        final fc = _text.fit(counts, FsFont.mono, 640, 2, 34, 24);
        for (final (i, l) in fc.lines.indexed) {
          _text.line(
            ctx,
            l,
            FsFont.mono,
            fc.size,
            const Color.fromRGBO(16, 32, 64, 0.95),
            cx,
            yd + 120 + i * fc.size * 1.4,
            align: FsAlign.center,
            glow: const FsGlow(Color.fromRGBO(255, 255, 255, 0.7), 8),
          );
        }
      });
    }
    ctx.scoped(() {
      ctx.fade(_seg(t, 4 * b, 5 * b));
      kit.gradV(ctx, 1600, 1920, const [
        (0, Color.fromRGBO(14, 26, 52, 0)),
        (0.35, Color.fromRGBO(14, 26, 52, 0.55)),
        (1, Color.fromRGBO(14, 26, 52, 0.7)),
      ], const Rect.fromLTWH(0, 1600, w, 320));
      kit.balloon(
        ctx,
        w / 2 - 150,
        1772,
        28,
        FsBalloon.mark,
        t,
        col: FsColors.cream,
        withFlame: true,
      );
      _text.line(
        ctx,
        'Storyni',
        FsFont.serifUp,
        56,
        FsColors.cream,
        w / 2 - 108,
        1792,
      );
      final sig = film.signature;
      if (sig.isNotEmpty) {
        _text.line(
          ctx,
          sig,
          FsFont.serif,
          38,
          FsColors.cream,
          w / 2,
          1856,
          align: FsAlign.center,
        );
      }
    });
    kit.snowfall(
      ctx,
      t + 60,
      seed: 'end',
      density: 0.25 * (1 - _seg(t, 4 * b, sc.beats * b) * 0.7),
      crystals: 2,
      speed: 0.6,
      bokeh: false,
    );
  }
}

typedef _S = ({
  FirstSnowStory film,
  FsScene sc,
  int idx,
  double t,
  double b,
  bool reduce,
});

class FsFlakeItem {
  const FsFlakeItem(this.x, this.y, this.rot, this.size);

  final double x;
  final double y;
  final double rot;
  final double size;
}

class FsFlakeLayout {
  const FsFlakeLayout(this.items, this.strays, this.unit);

  /// Prints on the arms, relative to the flake's centre.
  final List<FsFlakeItem> items;

  /// Prints drifting in front, in frame pixels.
  final List<FsFlakeItem> strays;

  /// The print size the arms are measured in.
  final double unit;
}
