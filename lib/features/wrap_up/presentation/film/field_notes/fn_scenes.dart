import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui';

import '../../../domain/entities/wrap_up_field_notes.dart';
import 'field_notes_story.dart';
import 'fn_ctx.dart';
import 'fn_motion.dart';
import 'fn_photos.dart';
import 'fn_props.dart';
import 'fn_random.dart';
import 'fn_text.dart';
import 'fn_timeline.dart';
import 'fn_tokens.dart';
import 'fn_words.dart';

/// The backgrounds a film draws on.
abstract interface class FnBackgroundSource {
  ui.Image? background(FnBg bg);
}

const _w = FnFrame.width;
const _h = FnFrame.height;
const _clamp = FnMotion.clamp;
const _lerp = FnMotion.lerp;
const _seg = FnMotion.seg;
const _eOut = FnMotion.eOut;
const _eInOut = FnMotion.eInOut;

/// A point of the route map (the engine's `routePoints`).
class _RoutePt {
  _RoutePt(this.x, this.y, this.name);

  final double x;
  final double y;
  final String? name;
  late Offset ctrl;
}

/// The engine's `renderFrame` and its 13 scene renderers (#494), drawing
/// one frame of a Field Notes film at time T into the 1080 × 1920 design
/// space. Every position is a fraction of its background; every random
/// choice is seeded, so a frame is the same on every render.
class FnFilmPainter {
  FnFilmPainter({
    required this.story,
    required this.timeline,
    required this.photos,
    required this.backgrounds,
    required this.text,
    this.grain,
    this.season = FnSeason.green,
  }) : words = FnWords(story),
       _index = {for (final (i, p) in story.finalePhotos.indexed) p.id: i};

  final FieldNotesStory story;
  final FnTimeline timeline;
  final FnPhotoPainter photos;
  final FnBackgroundSource backgrounds;
  final FnText text;
  final ui.Image? grain;
  final FnSeason season;
  final FnWords words;
  final Map<String, int> _index;
  List<_RoutePt>? _route;

  FnBackground _bg(FnBg key) => FnBackgrounds.tables[season]![key]!;

  /// The engine's `renderFrame`.
  void paint(Canvas canvas, double time, {bool reduce = false}) {
    final ctx = FnCtx(canvas);
    final t = _clamp(time, 0, math.max(0, timeline.total - 1e-4));
    final xf = timeline.crossfade;
    ctx.fillRect(const Rect.fromLTWH(0, 0, _w, _h), FnColors.base);
    final i = timeline.indexAt(t);
    final sc = timeline.scenes[i];
    final into = t - sc.start;
    if (i > 0 && into < xf) {
      // Crossfade: the previous scene held on its last frame.
      _scene(ctx, i - 1, sc.start - 1e-3, reduce);
      ctx.alpha = _eInOut(into / xf);
      _scene(ctx, i, t, reduce);
      ctx.alpha = 1;
    } else {
      _scene(ctx, i, t, reduce);
    }
    if (t < 0.5) {
      ctx.fillRect(
        const Rect.fromLTWH(0, 0, _w, _h),
        FnColors.black.withValues(alpha: 1 - t / 0.5),
      );
    }
    _grainAndVignette(canvas, t);
  }

