import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../neon_night/neon_svg_path.dart';
import 'last_round_scene_spec.dart';
import 'last_round_story.dart';
import 'last_round_timeline.dart';
import 'lr_beat.dart';
import 'lr_motion.dart';
import 'lr_props.dart';
import 'lr_random.dart';
import 'lr_text.dart';
import 'lr_textures.dart';
import 'lr_tokens.dart';
import 'lr_type.dart';
import 'lr_words.dart';

/// A chapter's moments (#476), ported from `last-round.jsx` (LAST_ROUND_SPEC
/// §5.4–5.6): taped = `Split`, pile = `Burst`, strip = `Timeline`, last
/// orders = `Peak`. [lb] is the moment's local beat.
class LrMomentPainter {
  LrMomentPainter({
    required this.text,
    required this.words,
    required this.photos,
    required this.beat,
    this.reduced = false,
  });

  final LrText text;
  final LrWords words;
  final LrPhotoSource photos;
  final LrBeat beat;
  final bool reduced;

  double get _b => beat.beat;

  double _p(double lb, double at, double length, [double extra = 0]) =>
      LrMotion.p(lb * _b, at * _b + extra, length);

  double _flare(double lb, double at, double tau) =>
      LrMotion.flare(lb * _b, at * _b, tau);

  ui.Image? _image(LrPhoto p) => photos.large(p.id) ?? photos.thumb(p.id);

  /// The caption a print shows, never its time.
  static String? _caption(LrPhoto p) {
    final c = p.caption?.trim();
    return p.captionHidden || c == null || c.isEmpty ? null : c;
  }

