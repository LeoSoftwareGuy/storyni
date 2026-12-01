import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../film_eases.dart';
import 'last_round_scene_spec.dart';
import 'last_round_story.dart';
import 'last_round_timeline.dart';
import 'lr_beat.dart';
import 'lr_props.dart';
import 'lr_random.dart';
import 'lr_text.dart';
import 'lr_tokens.dart';
import 'lr_type.dart';
import 'lr_words.dart';

/// A print's place in a moment: centre, width, tilt.
typedef LrSlot = ({Offset centre, double width, double angle});

/// A chapter's moments (#476): taped prints, a pile of prints in front of
/// the wall, the karaoke strip and Last orders. Times are local beats.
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

  void paint(
    Canvas canvas,
    LastRoundStory story,
    LrMomentSpec spec,
    double lb,
  ) {
    final c = story.chapters[spec.chapter];
    if (spec.index >= c.moments.length) return;
    switch (c.moments[spec.index]) {
      case LrTaped(:final photos):
        _taped(canvas, photos, lb);
      case LrPile(:final photos):
        _pile(canvas, photos, spec, lb);
      case LrStrip(:final photos):
        _strip(canvas, c, photos, lb);
      case LrLastOrders(:final photos):
        _lastOrders(canvas, photos, spec, lb);
    }
  }

  ui.Image? _image(LrPhoto p) => photos.large(p.id) ?? photos.thumb(p.id);

  static double _p(double lb, double from, double to) =>
      ((lb - from) / (to - from)).clamp(0.0, 1.0);

  // --- Taped prints -----------------------------------------------------

  void _taped(Canvas canvas, List<LrPhoto> ps, double lb) {
    final a = FilmEases.power2Out(_p(lb, 0, .6));
    _landscape(
      canvas,
      ps[0],
      Offset(513, 560 - 700 * (1 - a)),
      966,
      -.03,
      top: true,
    );
    // Torn kraft paper slides in under the second print.
    final paper = FilmEases.power2Out(_p(lb, 2, 2.6));
    if (paper > 0) {
      final dx = 500 * (1 - paper);
      final path = Path()..moveTo(700 + dx, 1300);
      final r = LrRandom(7);
      for (var x = 700.0; x <= 1100; x += 28) {
        path.lineTo(x + dx, 1300 - (x - 700) * .3 + (r.next() - .5) * 26);
      }
      path
        ..lineTo(1100 + dx, 1940)
        ..lineTo(700 + dx, 1940)
        ..close();
      canvas
        ..drawPath(
          path.shift(const Offset(-6, 8)),
          Paint()
            ..color = const Color(0x80000000)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        )
        ..drawPath(path, Paint()..color = LrColors.kraftDark);
    }
    _tag(canvas, ps[0].label, const Offset(225, 960), .05, _p(lb, .8, 1.1));
    // The marker arrow from the first print to the second.
    final arrow = _p(lb, 2.4, 3.2);
    if (arrow > 0) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 7
        ..color = const Color(0xFF15100C);
      final shaft = Path()
        ..moveTo(585, 900)
        ..cubicTo(590, 990, 580, 1100, 588, 1190);
      LrProps.drawPartial(canvas, shaft, arrow, paint);
      if (arrow >= 1) {
        canvas.drawPath(
          Path()
            ..moveTo(560, 1160)
            ..lineTo(588, 1195)
            ..lineTo(614, 1158),
          paint,
        );
      }
    }
    final b = FilmEases.power2Out(_p(lb, 3, 3.6));
    if (b > 0) {
      _landscape(
        canvas,
        ps[1],
        Offset(400, 1485 + 600 * (1 - b)),
        723,
        .02,
        top: false,
      );
    }
    final tagB = _p(lb, 3.8, 4.1);
    if (tagB > 0 && ps[1].label != null) {
      canvas.drawPath(
        LrProps.star(const Offset(735, 1125), 26),
        Paint()..color = LrColors.marker.withValues(alpha: tagB),
      );
    }
    _tag(canvas, ps[1].label, const Offset(915, 1125), -.04, tagB);
  }

  /// A landscape print with masking tape: across the top, or on two
  /// corners.
  void _landscape(
    Canvas canvas,
    LrPhoto photo,
    Offset centre,
    double width,
    double angle, {
    required bool top,
  }) {
    LrProps.polaroid(
      canvas,
      text,
      centre: centre,
      width: width,
      angle: angle,
      image: _image(photo),
      photoAspect: .72,
      marginRatio: .1,
    );
    final h = (width * .88 * .72 + width * .16) / 2;
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..rotate(angle);
    if (top) {
      LrProps.tape(
        canvas,
        Rect.fromCenter(
          center: Offset(-width * .08, -h),
          width: 380,
          height: 52,
        ),
        angle: -.02,
      );
    } else {
      LrProps.tape(
        canvas,
        Rect.fromCenter(
          center: Offset(-width / 2 + 30, h - 20),
          width: 150,
          height: 46,
        ),
        angle: .7,
      );
      LrProps.tape(
        canvas,
        Rect.fromCenter(
          center: Offset(width / 2 - 20, -h + 140),
          width: 46,
          height: 200,
        ),
        angle: .05,
      );
    }
    canvas.restore();
  }

  /// A paper tag with a print's label (its caption, else its time).
  void _tag(
    Canvas canvas,
    String? label,
    Offset centre,
    double angle,
    double p,
  ) {
    if (label == null || p <= 0) return;
    final style = LrType.mono(
      label.length <= 5 ? 58 : 36,
      color: LrColors.ink,
      weight: 600,
      letterSpacing: 0,
    );
    final t = text.layout(label, style, maxWidth: 380, align: TextAlign.center);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: t.width + 56,
      height: t.height + 40,
    );
    canvas
      ..save()
      ..translate(centre.dx, centre.dy + 20 * (1 - p))
      ..rotate(angle);
    LrProps.receipt(canvas, rect, zigBottom: false, colour: LrColors.print);
    LrText.draw(
      canvas,
      t,
      Offset.zero,
      anchor: const Offset(.5, .5),
      opacity: p,
    );
    canvas.restore();
  }

  // --- The pile ---------------------------------------------------------

  static const _pileSlots = <int, List<LrSlot>>{
    2: [
      (centre: Offset(400, 640), width: 640, angle: -.05),
      (centre: Offset(680, 1200), width: 600, angle: .05),
    ],
    3: [
      (centre: Offset(360, 520), width: 600, angle: -.06),
      (centre: Offset(760, 900), width: 520, angle: .06),
      (centre: Offset(420, 1300), width: 560, angle: -.03),
    ],
    4: [
      (centre: Offset(345, 450), width: 600, angle: -.07),
      (centre: Offset(825, 760), width: 420, angle: .07),
      (centre: Offset(330, 1095), width: 560, angle: -.03),
      (centre: Offset(640, 1335), width: 520, angle: .05),
    ],
  };

  void _pile(Canvas canvas, List<LrPhoto> ps, LrMomentSpec spec, double lb) {
    _wallBand(canvas);
    LrProps.roundCoaster(
      canvas,
      const Offset(380, 960),
      125,
      colour: LrColors.coaster,
    );
    final slots = _pileSlots[ps.length]!;
    for (final (k, photo) in ps.indexed) {
      final land = LastRoundTimeline.pileToss(k);
      final p = _p(lb, land - .45, land);
      if (p <= 0) continue;
      final s = slots[k];
      final from = s.centre + const Offset(260, 900);
      LrProps.polaroid(
        canvas,
        text,
        centre: Offset.lerp(from, s.centre, FilmEases.power2Out(p))!,
        width: s.width,
        angle: s.angle + (1 - p) * .5,
        image: _image(photo),
        label: photo.label,
        marginRatio: .14,
      );
      if (!reduced) {
        LrProps.glint(
          canvas,
          s.centre.translate(s.width * .2, -s.width * .25),
          s.width * .6,
          1 - _p(lb, land, land + 1.2),
        );
      }
    }
    _label(
      canvas,
      words.prints(ps.length, ps.last.takenAt),
      const Offset(45, 1790),
      _p(lb, 1, 1.4),
    );
  }

  /// The wooden wall band behind the table (0–620), with a ledge.
  void _wallBand(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(-40, -40, 1160, 660),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(0, 620),
          const [Color(0xFF2A160B), LrColors.wall],
        ),
    );
    final line = Paint()
      ..color = LrColors.wallLine
      ..strokeWidth = 4;
    for (var x = 20.0; x < 1080; x += 135) {
      canvas.drawLine(Offset(x, -40), Offset(x, 600), line);
    }
    canvas
      ..drawRect(
        const Rect.fromLTWH(-40, 596, 1160, 22),
        Paint()..color = const Color(0xFF5A3418),
      )
      ..drawRect(
        const Rect.fromLTWH(-40, 618, 1160, 30),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, 618),
            const Offset(0, 648),
            const [Color(0x99000000), Color(0x00000000)],
          ),
      );
  }

  /// A small paper label ("4 PRINTS · 20:41").
  void _label(Canvas canvas, String s, Offset topLeft, double p) {
    if (p <= 0) return;
    final t = text.layout(s, LrType.mono(26, color: LrColors.ink, weight: 600));
    final rect = Rect.fromLTWH(
      topLeft.dx,
      topLeft.dy + 12 * (1 - p),
      t.width + 36,
      t.height + 20,
    );
    LrProps.receipt(canvas, rect, zigBottom: false);
    LrText.draw(canvas, t, rect.topLeft.translate(18, 10), opacity: p);
  }

  // --- The strip ----------------------------------------------------------

  static const _stripGap = 570.0;
  static const _stripWidth = 480.0;

  void _strip(Canvas canvas, LrChapter c, List<LrPhoto> ps, double lb) {
    final title = c.title.toUpperCase();
    var size = 110.0;
    final w = text
        .layout(title, LrType.chalk(size, color: LrColors.chalk))
        .width;
    if (w > 820) size *= 820 / w;
    LrText.draw(
      canvas,
      text.layout(
        title,
        LrType.chalk(size, color: LrColors.chalk, onPhoto: true),
      ),
      const Offset(60, 195),
      anchor: const Offset(0, .5),
      reveal: _p(lb, 0, 1),
    );
    final steps = LastRoundTimeline.stripSteps(ps, beat);
    final f = stripIndex(lb, steps);
    for (final (k, photo) in ps.indexed) {
      final x = 540 + (k - f) * _stripGap;
      if (x < -_stripWidth || x > 1080 + _stripWidth) continue;
      LrProps.polaroid(
        canvas,
        text,
        centre: Offset(x, 780),
        width: _stripWidth,
        angle: k.isEven ? -.015 : .02,
        image: _image(photo),
        marginRatio: .12,
      );
      final label = photo.label;
      if (label == null) continue;
      final focus = (1 - (k - f).abs()).clamp(0.0, 1.0);
      final colour = Color.lerp(
        LrColors.chalkDim,
        LrColors.chalkYellow,
        focus,
      )!;
      final t = text.layout(
        label,
        LrType.chalk(label.length <= 5 ? 58 : 44, color: colour),
        maxWidth: 520,
        align: TextAlign.center,
      );
      LrText.draw(canvas, t, Offset(x, 1230), anchor: const Offset(.5, .5));
      if (focus > .6) {
        LrProps.markerCircle(
          canvas,
          Rect.fromCenter(
            center: Offset(x, 1230),
            width: t.width + 60,
            height: t.height + 34,
          ),
          ((focus - .6) / .4).clamp(0.0, 1.0),
          colour: LrColors.markerYellow,
          stroke: 5,
        );
      }
    }
  }

  /// Which print the strip is centred on at [lb], as a continuous index:
  /// it slides in, then moves one print at a time and holds each for its
  /// step.
  static double stripIndex(double lb, List<double> steps) {
    const first = LastRoundTimeline.stripFirst;
    if (lb < first) return -1.2 * (1 - lb / first);
    var at = first;
    for (var k = 0; k < steps.length; k++) {
      final next = at + steps[k];
      if (lb < next || k == steps.length - 1) {
        if (k == steps.length - 1) return k.toDouble();
        final move = ((lb - (next - .4)) / .4).clamp(0.0, 1.0);
        return k + FilmEases.power2InOut(move);
      }
      at = next;
    }
    return steps.length - 1.0;
  }

  // --- Last orders --------------------------------------------------------

  static const _orderSlots = <LrSlot>[
    (centre: Offset(325, 637), width: 459, angle: -.05),
    (centre: Offset(787, 697), width: 465, angle: .04),
    (centre: Offset(288, 1140), width: 444, angle: -.04),
    (centre: Offset(754, 1155), width: 441, angle: .03),
    (centre: Offset(337, 1582), width: 435, angle: .02),
    (centre: Offset(772, 1440), width: 405, angle: -.06),
  ];

  static List<LrSlot> orderSlots(int n) => n == 3
      ? [
          _orderSlots[0],
          _orderSlots[1],
          (centre: const Offset(540, 1250), width: 520, angle: -.02),
        ]
      : _orderSlots.sublist(0, n);

  void _lastOrders(
    Canvas canvas,
    List<LrPhoto> ps,
    LrMomentSpec spec,
    double lb,
  ) {
    _orderProps(canvas);
    final title = words.lastOrders;
    var size = 84.0;
    final w = text
        .layout(title, LrType.chalk(size, color: LrColors.chalk))
        .width;
    if (w > 640) size *= 640 / w;
    final t = text.layout(
      title,
      LrType.chalk(size, color: LrColors.chalk, onPhoto: true),
    );
    LrText.draw(
      canvas,
      t,
      const Offset(525, 180),
      anchor: const Offset(.5, .5),
      reveal: _p(lb, 0, .8),
    );
    final under = _p(lb, .6, 1);
    if (under > 0) {
      canvas.drawLine(
        Offset(525 - t.width / 2 - 20, 240),
        Offset(525 - t.width / 2 - 20 + (t.width + 40) * under, 236),
        Paint()
          ..color = LrColors.chalk
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    }
    // A camera flash goes off over the table.
    LrProps.glint(
      canvas,
      const Offset(90, 120),
      reduced ? 160 : 320,
      (reduced ? .5 : 1) * (1 - _p(lb, .2, 2.2)),
    );
    final slots = orderSlots(ps.length);
    for (final (k, photo) in ps.indexed) {
      final p = _p(lb, .8 + .45 * k - .4, .8 + .45 * k);
      if (p <= 0) continue;
      final s = slots[k];
      final scale = 1.25 - .25 * FilmEases.power2Out(p);
      LrProps.polaroid(
        canvas,
        text,
        centre: s.centre,
        width: s.width * scale,
        angle: s.angle,
        image: _image(photo),
        opacity: p,
        marginRatio: .14,
      );
      _doodle(canvas, k, s, _p(lb, 3 + .35 * k, 3.4 + .35 * k));
    }
    _label(
      canvas,
      words.prints(ps.length, ps.last.takenAt),
      const Offset(315, 1800),
      _p(lb, 2, 2.4),
    );
  }

  /// The table under Last orders: playing cards, a notebook, a coaster.
  void _orderProps(Canvas canvas) {
    void card(Rect r, double angle, Color c) {
      canvas
        ..save()
        ..translate(r.center.dx, r.center.dy)
        ..rotate(angle);
      final rr = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: r.width, height: r.height),
        const Radius.circular(14),
      );
      LrProps.shadow(canvas, rr, blur: 10);
      canvas
        ..drawRRect(rr, Paint()..color = c)
        ..restore();
    }

    card(const Rect.fromLTWH(30, 880, 190, 330), -.12, LrColors.cardYellow);
    card(const Rect.fromLTWH(-20, 1200, 200, 300), .1, LrColors.cardGreen);
    card(const Rect.fromLTWH(905, 880, 230, 520), .06, LrColors.notebook);
    final lines = Paint()
      ..color = const Color(0x553A6FD8)
      ..strokeWidth = 2;
    for (var y = 930.0; y < 1380; y += 34) {
      canvas.drawLine(Offset(910, y), Offset(1100, y + 14), lines);
    }
    LrProps.roundCoaster(
      canvas,
      const Offset(1010, 1690),
      120,
      colour: LrColors.cardGreen,
    );
  }

  /// The marker doodles on Last orders print [k]: stars, a crown, hatch
  /// marks, a smiley sticker, a heart sticker.
  void _doodle(Canvas canvas, int k, LrSlot s, double p) {
    if (p <= 0) return;
    final half = s.width / 2;
    final marker = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 4
      ..color = Color.fromRGBO(255, 255, 255, .95 * p);
    canvas
      ..save()
      ..translate(s.centre.dx, s.centre.dy)
      ..rotate(s.angle);
    switch (k % 6) {
      case 0:
        canvas
          ..drawPath(LrProps.star(Offset(-half + 60, -half + 70), 20), marker)
          ..drawPath(LrProps.star(Offset(half - 60, -half + 60), 20), marker)
          ..drawArc(
            Rect.fromCircle(center: Offset(half - 70, half - 120), radius: 22),
            -.5,
            2.4,
            false,
            marker,
          );
      case 1:
        _crown(canvas, Offset(half - 90, -half + 70), marker);
        _hatch(canvas, Offset(-half + 50, -half + 60), marker);
      case 2:
        _hatch(canvas, Offset(-half + 50, -half + 60), marker);
        _sticker(
          canvas,
          Offset(-half + 50, half - 60),
          LrColors.marker,
          smiley: true,
          p: p,
        );
      case 3:
        canvas.drawPath(
          LrProps.star(Offset(half - 60, -half + 60), 20),
          marker,
        );
      case 4:
        _sticker(
          canvas,
          Offset(half - 70, half - 40),
          const Color(0xFFE05AA0),
          smiley: false,
          p: p,
        );
      default:
        _hatch(canvas, Offset(half - 100, -half + 60), marker);
        _crown(
          canvas,
          Offset(half - 70, half - 110),
          marker..color = LrColors.markerYellow.withValues(alpha: p),
        );
    }
    canvas.restore();
  }

  void _crown(Canvas canvas, Offset c, Paint paint) => canvas.drawPath(
    Path()
      ..moveTo(c.dx - 34, c.dy + 18)
      ..lineTo(c.dx - 34, c.dy - 16)
      ..lineTo(c.dx - 14, c.dy + 2)
      ..lineTo(c.dx, c.dy - 22)
      ..lineTo(c.dx + 14, c.dy + 2)
      ..lineTo(c.dx + 34, c.dy - 16)
      ..lineTo(c.dx + 34, c.dy + 18)
      ..close(),
    paint,
  );

  void _hatch(Canvas canvas, Offset c, Paint paint) {
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(
        c.translate(i * 14.0, 16),
        c.translate(i * 14.0 + 16, -14),
        paint,
      );
    }
  }

  void _sticker(
    Canvas canvas,
    Offset c,
    Color colour, {
    required bool smiley,
    required double p,
  }) {
    canvas.drawCircle(c, 26, Paint()..color = colour.withValues(alpha: p));
    if (!smiley) return;
    final face = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Color.fromRGBO(60, 10, 10, p);
    canvas
      ..drawCircle(c.translate(-8, -6), 2.5, face)
      ..drawCircle(c.translate(8, -6), 2.5, face)
      ..drawArc(
        Rect.fromCircle(center: c.translate(0, 2), radius: 12),
        .4,
        2.3,
        false,
        face,
      );
  }
}