  void _grainAndVignette(Canvas canvas, double t) {
    const frame = Rect.fromLTWH(0, 0, _w, _h);
    final tile = grain;
    if (tile != null) {
      final g = fnRng((t * 12).floor() + 1);
      final ox = -g.next() * 256;
      final oy = -g.next() * 256;
      canvas.drawRect(
        frame,
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, 0.07)
          ..blendMode = BlendMode.overlay
          ..shader = ImageShader(
            tile,
            TileMode.repeated,
            TileMode.repeated,
            Float64List.fromList([
              1,
              0,
              0,
              0,
              0,
              1,
              0,
              0,
              0,
              0,
              1,
              0,
              ox,
              oy,
              0,
              1,
            ]),
          ),
      );
    }
    canvas.drawRect(
      frame,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(_w / 2, _h / 2),
          _h * 0.75,
          const [Color.fromRGBO(0, 0, 0, 0), Color.fromRGBO(24, 14, 4, 0.28)],
          const [0.35 / 0.75, 1],
        ),
    );
  }

  void _scene(FnCtx ctx, int i, double time, bool reduce) {
    final ts = timeline.scenes[i];
    final t = _clamp(time - ts.start, 0, ts.dur);
    final p = ts.dur <= 0 ? 1.0 : t / ts.dur;
    final sc = ts.scene;
    ctx.scoped(() {
      final o = _Scene(ctx, sc, i, t, p, reduce);
      switch (sc.type) {
        case WrapUpFnSceneType.opening:
          _opening(o);
        case WrapUpFnSceneType.plan:
          _plan(o);
        case WrapUpFnSceneType.daytrans:
          story.variant == WrapUpFnVariant.route ? _route_(o) : _camp(o);
        case WrapUpFnSceneType.chapter:
          _chapter(o);
        case WrapUpFnSceneType.hero:
          _hero(o);
        case WrapUpFnSceneType.lake:
          _lake(o);
        case WrapUpFnSceneType.specimen:
          _specimen(o);
        case WrapUpFnSceneType.filmstrip:
          _filmstrip(o);
        case WrapUpFnSceneType.note:
          _note(o);
        case WrapUpFnSceneType.campfire:
          _campfire(o);
        case WrapUpFnSceneType.roll:
          _roll(o);
        case WrapUpFnSceneType.finale:
          _finale(o);
        case WrapUpFnSceneType.closing:
          _closing(o);
      }
    });
  }

  // ---------------------------------------------------------------- shared

  /// The engine's `camera`: a slow zoom (and drift) about (cx, cy); none
  /// under reduce motion, which holds the closer of the two framings.
  void _camera(
    _Scene o,
    double from,
    double to, {
    double dx = 0,
    double dy = 0,
    double cx = _w / 2,
    double cy = _h / 2,
  }) {
    var a = from;
    var b = to;
    var mx = dx;
    var my = dy;
    if (o.reduce) {
      a = b = math.max(1, math.min(from, to));
      mx = my = 0;
    }
    final e = _eInOut(o.p);
    final z = _lerp(a, b, e);
    o.ctx
      ..translate(cx + mx * e, cy + my * e)
      ..scale(z)
      ..translate(-cx, -cy);
  }

  /// The engine's `drawBg`: the background cover-fitted, then its grade.
  void _drawBg(FnCtx ctx, FnBg key, WrapUpFnTod tod, [double strength = 1]) {
    final bg = _bg(key);
    final img = backgrounds.background(key);
    if (img != null) {
      ctx.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        FnCover(bg).rect,
      );
    } else {
      ctx.fillRect(const Rect.fromLTWH(0, 0, _w, _h), FnColors.paper);
    }
    _grade(ctx, tod, strength);
  }

  /// The engine's `grade`: the time-of-day tint over everything drawn so
  /// far in the scene (the background, under the photos).
  void _grade(FnCtx ctx, WrapUpFnTod tod, [double strength = 1]) {
    final g = FnGrades.byTod[tod]!;
    if (strength <= 0) return;
    ctx.scoped(() {
      ctx.alpha = g.alpha * strength;
      ctx.fillRect(
        const Rect.fromLTWH(-_w, -_h, _w * 3, _h * 3),
        g.tint,
        blend: g.blend,
      );
    });
  }

  /// A photo's label: its caption, else its time (captions over times).
  ({String? text, FnFont font}) _labelOf(FnPhoto ph) {
    final cap = ph.caption;
    if (cap != null && cap.isNotEmpty) return (text: cap, font: FnFont.hand);
    final clock = ph.clock;
    return (text: clock.isEmpty ? null : clock, font: FnFont.label);
  }

  /// A single print's words: its caption, else the scene's note line —
  /// the server sends one only for a photo without a caption (#500).
  String? _words(FnPhoto ph, FnScene sc) {
    final cap = ph.caption;
    if (cap != null && cap.isNotEmpty) return cap;
    final line = sc.line;
    return line != null && line.isNotEmpty ? line : null;
  }

  double _aspect(FnPhoto ph) => fnAspect(photos.orientation(ph));

  bool _landscape(FnPhoto ph) =>
      photos.orientation(ph) == FnOrientation.landscape;

  String _dayStamp(FnScene sc) {
    final g = _group(sc);
    return g == null ? '' : words.dayStamp(g.firstDay, g.lastDay);
  }

  WrapUpFnGroup? _group(FnScene sc) {
    final i = sc.group;
    if (i == null || i < 0 || i >= story.groups.length) return null;
    return story.groups[i];
  }

  // ---------------------------------------------------------------- scenes

  void _opening(_Scene o) {
    final ctx = o.ctx;
    final bg = _bg(FnBg.trailhead);
    final cover = FnCover(bg);
    ctx.scoped(() {
      _camera(o, 1.08, 1.0, cy: _h * 0.62);
      _drawBg(ctx, FnBg.trailhead, WrapUpFnTod.dawn, 0.6);
      final r = cover.rectOf(bg.slot!);
      final pin0 = cover.at(bg.pin![0], bg.pin![1]);
      // The print slides up onto the sign and is pinned.
      final pp = _eOut(_seg(o.p, 0.12, 0.42));
      ctx.scoped(() {
        ctx.alpha = pp;
        ctx.translate(0, (1 - pp) * 80);
        photos.photo(ctx, o.sc.photos.first, r);
      });
      if (pp > 0.95) FnProps.pin(ctx, pin0.dx, pin0.dy, 11);
    });
    // The memory's name, written in the fog.
    final sky = cover.rectOf(bg.sky!);
    final f = text.fitTitle(
      story.title,
      FnFont.handBold,
      sky.width * 0.92,
      150,
      88,
    );
    final hh = text.written(
      ctx,
      f,
      _w / 2,
      sky.top + 70,
      font: FnFont.handBold,
      color: FnColors.inkBlue,
      align: FnAlign.center,
      p: _seg(o.p, 0.05, 0.5),
      halo: 0.85,
    );
    text.label(
      ctx,
      words.openingLine,
      _w / 2,
      sky.top + 70 + hh + 64,
      FnFont.label,
      34,
      FnColors.ink,
      align: FnAlign.center,
      alpha: _eOut(_seg(o.p, 0.45, 0.65)),
    );
    FnProps.stampRound(
      ctx,
      text,
      _w * 0.79,
      sky.top + hh + 250,
      92,
      words.ring,
      FnColors.stamp,
      -0.18,
      _seg(o.p, 0.55, 0.68),
      11,
    );
  }

  void _plan(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final bg = _bg(FnBg.plan);
    final cover = FnCover(bg);
    ctx.scoped(() {
      _camera(o, 1.0, 1.04, dy: 10);
      _drawBg(ctx, FnBg.plan, WrapUpFnTod.morning, 0.8);
      final up = cover.rectOf(bg.upper!);
      final lo = cover.rectOf(bg.lower!);
      final m = 60 * cover.s;
      text.written(
        ctx,
        FnFitted(96, [words.plan]),
        up.left + m,
        up.top + m - 10,
        font: FnFont.handBold,
        color: FnColors.inkBlue,
        p: _seg(p, 0.02, 0.18),
      );
      ctx.strokePath(
        Path()
          ..moveTo(up.left + m, up.top + m + 102)
          ..lineTo(up.left + m + 330 * _seg(p, 0.1, 0.22), up.top + m + 104),
        FnColors.inkBlue.withValues(alpha: 0.7),
        3,
      );
      final qs = story.quests.take(8).toList();
      const perPage = 4;
      final fernX = cover.at(bg.fern![0], 0).dx;
      final fernY = cover.at(0, bg.fern![1]).dy;
      for (final (i, q) in qs.indexed) {
        final upper = i < perPage;
        final page = upper ? up : lo;
        final k = i % perPage;
        final top = upper ? up.top + m + 150 : lo.top + m;
        final rowH = upper
            ? (up.height - m * 2 - 150) / perPage
            : (math.min(lo.height, fernY - lo.top) - m * 1.4) / perPage;
        final y = top + k * rowH;
        final x = page.left + m;
        final maxW =
            (upper ? page.right - m : math.min(page.right - m, fernX)) -
            x -
            70 -
            130;
        final appear = _seg(p, 0.12 + i * 0.07, 0.24 + i * 0.07);
        // The pencil checkbox.
        ctx.scoped(() {
          ctx.alpha = appear;
          ctx.strokePath(
            Path()..addRect(Rect.fromLTWH(x, y + 14, 44, 44)),
            FnColors.ink,
            3.2,
          );
        });
        final f = text.fit(q.text, FnFont.hand, maxW, 2, 58, 40);
        text.written(
          ctx,
          f,
          x + 72,
          y + (f.lines.length > 1 ? 0 : 8),
          font: FnFont.hand,
          p: appear,
          lh: 1,
        );
        final time = q.time;
        if (time != null) {
          final inset = !upper && fernX < page.right - m
              ? page.right - fernX
              : 0.0;
          text.label(
            ctx,
            time,
            page.right - m - inset,
            y + 50,
            FnFont.label,
            26,
            FnColors.ink.withValues(alpha: 0.8),
            align: FnAlign.right,
            alpha: appear,
          );
        }
        // The tick, drawn when done.
        final tick = _seg(p, 0.5 + i * 0.05, 0.6 + i * 0.05);
        if (q.done && tick > 0) {
          final pts = [
            Offset(x + 6, y + 34),
            Offset(x + 20, y + 52),
            Offset(x + 56, y - 2),
          ];
          const l1 = 0.35;
          final path = Path()..moveTo(pts[0].dx, pts[0].dy);
          if (tick < l1) {
            final q1 = Offset.lerp(pts[0], pts[1], tick / l1)!;
            path.lineTo(q1.dx, q1.dy);
          } else {
            final q2 = Offset.lerp(pts[1], pts[2], (tick - l1) / (1 - l1))!;
            path
              ..lineTo(pts[1].dx, pts[1].dy)
              ..lineTo(q2.dx, q2.dy);
          }
          ctx.strokePath(
            path,
            FnColors.stamp,
            7,
            cap: StrokeCap.round,
            join: StrokeJoin.round,
          );
        }
      }
      if (story.quests.length > 8) {
        text.label(
          ctx,
          '+${story.quests.length - 8}',
          lo.left + m,
          lo.bottom - m,
          FnFont.label,
          30,
          FnColors.ink,
          alpha: _seg(p, 0.7, 0.8),
        );
      }
    });
  }

  double _titleP(_Scene o) {
    final title = o.sc.title;
    return title == null
        ? 0
        : _seg(o.p, 0.25, 0.25 + 0.06 + title.length * 0.012);
  }

  /// The day transition over the painted route map.
  void _route_(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final sc = o.sc;
    final bg = _bg(FnBg.routemap);
    final cover = FnCover(bg);
    final area = cover.rectOf(bg.area!);
    final group = _group(sc);
    final from = group?.firstDay ?? 1;
    ctx.scoped(() {
      _camera(o, 1.0, 1.03, cy: area.top + area.height * 0.35);
      _drawBg(ctx, FnBg.routemap, WrapUpFnTod.morning, 0.3);
      final box = Rect.fromLTWH(
        area.left + 70,
        area.top + 70,
        area.width - 140,
        area.height * 0.56,
      );
      final pts = _route ??= _routePoints(box);
      if (pts.isEmpty) return;
      final idx = sc.group ?? 0;
      final cur = pts[math.min(idx, pts.length - 1)];
      final prev = idx > 0 && idx - 1 < pts.length ? pts[idx - 1] : null;
      // The route so far in pencil dashes, then today's leg drawing itself.
      final ink = FnColors.ink.withValues(alpha: 0.85);
      for (var k = 1; k < idx && k < pts.length; k++) {
        ctx.strokePath(
          Path()
            ..moveTo(pts[k - 1].x, pts[k - 1].y)
            ..quadraticBezierTo(
              pts[k].ctrl.dx,
              pts[k].ctrl.dy,
              pts[k].x,
              pts[k].y,
            ),
          ink,
          4.5,
          cap: StrokeCap.round,
          dash: const [14, 10],
        );
      }
      final lp = _eInOut(_seg(p, 0.1, 0.62));
      var bx = cur.x;
      var by = cur.y;
      if (prev != null) {
        final qp = _quadPt(prev, cur, lp);
        final leg = Path()..moveTo(prev.x, prev.y);
        for (var u = 0.02; u <= lp + 0.001; u += 0.02) {
          final q = _quadPt(prev, cur, math.min(u, lp));
          leg.lineTo(q.dx, q.dy);
        }
        ctx.strokePath(
          leg,
          ink,
          4.5,
          cap: StrokeCap.round,
          dash: const [14, 10],
        );
        bx = qp.dx;
        by = qp.dy;
      }
      void placeLabel(_RoutePt pt, double size, Color color, double a) {
        final right = pt.x > box.left + box.width * 0.62;
        text.label(
          ctx,
          pt.name!,
          pt.x + (right ? -22 : 22),
          pt.y - 18,
          FnFont.pencil,
          size,
          color,
          align: right ? FnAlign.right : FnAlign.left,
          alpha: a,
        );
      }

      for (final (k, pt) in pts.indexed) {
        if (k > idx) break;
        final on = k < idx || lp > 0.98 || prev == null;
        final dot = Path()
          ..addOval(Rect.fromCircle(center: Offset(pt.x, pt.y), radius: 12));
        ctx.fillPath(dot, on ? FnColors.stamp : FnColors.paper);
        ctx.strokePath(dot, FnColors.stamp, 3.5);
        if (k < idx && pt.name != null) placeLabel(pt, 32, ink, 1);
      }
      if (cur.name != null) {
        placeLabel(cur, 50, FnColors.inkBlue, _eOut(_seg(p, 0.6, 0.75)));
      }
      FnProps.balloon(
        ctx,
        bx,
        by - 68 + math.sin(o.t * 3) * (o.reduce ? 0 : 4),
        40,
        fill: const Color.fromRGBO(243, 234, 217, 0.92),
      );
    });
    // The DAY stamp and the chapter's title on a slip under the map.
    final slipY = area.top + area.height * 0.79;
    ctx.scoped(() {
      ctx.alpha = _eOut(_seg(p, 0.04, 0.14));
      FnProps.paperTag(
        ctx,
        _w / 2,
        slipY,
        area.width - 60,
        330,
        -0.01,
        'dslip$from',
      );
    });
    FnProps.stampBox(
      ctx,
      text,
      _w / 2,
      slipY - 78,
      _dayStamp(sc),
      84,
      FnColors.stamp,
      -0.05,
      _seg(p, 0.08, 0.2),
      'd$from',
    );
    final title = sc.title;
    if (title != null) {
      final f = text.fitTitle(title, FnFont.handBold, area.width - 140, 96, 64);
      text.written(
        ctx,
        f,
        _w / 2,
        slipY + (f.lines.length > 1 ? -12 : 8),
        font: FnFont.handBold,
        color: FnColors.inkBlue,
        align: FnAlign.center,
        p: _titleP(o),
      );
    }
  }

  /// The day transition at camp: one place, the morning camp in the
  /// day's light.
  void _camp(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final sc = o.sc;
    final from = _group(sc)?.firstDay ?? 1;
    final tod = sc.tod == WrapUpFnTod.morning ? WrapUpFnTod.dawn : sc.tod;
    final night = tod == WrapUpFnTod.night;
    ctx.scoped(() {
      _camera(o, 1.05, 1.0, cy: _h * 0.75);
      _drawBg(
        ctx,
        FnBg.campmorning,
        tod,
        tod == WrapUpFnTod.noon
            ? 1.6
            : night
            ? 1.75
            : 1.1,
      );
      if (night) {
        FnProps.stars(
          ctx,
          'camp$from',
          110,
          const Rect.fromLTWH(0, 0, _w, _h * 0.5),
          0.95,
          o.t,
        );
      }
    });
    FnProps.balloon(
      ctx,
      _lerp(150, _w - 170, _eInOut(p)),
      300 + math.sin(o.t * 2.4) * (o.reduce ? 0 : 6),
      44,
      color: night ? FnColors.paper : FnColors.inkBlue,
      fill: night
          ? const Color.fromRGBO(31, 50, 71, 0.6)
          : const Color.fromRGBO(243, 234, 217, 0.85),
    );
    FnProps.stampBox(
      ctx,
      text,
      _w / 2,
      560,
      _dayStamp(sc),
      92,
      night ? FnColors.paper : FnColors.stamp,
      -0.05,
      _seg(p, 0.08, 0.2),
      'd$from',
    );
    final title = sc.title;
    if (title != null) {
      final f = text.fitTitle(title, FnFont.handBold, _w - 200, 110, 72);
      text.written(
        ctx,
        f,
        _w / 2,
        660,
        font: FnFont.handBold,
        color: night ? FnColors.paper : FnColors.inkBlue,
        align: FnAlign.center,
        p: _titleP(o),
        halo: night ? 0 : 0.85,
      );
    }
  }

  /// The clothesline: prints pegged on the twine, the camera panning
  /// left to right.
  void _chapter(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final sc = o.sc;
    final bg = _bg(FnBg.clothes);
    final img = backgrounds.background(FnBg.clothes);
    final s = _h / bg.h;
    final dw = bg.w * s;
    final travel = dw - _w;
    final pan = o.reduce
        ? travel * 0.5
        : _lerp(travel * 0.04, travel * 0.96, _eInOut(p));
    ctx.scoped(() {
      ctx.translate(-pan, 0);
      if (img != null) {
        ctx.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          Rect.fromLTWH(0, 0, dw, _h),
        );
      }
      // The engine fills its fixed −W…2W band here, which slides off the
      // frame past half the pan; the grade follows the camera instead.
      ctx.scoped(() {
        ctx.translate(pan, 0);
        _grade(ctx, sc.tod, 0.7);
      });
      final tw = [for (final pt in bg.twine!) Offset(pt[0] * s, pt[1] * s)];
      double twY(double x) {
        for (var i = 1; i < tw.length; i++) {
          if (x <= tw[i].dx) {
            final u = (x - tw[i - 1].dx) / (tw[i].dx - tw[i - 1].dx);
            return _lerp(tw[i - 1].dy, tw[i].dy, u);
          }
        }
        return tw.last.dy;
      }

      final n = sc.photos.length;
      final x0 = travel * 0.04 + _w / 2;
      final x1 = travel * 0.96 + _w / 2;
      for (final (i, ph) in sc.photos.indexed) {
        final x = n == 1 ? (x0 + x1) / 2 : _lerp(x0, x1, i / (n - 1));
        final y = twY(x);
        final sway = o.reduce ? 0.0 : math.sin(o.t * 1.6 + i * 1.3) * 0.025;
        final rot = (fnRng('cl${ph.id}').next() - 0.5) * 0.08 + sway;
        final pw = _landscape(ph) ? 440.0 : 340.0;
        final lab = _labelOf(ph);
        ctx.scoped(() {
          ctx
            ..translate(x, y)
            ..rotate(rot);
          final ch =
              pw * _aspect(ph) +
              pw * 0.06 +
              (lab.text != null ? pw * 0.24 : pw * 0.066);
          photos.print(
            ctx,
            ph,
            0,
            ch / 2 + 6,
            pw,
            0,
            label: lab.text,
            labelFont: lab.font,
          );
          FnProps.peg(ctx, -pw * 0.3, 8);
          FnProps.peg(ctx, pw * 0.3, 8);
        });
      }
    });
    // The chapter's title in the misty sky, its line on a slip.
    var ty = 120.0;
    final title = sc.title;
    if (title != null) {
      final f = text.fitTitle(title, FnFont.handBold, _w - 200, 118, 80);
      ty +=
          text.written(
            ctx,
            f,
            _w / 2,
            ty,
            font: FnFont.handBold,
            color: FnColors.inkBlue,
            align: FnAlign.center,
            p: _seg(p, 0.03, 0.25),
            halo: 0.85,
          ) +
          40;
    }
    final line = sc.line;
    if (line != null) {
      final f = text.fit(line, FnFont.hand, _w - 320, 3, 62, 46);
      final hgt = f.lines.length * f.size * 1.12 + 64;
      ctx.scoped(() {
        ctx.alpha = _eOut(_seg(p, 0.2, 0.3));
        FnProps.paperTag(
          ctx,
          _w / 2,
          ty + hgt / 2,
          _w - 220,
          hgt,
          -0.012,
          'tag${o.i}',
        );
      });
      text.written(
        ctx,
        f,
        _w / 2,
        ty + 26,
        font: FnFont.hand,
        align: FnAlign.center,
        p: _seg(p, 0.26, 0.26 + 0.02 + line.length * 0.006),
      );
    }
  }

  void _hero(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final ph = o.sc.photos.first;
    ctx.scoped(() {
      _camera(o, 1.0, 1.05);
      _drawBg(ctx, FnBg.hero, o.sc.tod, 0.5);
    });
    final land = _landscape(ph);
    final pw = land ? 940.0 : 820.0;
    final phh = pw * _aspect(ph);
    final cy = 760 - (land ? 0 : 40);
    final z = o.reduce ? 1.0 : _lerp(1.0, 1.09, _eInOut(p));
    final enter = _eOut(_seg(p, 0, 0.18));
    ctx.scoped(() {
      ctx.alpha = enter;
      ctx
        ..translate(_w / 2, cy + (1 - enter) * 40)
        ..rotate(-0.012);
      ctx.fillRect(
        Rect.fromLTWH(-pw / 2 - 26, -phh / 2 - 26, pw + 52, phh + 52),
        FnColors.print,
        shadow: FnShadow.warm(blur: 40, dy: 16, a: 0.32),
      );
      photos.photo(ctx, ph, Rect.fromLTWH(-pw / 2, -phh / 2, pw, phh), zoom: z);
    });
    // Its caption, else its day's note line (#500), in the hand.
    final cap = _words(ph, o.sc);
    if (cap != null) {
      final f = text.fit(cap, FnFont.hand, _w - 220, 3, 78, 54);
      text.written(
        ctx,
        f,
        _w / 2,
        cy + phh / 2 + 80,
        font: FnFont.hand,
        align: FnAlign.center,
        p: _seg(p, 0.15, 0.15 + 0.06 + cap.length * 0.008),
      );
    } else {
      final sub = [
        if (ph.clock.isNotEmpty) ph.clock,
        if (ph.place != null && ph.place!.isNotEmpty) ph.place!,
      ].join('  ·  ');
      text.label(
        ctx,
        sub,
        _w / 2,
        cy + phh / 2 + 140,
        FnFont.label,
        36,
        FnColors.ink,
        align: FnAlign.center,
        alpha: _seg(p, 0.2, 0.35),
      );
    }
  }

  void _lake(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final ph = o.sc.photos.first;
    final bg = _bg(FnBg.lake);
    final shore = FnCover(bg).at(0, bg.shore!).dy;
    const pw = 800.0;
    final phh = pw * (_landscape(ph) ? 0.75 : 1);
    final top = shore - 60 - phh;
    const x = (_w - pw) / 2;
    ctx.scoped(() {
      _camera(o, 1.04, 1.0, cy: shore);
      _drawBg(ctx, FnBg.lake, o.sc.tod, 0.55);
      final enter = _eOut(_seg(p, 0, 0.2));
      ctx.scoped(() {
        ctx.alpha = enter;
        ctx.translate(0, (1 - enter) * -30);
        ctx.fillRect(
          Rect.fromLTWH(x - 20, top - 20, pw + 40, phh + 40),
          FnColors.print,
          shadow: FnShadow.warm(blur: 30, dy: 10, a: 0.25),
        );
        photos.photo(ctx, ph, Rect.fromLTWH(x, top, pw, phh));
      });
      // Its reflection, rippled row by row.
      final img = photos.source.image(ph.id);
      if (img != null) {
        final ry = shore + 60;
        const rows = 70;
        final rh = (phh + 40) / rows;
        final ih = img.height.toDouble();
        ctx.scoped(() {
          ctx.alpha = 0.42 * enter;
          for (var k = 0; k < rows; k++) {
            final v = k / rows;
            final off = o.reduce
                ? 0.0
                : math.sin(k * 0.55 + o.t * 3.2) * 5 * (0.3 + v);
            final sy = ih * (1 - v) - ih / rows;
            ctx.drawImageRect(
              img,
              Rect.fromLTWH(
                0,
                math.max(0, sy),
                img.width.toDouble(),
                ih / rows,
              ),
              Rect.fromLTWH(x + off, ry + k * rh, pw, rh + 1),
            );
          }
        });
      }
    });
    final cap = _words(ph, o.sc);
    final txt = cap ?? ph.clock;
    if (txt.isEmpty) return;
    final f = cap != null
        ? text.fit(txt, FnFont.hand, _w - 320, 2, 70, 50)
        : FnFitted(40, [txt]);
    final hgt = f.lines.length * f.size * 1.12 + 60;
    ctx.scoped(() {
      ctx.alpha = _eOut(_seg(p, 0.18, 0.3));
      FnProps.paperTag(ctx, _w / 2, _h - 230, _w - 240, hgt, 0.01, 'lk${o.i}');
    });
    text.written(
      ctx,
      f,
      _w / 2,
      _h - 230 - hgt / 2 + 24,
      font: cap != null ? FnFont.hand : FnFont.label,
      align: FnAlign.center,
      p: _seg(p, 0.25, 0.3 + txt.length * 0.008),
    );
  }

  /// The blanket board: prints dealt onto the picnic blanket, taped down.
  void _specimen(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final sc = o.sc;
    final bg = _bg(FnBg.blanket);
    final area = FnCover(bg).rectOf(bg.area!);
    ctx.scoped(() {
      _camera(o, 1.0, 1.04, dy: -10);
      _drawBg(ctx, FnBg.blanket, sc.tod, 0.45);
      final n = sc.photos.length;
      final cols = n <= 6 ? 2 : 3;
      final rows = (n / cols).ceil();
      final cw = area.width / cols;
      final chh = area.height / rows;
      final g = fnRng('sp${o.i}');
      final slots = [
        for (final (i, ph) in sc.photos.indexed)
          () {
            final c = i % cols;
            final r = i ~/ cols;
            final lastRow = r == rows - 1 && n % cols != 0;
            final offX = lastRow ? (cols - n % cols) * cw / 2 : 0.0;
            return (
              ph: ph,
              x:
                  area.left +
                  cw * (c + 0.5) +
                  offX +
                  (g.next() - 0.5) * cw * 0.14,
              y: area.top + chh * (r + 0.5) + (g.next() - 0.5) * chh * 0.1,
              rot: (g.next() - 0.5) * 0.16,
            );
          }(),
      ];
      final pw = math.min(cw * 0.78, chh * 0.62);
      for (final (i, sl) in slots.indexed) {
        final a = _seg(p, 0.04 + i * 0.07, 0.16 + i * 0.07);
        if (a <= 0) continue;
        final k = o.reduce ? 1.0 : _lerp(1.25, 1, _eOut(a));
        final ph = sl.ph;
        final land = _landscape(ph);
        final lab = _labelOf(ph);
        ctx.scoped(() {
          ctx.alpha = _clamp(a * 1.6);
          photos.print(
            ctx,
            ph,
            sl.x,
            sl.y,
            land ? pw * 1.12 : pw,
            sl.rot,
            scale: k,
            label: lab.text,
            labelFont: lab.font,
            labelP: _seg(p, 0.2 + i * 0.07, 0.34 + i * 0.07),
            blur: _lerp(40, 18, _eOut(a)),
            oy: _lerp(24, 8, _eOut(a)),
          );
        });
        if (a >= 1) {
          ctx.scoped(() {
            ctx
              ..translate(sl.x, sl.y)
              ..rotate(sl.rot);
            FnProps.tape(
              ctx,
              0,
              -(land ? pw * 1.12 * 0.75 : pw * 1.25) / 2 - 30,
              130,
              42,
              -0.06 + sl.rot,
              'tp${ph.id}',
            );
          });
        }
      }
    });
  }

  /// A strip of film negatives sliding along the trail.
  void _filmstrip(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final sc = o.sc;
    ctx.scoped(() {
      _camera(o, 1.0, 1.06, dy: -20, cy: _h * 0.4);
      _drawBg(ctx, FnBg.trail, sc.tod, 0.55);
    });
    final n = sc.photos.length;
    const fw = 560.0;
    const fh = 420.0;
    const gap = 40.0;
    const stripH = fh + 150;
    const cy = _h * 0.46;
    final len = n * (fw + gap) + gap;
    const sxA = 120.0;
    final sxB = math.min(120.0, _w - 120 - len);
    final sx = o.reduce
        ? _lerp(sxA, sxB, (_eInOut(p) * n).floor() / math.max(1, n - 1))
        : _lerp(sxA + 260, sxB, _eInOut(p));
    ctx.scoped(() {
      ctx
        ..translate(0, cy)
        ..rotate(-0.04);
      ctx.fillRect(
        Rect.fromLTWH(sx, -stripH / 2, len, stripH),
        FnColors.film,
        shadow: FnShadow.warm(blur: 30, dy: 14, a: 0.4),
      );
      const hole = Color(0xFFE9E0CF);
      for (var x = sx + 18; x < sx + len - 20; x += 46) {
        ctx.fillPath(
          Path()
            ..addRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(x, -stripH / 2 + 18, 26, 20),
                const Radius.circular(4),
              ),
            )
            ..addRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(x, stripH / 2 - 38, 26, 20),
                const Radius.circular(4),
              ),
            ),
          hole,
        );
      }
      for (final (i, ph) in sc.photos.indexed) {
        final x = sx + gap + i * (fw + gap);
        photos.photo(ctx, ph, Rect.fromLTWH(x, -fh / 2 - 12, fw, fh));
        final cap = ph.caption != null && ph.caption!.isNotEmpty;
        final lab = cap ? ph.caption! : ph.clock;
        if (lab.isNotEmpty) {
          final f = cap
              ? text.fit(lab, FnFont.pencil, fw - 20, 1, 34, 24)
              : FnFitted(28, [lab]);
          text.label(
            ctx,
            f.lines.join(' '),
            x + fw / 2,
            fh / 2 + 34,
            cap ? FnFont.pencil : FnFont.label,
            f.size,
            FnColors.filmText,
            align: FnAlign.center,
          );
        }
        final number = (_index[ph.id] ?? i) + 1;
        text.label(
          ctx,
          '${number.toString().padLeft(2, '0')}A',
          x + 8,
          -fh / 2 - 30,
          FnFont.label,
          20,
          const Color(0xFFD9A441),
        );
      }
    });
  }

  /// The field-notes page: the note's line in fountain-pen ink.
  void _note(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final sc = o.sc;
    final line = sc.line ?? '';
    final bg = _bg(FnBg.notes);
    final cover = FnCover(bg);
    ctx.scoped(() {
      _camera(o, 1.0, 1.035, dy: -24, cy: _h * 0.62);
      _drawBg(ctx, FnBg.notes, sc.tod, 0.35);
      final ph = sc.photos.first;
      photos.photo(ctx, ph, cover.rectOf(bg.slot!));
      final ar = cover.rectOf(bg.area!);
      const m = 56.0;
      final f = text.fit(line, FnFont.handBold, ar.width - m * 2, 4, 112, 70);
      final hgt = f.lines.length * f.size * 1.14;
      final y = ar.top + math.max(m, (ar.height - hgt) * 0.4);
      text.written(
        ctx,
        f,
        ar.left + m,
        y,
        font: FnFont.handBold,
        color: FnColors.inkBlue,
        lh: 1.14,
        p: _seg(p, 0.12, 0.12 + 0.08 + line.length * 0.0075),
      );
      final sig = [
        if (ph.place != null && ph.place!.isNotEmpty) ph.place!,
        words.noteDay(ph.day),
      ].join(' · ');
      text.label(
        ctx,
        '— $sig',
        ar.right - m,
        y + hgt + 70,
        FnFont.pencil,
        36,
        FnColors.ink.withValues(alpha: 0.85),
        align: FnAlign.right,
        alpha: _seg(p, 0.75, 0.85),
      );
    });
  }

  /// Prints rising in the warm air over the campfire.
  void _campfire(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final sc = o.sc;
    final bg = _bg(FnBg.campfire);
    final sky = FnCover(bg).rectOf(bg.sky!);
    ctx.scoped(() {
      _camera(o, 1.0, 1.03, cy: _h * 0.8);
      _drawBg(
        ctx,
        FnBg.campfire,
        sc.tod == WrapUpFnTod.night ? WrapUpFnTod.night : WrapUpFnTod.fire,
        0.35,
      );
      FnProps.stars(
        ctx,
        'cf${o.i}',
        40,
        Rect.fromLTWH(sky.left, 40, sky.width, sky.height * 0.6),
        _eOut(_seg(p, 0.2, 0.8)) * 0.8,
        o.t,
      );
    });
    final n = sc.photos.length;
    for (final (i, ph) in sc.photos.indexed) {
      final g = fnRng('cfp${ph.id}');
      final a = _seg(p, 0.05 + i * 0.1, 0.25 + i * 0.1);
      if (a <= 0) continue;
      final baseX =
          _w * (n == 1 ? 0.5 : _lerp(0.3, 0.7, i / (n - 1))) +
          (g.next() - 0.5) * 60;
      final rise = o.reduce ? 0.5 : _eOut(_seg(p, 0.05 + i * 0.1, 1));
      final y = _lerp(_h * 0.66, _h * (0.44 - (i % 2) * 0.1), rise);
      final x = baseX + (o.reduce ? 0 : math.sin(o.t * 1.3 + i * 2) * 18);
      final lab = _labelOf(ph);
      final rot =
          (g.next() - 0.5) * 0.22 + (o.reduce ? 0 : math.sin(o.t + i) * 0.03);
      ctx.scoped(() {
        ctx.alpha = _clamp(a * 2);
        photos.print(
          ctx,
          ph,
          x,
          y,
          n >= 3 ? 300 : 360,
          rot,
          label: lab.text,
          labelFont: lab.font,
          sa: 0.45,
        );
      });
    }
    final line = sc.line;
    if (line != null) {
      final f = text.fit(line, FnFont.hand, sky.width - 40, 3, 66, 48);
      final hgt = f.lines.length * f.size * 1.12 + 64;
      ctx.scoped(() {
        ctx.alpha = _eOut(_seg(p, 0.22, 0.32));
        FnProps.paperTag(
          ctx,
          _w / 2,
          150 + hgt / 2,
          sky.width + 40,
          hgt,
          0.012,
          'cf${o.i}',
        );
      });
      text.written(
        ctx,
        f,
        _w / 2,
        176,
        font: FnFont.hand,
        align: FnAlign.center,
        p: _seg(p, 0.3, 0.3 + 0.05 + line.length * 0.007),
      );
    }
  }

  /// The contact sheet of the first roll, its best frame circled.
  void _roll(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final sc = o.sc;
    ctx.scoped(() {
      _camera(o, 1.0, 1.02);
      _drawBg(ctx, FnBg.paper, WrapUpFnTod.noon, 0.2);
      const cols = 3;
      const rows = 4;
      const fw = 280.0;
      const fh = 210.0;
      const gx = 34.0;
      const gy = 120.0;
      const tw = cols * fw + (cols - 1) * gx;
      const x0 = (_w - tw) / 2;
      const y0 = 250.0;
      text.label(
        ctx,
        words.roll,
        x0,
        y0 - 60,
        FnFont.stamp,
        46,
        FnColors.stamp,
        alpha: _seg(p, 0, 0.1),
      );
      final shown = sc.photos.take(cols * rows).toList();
      for (final (i, ph) in shown.indexed) {
        final c = i % cols;
        final r = i ~/ cols;
        final x = x0 + c * (fw + gx);
        final y = y0 + r * (fh + gy);
        final a = o.reduce
            ? _seg(p, 0.05 + (i ~/ 3) * 0.12, 0.15 + (i ~/ 3) * 0.12)
            : _seg(p, 0.04 + i * 0.045, 0.06 + i * 0.045);
        if (a <= 0) continue;
        ctx.scoped(() {
          ctx.alpha = a;
          ctx.fillRect(
            Rect.fromLTWH(x - 10, y - 10, fw + 20, fh + 20),
            FnColors.film,
          );
          photos.photo(ctx, ph, Rect.fromLTWH(x, y, fw, fh));
          text.label(
            ctx,
            (i + 1).toString().padLeft(2, '0'),
            x,
            y + fh + 44,
            FnFont.label,
            24,
            FnColors.ink,
          );
          final cap = ph.caption != null && ph.caption!.isNotEmpty;
          text.label(
            ctx,
            cap ? '' : ph.clock,
            x + fw,
            y + fh + 44,
            FnFont.label,
            24,
            FnColors.ink.withValues(alpha: 0.8),
            align: FnAlign.right,
          );
        });
      }
      if (shown.isEmpty) return;
      // A grease-pencil circle round the strongest frame.
      var best = 0;
      for (final (i, ph) in shown.indexed) {
        if (ph.quality > shown[best].quality) best = i;
      }
      final cx = x0 + (best % cols) * (fw + gx) + fw / 2;
      final cy = y0 + (best ~/ cols) * (fh + gy) + fh / 2;
      final cp = _seg(p, 0.72, 0.9);
      if (cp > 0) {
        final path = Path();
        var first = true;
        for (var k = 0; k <= (cp * 1.08 * 100).floor(); k++) {
          final u = k / 100;
          final th = -1.2 + u * math.pi * 2;
          final px = cx + math.cos(th) * (fw * 0.66 + u * 10);
          final py = cy + math.sin(th) * (fh * 0.72 + u * 6);
          if (first) {
            path.moveTo(px, py);
            first = false;
          } else {
            path.lineTo(px, py);
          }
        }
        ctx.strokePath(
          path,
          const Color.fromRGBO(176, 52, 36, 0.85),
          9,
          cap: StrokeCap.round,
        );
      }
    });
  }

  /// Every photo flies into a mountain ridge; dusk falls and the balloon
  /// rises over it.
  void _finale(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final ph = o.sc.photos;
    final n = ph.length;
    if (n == 0) return;
    final dusk = _eInOut(_seg(p, 0.55, 0.95));
    ctx.scoped(() {
      _camera(o, 1.0, 1.04, cy: _h * 0.7);
      _drawBg(ctx, FnBg.mosaic, WrapUpFnTod.golden, 0.2);
      _grade(ctx, WrapUpFnTod.night, dusk * 0.9);
      FnProps.stars(
        ctx,
        'fin',
        120,
        const Rect.fromLTWH(0, 0, _w, _h * 0.5),
        dusk,
        o.t,
      );
      final tiles = fnMosaicTiles(n);
      final tsz = tiles.size;
      for (final (i, cell) in tiles.cells.indexed) {
        final g = fnRng('mo$i');
        final d = _seg(p, 0.02 + g.next() * 0.25, 0.3 + g.next() * 0.25);
        if (d <= 0) continue;
        final fx = _w / 2 + (g.next() - 0.5) * _w * 1.6;
        final fy = _h + 200 + g.next() * 400;
        final e = o.reduce ? 1.0 : _eOut(d);
        final x = _lerp(fx, cell.dx, e);
        final y = _lerp(fy, cell.dy, e);
        final spin = (1 - e) * (g.next() - 0.5) * 1.2;
        ctx.scoped(() {
          ctx.alpha = (o.reduce ? d : 1) * _lerp(1, 0.85, dusk);
          ctx
            ..translate(x, y)
            ..rotate(spin);
          ctx.fillRect(
            Rect.fromLTWH(-tsz / 2 - 3, -tsz / 2 - 3, tsz + 6, tsz + 6),
            FnColors.print,
          );
          photos.photo(
            ctx,
            ph[i % n],
            Rect.fromLTWH(-tsz / 2, -tsz / 2, tsz, tsz),
          );
        });
      }
    });
    final rise = _eInOut(_seg(p, 0.5, 1));
    if (rise > 0) {
      FnProps.balloon(
        ctx,
        _w * 0.5 + math.sin(o.t * 1.4) * (o.reduce ? 0 : 14),
        _lerp(_h * 0.62, _h * 0.18, rise),
        92,
        color: const Color(0xFFF4EAD8),
        fill: const Color.fromRGBO(147, 57, 42, 0.92),
        alpha: _clamp(rise * 3),
      );
    }
  }

  void _closing(_Scene o) {
    final ctx = o.ctx;
    final p = o.p;
    final bg = _bg(FnBg.closing);
    final cover = FnCover(bg);
    ctx.scoped(() {
      _camera(o, 1.0, 1.05, dy: 30, cy: _h * 0.7);
      _drawBg(ctx, FnBg.closing, WrapUpFnTod.golden, 0.35);
      photos.photo(ctx, o.sc.photos.first, cover.rectOf(bg.slot!));
      final pn = cover.at(bg.pin![0], bg.pin![1]);
      FnProps.pin(ctx, pn.dx, pn.dy, 11);
    });
    final sky = cover.rectOf(bg.sky!);
    final f = text.fitTitle(story.title, FnFont.handBold, _w - 180, 140, 88);
    final hh = text.written(
      ctx,
      f,
      _w / 2,
      140,
      font: FnFont.handBold,
      color: FnColors.inkBlue,
      align: FnAlign.center,
      p: _seg(p, 0.02, 0.3),
      halo: 0.85,
    );
    text.label(
      ctx,
      words.dateLabel,
      _w / 2,
      140 + hh + 70,
      FnFont.label,
      36,
      FnColors.ink,
      align: FnAlign.center,
      alpha: _seg(p, 0.25, 0.4),
    );
    final counts = words.counts.join('  ·  ');
    if (counts.isNotEmpty) {
      final cf = text.fit(counts, FnFont.hand, _w - 140, 2, 56, 40);
      text.written(
        ctx,
        cf,
        _w / 2,
        140 + hh + 100,
        font: FnFont.hand,
        align: FnAlign.center,
        p: _eOut(_seg(p, 0.35, 0.5)),
        halo: 0.85,
      );
    }
    FnProps.stampRound(
      ctx,
      text,
      _w / 2,
      math.min(sky.bottom - 150, 140 + hh + 380),
      96,
      words.ring,
      FnColors.stamp,
      0.12,
      _seg(p, 0.5, 0.62),
      12,
    );
    ctx.scoped(() {
      ctx.alpha = _eOut(_seg(p, 0.65, 0.8));
      FnProps.paperTag(ctx, _w / 2, _h - 120, 640, 96, -0.01, 'sig');
    });
    text.label(
      ctx,
      words.signature,
      _w / 2,
      _h - 108,
      FnFont.label,
      32,
      FnColors.ink,
      align: FnAlign.center,
      alpha: _seg(p, 0.68, 0.8),
    );
    final fade = _seg(p, 0.92, 1);
    if (fade > 0) {
      ctx.fillRect(
        const Rect.fromLTWH(0, 0, _w, _h),
        FnColors.black.withValues(alpha: fade),
      );
    }
  }

  // ---------------------------------------------------------------- route

  static Offset _quadPt(_RoutePt a, _RoutePt b, double u) {
    final c = b.ctrl;
    return Offset(
      (1 - u) * (1 - u) * a.x + 2 * (1 - u) * u * c.dx + u * u * b.x,
      (1 - u) * (1 - u) * a.y + 2 * (1 - u) * u * c.dy + u * u * b.y,
    );
  }

  /// The engine's `routePoints`: the day groups' stops projected from
  /// their GPS into [box] (2 or more with GPS), else laid out by a seeded
  /// zigzag down the map; each leg bends by a seeded amount.
  List<_RoutePt> _routePoints(Rect box) {
    final ch = story.groups;
    final g = fnRng('route${story.seed}');
    final withG = [
      for (final c in ch)
        if (c.lat != null && c.lng != null) c,
    ];
    final List<_RoutePt> pts;
    if (withG.length >= 2) {
      final lats = withG.map((c) => c.lat!);
      final lons = withG.map((c) => c.lng!);
      final la0 = lats.reduce(math.min);
      final la1 = lats.reduce(math.max);
      final lo0 = lons.reduce(math.min);
      final lo1 = lons.reduce(math.max);
      final sx = (box.width - 260) / math.max(1e-6, lo1 - lo0);
      final sy = (box.height - 300) / math.max(1e-6, la1 - la0);
      final s = math.min(sx, sy);
      final cxm = box.left + box.width / 2;
      final cym = box.top + box.height / 2;
      pts = [
        for (final c in ch)
          c.lat != null && c.lng != null
              ? _RoutePt(
                  cxm + (c.lng! - (lo0 + lo1) / 2) * s,
                  cym - (c.lat! - (la0 + la1) / 2) * s,
                  c.place,
                )
              : _RoutePt(
                  box.left + 130 + g.next() * (box.width - 260),
                  box.top + 150 + g.next() * (box.height - 300),
                  c.place,
                ),
      ];
    } else {
      pts = [
        for (final (i, c) in ch.indexed)
          _RoutePt(
            box.left +
                130 +
                ((i * 0.37 + g.next() * 0.3) % 1) * (box.width - 260),
            box.top +
                150 +
                (i / math.max(1, ch.length - 1)) * (box.height - 300),
            c.place,
          ),
      ];
    }
    for (final (i, pt) in pts.indexed) {
      if (i == 0) {
        pt.ctrl = Offset(pt.x, pt.y);
        continue;
      }
      final a = pts[i - 1];
      final mx = (a.x + pt.x) / 2;
      final my = (a.y + pt.y) / 2;
      final nx = -(pt.y - a.y);
      final ny = pt.x - a.x;
      final k = (g.next() - 0.5) * 0.5;
      pt.ctrl = Offset(mx + nx * k, my + ny * k);
    }
    return pts;
  }
}