  void paint(
    Canvas canvas,
    LastRoundStory story,
    LrMomentSpec spec,
    double lb,
  ) {
    final c = story.chapters[spec.chapter];
    if (spec.index >= c.moments.length) return;
    final out = 1 - LrMotion.p(lb * _b, spec.beats * _b - .18, .18);
    if (out <= 0) return;
    if (out < 1) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, out));
    }
    switch (c.moments[spec.index]) {
      case LrTaped(:final photos):
        _split(canvas, photos, spec, lb);
      case LrPile(:final photos):
        _burst(canvas, photos, spec, lb);
      case LrStrip(:final photos):
        _timeline(canvas, c, photos, spec, lb);
      case LrLastOrders(:final photos):
        _peak(canvas, c, photos, spec, lb);
    }
    if (out < 1) canvas.restore();
  }

  // --- Split: torn paper, before → after ----------------------------------

  static const _edge = [
    (0.0, 1500.0), (80.0, 1470.0), (150.0, 1490.0), (240.0, 1440.0), //
    (330.0, 1452.0), (420.0, 1400.0), (520.0, 1398.0), (610.0, 1350.0),
    (700.0, 1352.0), (790.0, 1300.0), (880.0, 1290.0), (960.0, 1240.0),
    (1030.0, 1236.0), (1080.0, 1200.0),
  ];

  static Path _lower(double dy) {
    final p = Path()..moveTo(_edge[0].$1, _edge[0].$2 + dy);
    for (final (x, y) in _edge.skip(1)) {
      p.lineTo(x, y + dy);
    }
    return p
      ..lineTo(1080, 1920)
      ..lineTo(0, 1920)
      ..close();
  }

  static final _splitArrow = parseNeonSvgPath(
    'M60 10 C70 110 90 210 80 320 M40 270 L80 322 L120 262',
  );
  static final _splitArrow2 = parseNeonSvgPath('M74 14 C82 120 98 210 86 314');

  void _split(Canvas canvas, List<LrPhoto> ps, LrMomentSpec spec, double lb) {
    final t1 = spec.beats * _b, t = lb * _b;
    final a = ps[0];
    final b = ps.length > 1 ? ps[1] : null;
    final tear = reduced ? _p(lb, 2, .3) : LrMotion.enter(_p(lb, 2, .45));
    double fl(int i) =>
        (reduced ? .5 : 1) *
        math.max(_flare(lb, 2.0 + i, .3), _flare(lb, 5.0 + i, .3));
    final in0 = LrMotion.enter(_p(lb, 0, .45));
    final in1 = LrMotion.enter(_p(lb, 2.5, .45));
    // The top half: the first photo, blurred and dim.
    LrProps.photo(
      canvas,
      _image(a),
      const Rect.fromLTWH(-60, -60, 1200, 1100),
      blur: 18,
      bright: .55,
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1080, 1100),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(0, 1100),
          const [Color.fromRGBO(60, 10, 6, .35), Color.fromRGBO(30, 12, 4, 0)],
          const [0, .7],
        ),
    );
    // The torn lower half rises.
    canvas
      ..save()
      ..translate(0, (1 - tear) * 900)
      ..drawPath(
        _lower(-16).shift(const Offset(0, -6)),
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, .5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawPath(_lower(-16), Paint()..color = LrColors.receipt)
      ..save()
      ..clipPath(_lower(0));
    LrProps.photo(
      canvas,
      _image(b ?? a),
      const Rect.fromLTWH(-60, 1100, 1200, 900),
      blur: 16,
      bright: .7,
    );
    const glowBox = Rect.fromLTWH(0, 1150, 1080, 770);
    canvas
      ..drawRect(
        glowBox,
        Paint()
          ..shader = ui.Gradient.linear(
            glowBox.topCenter,
            glowBox.bottomCenter,
            const [
              Color.fromRGBO(120, 70, 10, .25),
              Color.fromRGBO(30, 12, 2, .5),
            ],
          ),
      )
      ..save()
      ..translate(1080 * .55, 1150 + 770 * .2)
      ..scale(1, (770 * .4) / (1080 * .6))
      ..drawCircle(
        Offset.zero,
        1080 * .6,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, 1080 * .6, const [
            Color.fromRGBO(255, 200, 90, .55),
            Color.fromRGBO(255, 170, 60, 0),
          ]),
      )
      ..restore()
      ..restore()
      ..restore();
    final pops = <(Offset, double, double)>[];
    // Print 1, taped, slides down from the top.
    LrProps.print(
      canvas,
      text,
      rect: Rect.fromLTWH(80, 200 - (1 - in0) * 900, 880, 760),
      image: _image(a),
      rot: -3,
      flash: fl(0),
      lift: .5 + .4 * fl(0),
      scale: 1 + .03 * fl(0),
      tape: -2,
      kb: .12 * (1 - LrMotion.p(t, 0, t1)),
    );
    pops.add((const Offset(720, 380), 420, fl(0) * .9));
    if (b != null && lb >= 2.5) {
      LrProps.print(
        canvas,
        text,
        rect: Rect.fromLTWH(70, 1180 + (1 - in1) * 900, 690, 600),
        image: _image(b),
        rot: -2,
        flash: fl(1),
        lift: .5 + .4 * fl(1),
        scale: 1 + .03 * fl(1),
        kb: .12 * (1 - LrMotion.p(t, 2.5 * _b, t1 - 2.5 * _b)),
      );
      final tape = LrColors.tape.withValues(alpha: .8 * in1);
      LrProps.tapeStrip(
        canvas,
        const Rect.fromLTWH(20, 1700, 220, 64),
        rot: -34,
        colour: tape,
      );
      LrProps.tapeStrip(
        canvas,
        const Rect.fromLTWH(710, 1420, 64, 200),
        rot: 4,
        colour: tape,
      );
      pops.add((const Offset(560, 1330), 400, fl(1) * .9));
    }
    _timeTag(canvas, a.label, const Offset(100, 890), -6, _p(lb, 1, .28));
    // The hand-drawn arrow down.
    final arrow = _p(lb, 3, _b);
    if (arrow > 0) {
      canvas
        ..save()
        ..translate(520, 880);
      Paint ink(double w) => Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF111111);
      LrProps.drawPartial(canvas, _splitArrow, arrow, ink(9));
      LrProps.drawPartial(canvas, _splitArrow2, arrow, ink(4));
      canvas.restore();
    }
    // The red star, then the second time tag.
    final star = LrMotion.pop(_p(lb, 4, .3));
    if (star > 0 && b != null) {
      canvas
        ..save()
        ..translate(745, 1125)
        ..rotate(LrProps.rad(-10))
        ..scale(star)
        ..drawPath(
          _starPolygon(const Rect.fromLTWH(-45, -45, 90, 90)),
          Paint()..color = LrColors.red,
        )
        ..restore();
    }
    if (b != null) {
      _timeTag(canvas, b.label, const Offset(760, 1060), 5, _p(lb, 4, .28));
    }
    for (final (c, s, a) in pops) {
      LrProps.flashPop(canvas, c, s, a);
    }
  }

  /// The star sticker: `polygon(50% 0, 61% 35%, …)`.
  static Path _starPolygon(Rect r) {
    const pts = [
      (50, 0), (61, 35), (98, 35), (68, 57), (79, 91), //
      (50, 70), (21, 91), (32, 57), (2, 35), (39, 35),
    ];
    final p = Path();
    for (final (i, (x, y)) in pts.indexed) {
      final o = Offset(r.left + x / 100 * r.width, r.top + y / 100 * r.height);
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  /// A torn paper tag (`TimeTag`) with [label] in mono 72 (smaller, on up
  /// to two lines, for a caption), slammed in.
  void _timeTag(
    Canvas canvas,
    String? label,
    Offset at,
    double rot,
    double p,
  ) {
    if (label == null || p <= 0) return;
    var size = 72.0;
    var t = text.layout(label, LrType.mono(size, color: LrColors.ink));
    if (t.width > 420) {
      size = math.max(34, 72 * 420 / t.width);
      t = text.layout(
        label,
        LrType.mono(size, color: LrColors.ink, height: 1.15),
        maxWidth: 440,
      );
    }
    final w = t.width + 72, h = t.height + 52;
    final s = LrMotion.lerp(1.4, 1, LrMotion.slam(p));
    canvas
      ..save()
      ..translate(at.dx + w / 2, at.dy + h / 2)
      ..rotate(LrProps.rad(rot))
      ..scale(s)
      ..translate(-w / 2, -h / 2)
      ..saveLayer(
        Rect.fromLTWH(-30, -30, w + 60, h + 60),
        Paint()..color = Color.fromRGBO(0, 0, 0, (p * 4).clamp(0.0, 1.0)),
      );
    const pts = [
      (0.0, .06), (.08, 0.0), (.40, .04), (.70, 0.0), (1.0, .05), //
      (.97, .50), (1.0, .96), (.60, 1.0), (.30, .96), (.03, 1.0), (0.0, .50),
    ];
    final torn = Path()..moveTo(pts[0].$1 * w, pts[0].$2 * h);
    for (final (x, y) in pts.skip(1)) {
      torn.lineTo(x * w, y * h);
    }
    torn.close();
    canvas
      ..drawPath(
        torn.shift(const Offset(0, 8)),
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, .5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      )
      ..drawPath(
        torn,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(w * .35, h),
            const [Color(0xFFFBF9F4), Color(0xFFE7E2D7)],
          ),
      );
    t.paint(canvas, const Offset(36, 26));
    canvas
      ..restore()
      ..restore();
  }

  // --- Burst: prints slapped down, one a beat --------------------------------

  static const _burstSlots = [
    (70.0, 180.0, 560.0, 600.0, -5.0),
    (450.0, 460.0, 560.0, 600.0, 4.0),
    (60.0, 800.0, 560.0, 600.0, -2.5),
    (380.0, 1060.0, 500.0, 540.0, 3.5),
  ];

  void _burst(Canvas canvas, List<LrPhoto> ps, LrMomentSpec spec, double lb) {
    final t1 = spec.beats * _b, t = lb * _b;
    LrProps.ring(canvas, const Offset(1000, 960), 260);
    LrProps.ring(canvas, const Offset(90, 1600), 220, o: .35);
    LrProps.ring(canvas, const Offset(220, 1790), 240, o: .3);
    _roundCoaster(canvas, const Rect.fromLTWH(160, 1150, 390, 390));
    _wallBand(canvas);
    final shown = ps.take(4).toList();
    var flSum = 0.0;
    for (var i = 0; i < shown.length; i++) {
      flSum +=
          _flare(lb, LastRoundTimeline.pileSlap(i), .35) +
          _flare(lb, LastRoundTimeline.pilePickUp(i), .35);
    }
    final pops = <(Offset, double, double)>[
      (
        const Offset(600, 640),
        760,
        .45 + .35 * math.min(1.0, flSum) * (reduced ? .4 : 1),
      ),
    ];
    // Prints picked up are drawn on top.
    final order = [
      for (var i = 0; i < shown.length; i++) i,
    ];
    double fwdOf(int i) {
      final re = LastRoundTimeline.pilePickUp(i);
      return lb >= re && lb < re + 1 ? 1 - _p(lb, re + .6, .4 * _b) : 0;
    }

    order.sort(
      (x, y) => (fwdOf(x) > 0 ? 1 : 0).compareTo(fwdOf(y) > 0 ? 1 : 0),
    );
    for (final i in order) {
      final (x, y, w, h, rot) = _burstSlots[i];
      final at = LastRoundTimeline.pileSlap(i);
      if (lb < at) continue;
      final p = _p(lb, at, .28);
      final e = LrMotion.slam(p);
      final re = LastRoundTimeline.pilePickUp(i);
      final fl =
          (reduced ? .5 : 1.0) *
          math.max(_flare(lb, at, .3), _flare(lb, re, .35));
      final fwd = fwdOf(i);
      LrProps.print(
        canvas,
        text,
        rect: Rect.fromLTWH(x, y, w, h),
        image: _image(shown[i]),
        rot: rot + (1 - e) * (i.isOdd ? 9 : -9),
        flash: fl,
        lift: math.max(1 - e, fwd),
        scale: LrMotion.lerp(1.35, 1, e) * (1 + .06 * fwd),
        opacity: (p * 4).clamp(0.0, 1.0),
        kb: .1 * (1 - LrMotion.p(t, at * _b, t1 - at * _b)),
        label: shown[i].label,
        labelSize: 48,
        labelColour: const Color(0xFF2B2233),
      );
      pops.add((Offset(x + w * .72, y + h * .28), 420, fl * .9));
    }
    LrProps.slip(
      canvas,
      text,
      words.prints(ps.length, ps.first.takenAt),
      const Offset(48, 1760),
      rot: 1,
      opacity: _p(lb, 1, .3),
    );
    for (final (c, s, a) in pops) {
      LrProps.flashPop(canvas, c, s, a);
    }
  }

  /// The pub wall behind the table (`WALL_BG`): planks, grain, a warm
  /// lamp, a red neon spill and the skirting.
  static void _wallBand(Canvas canvas) {
    const band = Rect.fromLTWH(0, 0, 1080, 640);
    canvas
      ..drawRect(
        band.shift(const Offset(0, 10)),
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, .7)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15),
      )
      ..save()
      ..clipRect(band)
      ..drawRect(
        band,
        Paint()
          ..shader = ui.Gradient.linear(
            band.topCenter,
            band.bottomCenter,
            const [LrColors.wall, LrColors.wallLine],
          ),
      );
    final light = Paint()..color = const Color.fromRGBO(255, 190, 120, .035);
    final dark = Paint()..color = const Color.fromRGBO(0, 0, 0, .09);
    for (var x = 0.0; x < 1080; x += 19) {
      canvas
        ..drawRect(Rect.fromLTWH(x, 0, 2, 640), light)
        ..drawRect(Rect.fromLTWH(x + 9, 0, 3, 640), dark);
    }
    final seam = Paint()..color = const Color.fromRGBO(0, 0, 0, .55);
    for (var x = 148.0; x < 1080; x += 154) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 6, 640), seam);
    }
    void glow(Offset c, double rx, double ry, Color colour) {
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..scale(1, ry / rx)
        ..drawCircle(
          Offset.zero,
          rx,
          Paint()
            ..shader = ui.Gradient.radial(Offset.zero, rx, [
              colour,
              colour.withValues(alpha: 0),
            ]),
        )
        ..restore();
    }

    glow(
      const Offset(1080 * .18, 640 * .2),
      1080 * .6,
      640 * .7,
      const Color.fromRGBO(255, 178, 80, .55),
    );
    glow(
      const Offset(1080 * .9, 640 * .3),
      1080 * .4,
      640 * .6,
      const Color.fromRGBO(255, 60, 40, .25),
    );
    canvas
      ..drawRect(
        const Rect.fromLTWH(0, 614, 1080, 26),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, 614),
            const Offset(0, 640),
            const [Color(0xFF6A3A1C), Color(0xFF2A1408)],
          ),
      )
      ..restore();
  }

  /// A round cardboard coaster with a printed ring and a beer stain.
  static void _roundCoaster(Canvas canvas, Rect r) {
    final c = r.center;
    canvas
      ..drawCircle(
        c.translate(0, 8),
        r.width / 2,
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, .45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      )
      ..drawCircle(
        c,
        r.width / 2,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(r.left + r.width * .42, r.top + r.height * .38),
            r.width * .62,
            const [Color(0xFFEEDFBF), Color(0xFFD2BC92)],
          ),
      )
      ..drawCircle(
        c,
        r.width / 2 - 25,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = const Color.fromRGBO(110, 80, 40, .45),
      );
    final stain = Rect.fromLTWH(r.left + 120, r.top + 150, 170, 120);
    canvas
      ..save()
      ..translate(stain.center.dx, stain.center.dy)
      ..scale(1, 120 / 170)
      ..drawCircle(
        Offset.zero,
        85,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            85,
            const [
              Color.fromRGBO(150, 100, 40, .35),
              Color.fromRGBO(150, 100, 40, 0),
            ],
            const [0, .7],
          ),
      )
      ..restore();
  }

  // --- Timeline: prints along the counter -----------------------------------

  static const _tw = 460.0, _th = 540.0, _step = 540.0, _x0 = 90.0;
  static const _ty = 520.0;

  void _timeline(
    Canvas canvas,
    LrChapter c,
    List<LrPhoto> ps,
    LrMomentSpec spec,
    double lb,
  ) {
    final t1 = spec.beats * _b, t = lb * _b;
    final m = math.min(8, ps.length);
    double cx(int i) => _x0 + i * _step + _tw / 2;
    final minS = math.min(0.0, 1080 - 90 - (_x0 + (m - 1) * _step + _tw));
    double tgt(int j) =>
        j < 0 ? 0 : (540 - cx(math.min(j, m - 1))).clamp(minS, 0);
    final steps = LastRoundTimeline.stripSteps(ps.take(m).toList(), beat);
    final starts = <double>[];
    var at = LastRoundTimeline.stripFirst;
    for (final s in steps) {
      starts.add(at);
      at += s;
    }
    var cur = -1;
    for (var i = 0; i < m; i++) {
      if (lb >= starts[i]) cur = i;
    }
    final sx = cur < 0
        ? 0.0
        : LrMotion.lerp(
            tgt(cur - 1),
            tgt(cur),
            LrMotion.scroll(_p(lb, starts[cur], .35)),
          );
    // The strip, faded at both edges.
    const frame = Rect.fromLTWH(0, 0, 1080, 1920);
    canvas.saveLayer(frame, Paint());
    canvas
      ..save()
      ..translate(sx, 0);
    final pops = <(Offset, double, double)>[];
    for (var i = 0; i < m; i++) {
      final p = LrMotion.enter(_p(lb, 1, .4, .06 * i));
      if (p <= 0) continue;
      final on = i == cur;
      final hp = on ? (reduced ? _p(lb, starts[i], .15) : 1.0) : 0.0;
      final fl = hp * (reduced ? .4 : 1) * _flare(lb, starts[i], .3);
      final x = _x0 + i * _step;
      final rot = LrRandom(i * 41 + 7).next() * 6 - 3;
      canvas
        ..save()
        ..translate((1 - p) * 140, 0)
        // Bounded by the print and its label, in the strip's own (scrolled)
        // coordinates.
        ..saveLayer(
          Rect.fromLTWH(x - 200, 0, _tw + 400, 1920),
          Paint()..color = Color.fromRGBO(0, 0, 0, p),
        );
      LrProps.print(
        canvas,
        text,
        rect: Rect.fromLTWH(x, _ty - 30 * hp, _tw, _th),
        image: _image(ps[i]),
        rot: rot * (1 - .6 * hp),
        lift: .25 + .6 * hp,
        flash: fl,
        bright: .72 + .28 * hp,
        scale: 1 + .04 * hp,
        kb: .08 * (1 - LrMotion.p(t, 0, t1)),
      );
      final label = ps[i].label;
      if (label != null) {
        final colour = hp > .5 ? LrColors.chalkYellow : LrColors.chalk;
        final size = LrType.fit(label, _tw - 20, 72, .62);
        var lp = text.layout(
          label,
          LrType.hand(size, color: colour, shadows: LrType.chalkEdge(colour)),
          maxWidth: _tw,
          align: TextAlign.center,
        );
        if (lp.computeLineMetrics().length > 2) {
          lp = text.layout(
            label,
            LrType.hand(
              size * .8,
              color: colour,
              shadows: LrType.chalkEdge(colour),
            ),
            maxWidth: _tw,
            align: TextAlign.center,
          );
        }
        LrChalkMask.text(
          canvas,
          lp,
          Offset(x + _tw / 2, 1180),
          anchor: const Offset(.5, 0),
          opacity: .6 + .4 * hp,
        );
        if (on) {
          LrProps.markerCircle(
            canvas,
            Rect.fromLTWH(
              x + _tw / 2 - math.max(150, lp.width / 2 + 40),
              1160,
              math.max(300, lp.width + 80),
              math.max(120, lp.height + 48),
            ),
            reduced ? hp : _p(lb, starts[i], .2),
            colour: LrColors.chalkYellow,
          );
        }
      }
      pops.add((Offset(x + _tw * .7, _ty + 120), 380, fl));
      canvas
        ..restore()
        ..restore();
    }
    for (final (c, s, a) in pops) {
      LrProps.flashPop(canvas, c, s, a);
    }
    canvas.restore();
    // The edge mask: clear → opaque over 70 px on both sides.
    canvas
      ..drawRect(
        frame,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            Offset.zero,
            const Offset(1080, 0),
            const [
              Color(0x00000000),
              Color(0xFF000000),
              Color(0xFF000000),
              Color(0x00000000),
            ],
            const [0, 70 / 1080, 1010 / 1080, 1],
          ),
      )
      ..restore();
    final title = c.title.toUpperCase();
    final size = LrType.fit(title, 760, 130, .72);
    var tp = text.layout(
      title,
      LrType.hand(
        size,
        color: LrColors.chalk,
        shadows: LrType.chalkEdge(LrColors.chalk),
      ),
    );
    if (tp.width > 900) {
      tp = text.layout(
        title,
        LrType.hand(
          size * 900 / tp.width,
          color: LrColors.chalk,
          shadows: LrType.chalkEdge(LrColors.chalk),
        ),
      );
    }
    LrChalkMask.text(
      canvas,
      tp,
      const Offset(72, 150),
      reveal: reduced ? 1 : _p(lb, 0, .5),
      opacity: reduced ? _p(lb, 0, .3) : 1,
    );
  }

  // --- Peak: the best shots slapped down and doodled on ------------------------

  static const _wh = [
    (120.0, 430.0, 430.0, 470.0, -5.0),
    (560.0, 490.0, 430.0, 470.0, 4.0),
    (80.0, 890.0, 430.0, 470.0, -2.5),
    (520.0, 950.0, 430.0, 470.0, 3.0),
    (130.0, 1330.0, 410.0, 450.0, -4.0),
    (570.0, 1210.0, 380.0, 420.0, 5.0),
  ];

  static final _doodle = {
    'star': parseNeonSvgPath(
      'M50 5 L61 39 L97 39 L68 60 L79 95 L50 74 L21 95 L32 60 L3 39 L39 39 Z',
    ),
    'crown': parseNeonSvgPath(
      'M5 85 L12 25 L33 55 L50 12 L67 55 L88 25 L95 85 Z',
    ),
    'arrow': parseNeonSvgPath('M8 75 Q45 15 92 32 M70 14 L92 32 L70 50'),
    'lines': parseNeonSvgPath('M10 60 L42 22 M30 72 L62 34 M50 84 L82 46'),
    'hook': parseNeonSvgPath('M30 90 Q80 70 60 20 M44 30 L60 18 L72 34'),
  };

  static const _ink = Color(0xFF2B2233);
  static const _white = Color(0xFFFFFFFF);

  /// Per print: shape, x, y (of the print box), size (of its width),
  /// colour, filled sticker.
  static const _doodles = [
    [
      ('star', .1, .1, .13, _white, false),
      ('star', .72, .1, .13, _white, false),
      ('hook', .7, .55, .14, _white, false),
      ('star', .5, .88, .1, _ink, false),
    ],
    [
      ('crown', .68, .08, .2, _white, false),
      ('lines', .1, .06, .14, _white, false),
    ],
    [
      ('lines', .08, .08, .18, _white, false),
      ('smiley', .08, .82, .13, LrColors.red, true),
    ],
    [
      ('star', .1, .86, .11, _ink, false),
      ('star', .72, .08, .12, _white, false),
    ],
    [('blob', .66, .84, .18, Color(0xFFE04AA0), true)],
    [
      ('arrow', .34, .83, .26, _ink, false),
      ('crown', .74, .84, .13, Color(0xFFF2C230), true),
      ('lines', .68, .06, .14, _white, false),
    ],
  ];

  void _peak(
    Canvas canvas,
    LrChapter c,
    List<LrPhoto> ps,
    LrMomentSpec spec,
    double lb,
  ) {
    final t1 = spec.beats * _b, t = lb * _b;
    _peakProps(canvas);
    final shown = ps.take(6).toList();
    var flSum = _flare(lb, 0, .3) + _flare(lb, 7, .3);
    for (var i = 0; i < shown.length; i++) {
      flSum += _flare(lb, 2.0 + i, .3);
    }
    final pops = <(Offset, double, double)>[
      (
        const Offset(90, 140),
        560,
        .55 + .35 * math.min(1.0, flSum) * (reduced ? .4 : 1),
      ),
    ];
    for (final (i, photo) in shown.indexed) {
      final (x, y, w, h, rot) = _wh[i];
      final at = .25 * i;
      if (lb < at) continue;
      final p = _p(lb, at, .28);
      final e = LrMotion.slam(p);
      final hit = _flare(lb, 2.0 + i, .3);
      final fl =
          (reduced ? .5 : 1) *
          [hit, _flare(lb, 7, .3), .6 * _flare(lb, at, .25)].reduce(math.max);
      final dp = _p(lb, 2.0 + i, reduced ? .3 : .35);
      LrProps.print(
        canvas,
        text,
        rect: Rect.fromLTWH(x, y, w, h),
        image: _image(photo),
        rot: rot + (1 - e) * (i.isOdd ? 10 : -10),
        flash: fl,
        lift: math.max(1 - e, .25 + .5 * hit),
        scale: LrMotion.lerp(1.35, 1, e) * (1 + .03 * hit),
        opacity: (p * 4).clamp(0.0, 1.0),
        kb: .12 * (1 - LrMotion.p(t, 0, t1)),
        label: _caption(photo),
        labelColour: _ink,
      );
      // Doodles on the print, drawn on its frame.
      canvas
        ..save()
        ..translate(x + w / 2, y + h / 2)
        ..rotate(LrProps.rad(rot))
        ..translate(-w / 2, -h / 2)
        ..saveLayer(
          Rect.fromLTWH(-80, -80, w + 160, h + 160),
          Paint()..color = Color.fromRGBO(0, 0, 0, e),
        );
      final marks = i < _doodles.length ? _doodles[i] : const [];
      for (final (k, (shape, fx, fy, fs, col, filled)) in marks.indexed) {
        final dpk = (dp * 1.6 - k * .3).clamp(0.0, 1.0);
        _doodleAt(
          canvas,
          shape,
          Offset(fx * w, fy * h),
          fs * w * (filled ? 1.5 : 1),
          col,
          filled,
          dpk,
        );
      }
      canvas
        ..restore()
        ..restore();
      pops.add((Offset(x + w * .7, y + h * .28), 400, fl * .8));
    }
    for (final (c, s, a) in pops) {
      LrProps.flashPop(canvas, c, s, a);
    }
    // The title, marker on the table, and its underline.
    final title = c.title.toUpperCase();
    final size = LrType.fit(title, 640, 200, .7);
    final shadow = [
      const Shadow(
        color: Color.fromRGBO(0, 0, 0, .6),
        offset: Offset(0, 4),
        blurRadius: 14,
      ),
    ];
    var tp = text.layout(
      title,
      LrType.hand(size, color: LrColors.chalk, shadows: shadow),
    );
    if (tp.width > 960) {
      tp = text.layout(
        title,
        LrType.hand(
          size * 960 / tp.width,
          color: LrColors.chalk,
          shadows: shadow,
        ),
      );
    }
    LrText.draw(
      canvas,
      tp,
      const Offset(500, 150),
      anchor: const Offset(.5, 0),
      reveal: reduced ? 1 : _p(lb, 0, .5),
      opacity: reduced ? _p(lb, 0, .3) : 1,
    );
    final line = LrMotion.enter(_p(lb, .5, .4));
    if (line > 0) {
      final top = 150 + tp.height * 1.05 / 1.1;
      final path = Path()
        ..moveTo(160 + 5 * 680 / 700, top + 18)
        ..quadraticBezierTo(
          160 + 350 * 680 / 700,
          top + 4,
          160 + 695 * 680 / 700,
          top + 14,
        );
      LrProps.drawPartial(
        canvas,
        path,
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 9
          ..color = LrColors.chalk,
      );
    }
    LrProps.slip(
      canvas,
      text,
      words.prints(ps.length, ps.first.takenAt),
      const Offset(300, 1770),
      rot: -1,
      opacity: _p(lb, 1, .4),
    );
  }

  /// The table under the peak: two beer mats, a notebook, a pen, a
  /// square coaster.
  static void _peakProps(Canvas canvas) {
    void card(
      Rect r,
      double rot,
      double radius,
      Paint fill,
      void Function(Rect) inner,
    ) {
      canvas
        ..save()
        ..translate(r.center.dx, r.center.dy)
        ..rotate(LrProps.rad(rot));
      final box = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: r.width, height: r.height),
        Radius.circular(radius),
      );
      LrProps.boxShadow(
        canvas,
        box,
        dy: 8,
        blur: 16,
        colour: const Color.fromRGBO(0, 0, 0, .45),
      );
      canvas.drawRRect(box, fill);
      inner(box.outerRect);
      canvas.restore();
    }

    card(
      const Rect.fromLTWH(40, 860, 250, 330),
      -12,
      18,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-125, -165),
          const Offset(125, 165),
          const [LrColors.cardYellow, Color(0xFFC99A44)],
        ),
      (b) => canvas.drawRRect(
        RRect.fromRectAndRadius(b.deflate(18), const Radius.circular(12)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color.fromRGBO(110, 70, 20, .35),
      ),
    );
    card(
      const Rect.fromLTWH(-40, 1180, 230, 300),
      -8,
      18,
      Paint()..color = LrColors.cardGreen,
      (b) => canvas.drawRRect(
        RRect.fromRectAndRadius(b.deflate(20.5), const Radius.circular(12)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = LrColors.cardGreenLine,
      ),
    );
    card(
      const Rect.fromLTWH(870, 900, 230, 470),
      14,
      0,
      Paint()..color = LrColors.notebook,
      (b) {
        final rule = Paint()..color = const Color.fromRGBO(60, 50, 40, .16);
        for (var y = b.top + 26; y < b.bottom; y += 29) {
          canvas.drawRect(Rect.fromLTWH(b.left, y, b.width, 3), rule);
        }
      },
    );
    // The pen, from (930, 1340) at 55°.
    canvas
      ..save()
      ..translate(930, 1339)
      ..rotate(LrProps.rad(55));
    const pen = Rect.fromLTWH(0, -9, 300, 18);
    LrProps.boxShadow(
      canvas,
      RRect.fromRectAndRadius(pen, const Radius.circular(9)),
      dy: 4,
      blur: 8,
      colour: const Color.fromRGBO(0, 0, 0, .5),
    );
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(pen, const Radius.circular(9)),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, -9),
            const Offset(0, 9),
            const [Color(0xFF3A3A44), Color(0xFF15151A)],
          ),
      )
      ..restore();
    card(
      const Rect.fromLTWH(900, 1580, 300, 300),
      12,
      22,
      Paint()..color = LrColors.cardGreen,
      (b) => canvas.drawCircle(
        b.center,
        b.width / 2 - 40,
        Paint()..color = LrColors.cardGreenLine,
      ),
    );
  }

  /// One doodle ([shape] in a 100 box) at [at], [s] across, drawn to [p].
  static void _doodleAt(
    Canvas canvas,
    String shape,
    Offset at,
    double s,
    Color colour,
    bool filled,
    double p,
  ) {
    if (p <= 0) return;
    final k = s / 100;
    final shadow = Paint()
      ..color = const Color.fromRGBO(0, 0, 0, .35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1);
    if (shape == 'smiley' || shape == 'blob' || filled) {
      final pop = LrMotion.pop(p);
      final h = shape == 'blob' ? s * .66 : s;
      canvas
        ..save()
        ..translate(at.dx + s / 2, at.dy + h / 2)
        ..scale(pop)
        ..rotate(shape == 'blob' ? LrProps.rad(-8) : 0)
        ..translate(-s / 2, -h / 2);
      if (shape == 'smiley') {
        canvas
          ..scale(k)
          ..drawCircle(const Offset(50, 52), 46, shadow)
          ..drawCircle(const Offset(50, 50), 46, Paint()..color = _white)
          ..drawCircle(const Offset(50, 50), 40, Paint()..color = colour)
          ..drawCircle(
            const Offset(36, 40),
            5,
            Paint()..color = const Color(0xFF2B1A12),
          )
          ..drawCircle(
            const Offset(64, 40),
            5,
            Paint()..color = const Color(0xFF2B1A12),
          )
          ..drawPath(
            Path()
              ..moveTo(30, 58)
              ..quadraticBezierTo(50, 78, 70, 58),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFF2B1A12),
          );
      } else if (shape == 'blob') {
        canvas.scale(s / 120, h / 80);
        final outer = parseNeonSvgPath(
          'M10 40 C10 10 50 4 70 16 C90 6 116 20 108 44 C102 70 60 76 40 66 '
          'C20 74 10 60 10 40 Z',
        );
        final inner = parseNeonSvgPath(
          'M18 40 C18 16 50 12 68 22 C86 14 106 24 100 44 C94 64 60 68 42 60 '
          'C24 66 18 56 18 40 Z',
        );
        canvas
          ..drawPath(outer.shift(const Offset(0, 2)), shadow)
          ..drawPath(outer, Paint()..color = _white)
          ..drawPath(inner, Paint()..color = colour)
          ..drawPath(
            parseNeonSvgPath('M60 30 C70 34 80 30 88 36'),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFFF2C230),
          );
      } else {
        final path = _doodle[shape]!;
        canvas
          ..scale(k)
          ..drawPath(path.shift(const Offset(0, 2)), shadow)
          ..drawPath(path, Paint()..color = colour)
          ..drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..strokeJoin = StrokeJoin.round
              ..color = _ink,
          );
      }
      canvas.restore();
      return;
    }
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(k);
    LrProps.drawPartial(
      canvas,
      _doodle[shape]!,
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = colour,
    );
    canvas.restore();
  }
}
