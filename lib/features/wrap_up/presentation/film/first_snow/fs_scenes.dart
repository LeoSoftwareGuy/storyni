import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui';

import '../../../domain/entities/wrap_up_first_snow.dart';
import 'first_snow_story.dart';
import 'fs_draw.dart';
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
  FsScenes(this.kit);

  final FsKit kit;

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
    bool reduce = false,
  }) {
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

  ui.Image? _photo(FsPhoto p) => kit.images.photo(p.id);

  // 5.1 Opening — frame 04 with the memory's name written in the frost.
  void _opening(FsCtx ctx, _S s) {
    final (:film, :sc, :t, :b, :reduce, idx: _) = s;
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
      _seg(t, 1.5 * b, 4.5 * b),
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
      ctx.fade(_seg(t, 4.5 * b, 5.5 * b));
      final yd = math.max(1690.0, y0 + (ff.lines.length - 1) * lh + 150);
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

  // 5.2 The list: quests finger-written in the frost; a done one is wiped
  // (cut out of the frost layer) and ticked in amber.
  void _list(FsCtx ctx, _S s) {
    final (:film, :t, :b, idx: _, sc: _, reduce: _) = s;
    kit.plate(ctx, FsPlate.p09Frost);
    ctx.fillRect(FsFrame.rect, const Color.fromRGBO(225, 235, 245, 0.25));
    kit.balloon(
      ctx,
      w / 2,
      300,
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
          wp: _seg(t, (1 + i * 1.5) * b, (2 + i * 1.5) * b),
          dp: it.done ? _seg(t, (2 + i * 1.5) * b, (2.6 + i * 1.5) * b) : 0.0,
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
        ctx.strokePath(
          tick,
          FsColors.amberDeep,
          9,
          cap: StrokeCap.round,
          join: StrokeJoin.round,
        );
      }
    }
  }

  // 5.4 Hero — frame 02's ice frame; the photo under an ice slab that
  // cracks and shatters on b2 with a powder burst.
  void _hero(FsCtx ctx, _S s) {
    final (:sc, :t, :b, :reduce, :idx, film: _) = s;
    final p = sc.photos.first;
    final q = FsQuad.of(FsSlots.hero);
    final x = q.cx - q.w / 2;
    final y = q.cy - q.h / 2;
    final burst = 2 * b;
    ctx.fillRect(FsFrame.rect, const Color(0xFF7D93B0));
    final push = reduce ? 1.0 : 1 + 0.06 * _seg(t, burst, sc.beats * b);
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
        crack: _seg(t, 0.6 * b, burst),
        shatter: _seg(t, burst, burst + b),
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
        n: 260,
        spread: 300,
      );
    }
    kit.snowfall(
      ctx,
      t + 4,
      seed: 'herofg',
      density: 0.35,
      bokeh: false,
      speed: reduce ? 0.4 : 0.8,
    );
    final title = (p.caption ?? p.clock).toUpperCase();
    if (title.isNotEmpty || sc.counter.isNotEmpty) {
      ctx.scoped(() {
        ctx.fade(_seg(t, burst + 0.5 * b, burst + 1.5 * b));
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
            spacing: f.size * 0.12,
          );
        }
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
          _photo(all[i]),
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
        _photo(all[k]),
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