/// The finale's tiles (the engine's `mosaicTiles`): square cells under a
/// two-peaked ridge in the sky, as large as still gives every photo (and
/// at least 80) a cell.
({double size, List<Offset> cells}) fnMosaicTiles(int n) {
  double prof(double x) {
    final a = 1180 - math.max(0, 640 - (x - 440).abs() * 1.35);
    final b = 1180 - math.max(0, 460 - (x - 800).abs() * 1.2);
    return math.min(a, b) + math.sin(x * 0.05) * 16;
  }

  final want = math.max(n, 80);
  for (var size = 150.0; size >= 30; size -= 3) {
    final step = size + 8;
    final cells = <Offset>[];
    for (var y = 1180 - size / 2; y > 400; y -= step) {
      for (var x = 60 + size / 2; x < _w - 60; x += step) {
        if (y - size * 0.35 > prof(x)) cells.add(Offset(x, y));
      }
    }
    if (cells.length >= want) return (size: size, cells: cells);
  }
  return _mosaicTiles0(n);
}

({double size, List<Offset> cells}) _mosaicTiles0(int n) {
  var cells = <Offset>[];
  const baseY = 1180.0;
  const peakX = 560.0;
  for (var size = 150.0; size >= 40; size -= 4) {
    cells = <Offset>[];
    final step = size + 10;
    for (var row = 0; row < 40; row++) {
      final y = baseY - row * step;
      final half = math.max(0.0, 470 - row * step * 0.62);
      if (half < size * 0.4) break;
      final off = row * step * 0.12;
      final x0 = peakX + off - half;
      final x1 = peakX + off + half;
      for (var x = x0 + size / 2; x <= x1 - size / 2 + 1; x += step) {
        cells.add(Offset(x, y));
      }
      final half2 = math.max(0.0, 300 - row * step * 0.7);
      if (half2 > size * 0.6) {
        for (
          var x = 880 - half2 + size / 2;
          x <= 880 + half2 - size / 2 + 1;
          x += step
        ) {
          if (x > x1 + size * 0.6) cells.add(Offset(x, y));
        }
      }
    }
    if (cells.length >= n) return (size: size, cells: cells);
  }
  return (size: 40, cells: cells);
}

/// One scene being drawn: `t` s into it, `p` of the way.
class _Scene {
  const _Scene(this.ctx, this.sc, this.i, this.t, this.p, this.reduce);

  final FnCtx ctx;
  final FnScene sc;

  /// Its index in the film (the engine's `sc.i`, for seeds).
  final int i;
  final double t;
  final double p;
  final bool reduce;
}
