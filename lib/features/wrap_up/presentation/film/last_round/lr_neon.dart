import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../neon_night/neon_svg_path.dart';
import 'last_round_timeline.dart';
import 'lr_motion.dart';
import 'lr_text.dart';
import 'lr_tokens.dart';
import 'lr_track.dart';
import 'lr_type.dart';

/// Where the sign sits: its top-left corner and width (height 1.5 ×).
typedef LrPose = ({double x, double y, double w});

/// The neon balloon bar sign (#476; LAST_ROUND_SPEC §4.1, `last-round.jsx`
/// `Balloon`): red tubes, an amber basket and flame, a red spill behind
/// it, a dark acrylic back plate in the corner. Big in Ignition, in the
/// top-right corner through the night, beside the receipt at the end.
class LrBalloon {
  LrBalloon(this.timeline, {this.reduced = false});

  final LastRoundTimeline timeline;
  final bool reduced;

  static const LrPose ignition = (x: 315, y: 150, w: 450);
  static const LrPose corner = (x: 884, y: 64, w: 130);
  static const LrPose end = (x: 80, y: 430, w: 320);

  static Path _p(String d) => parseNeonSvgPath(d);

  /// The tubes, in the 200 × 300 viewBox.
  static final envelope = _p(
    'M100 12 C44 12 12 58 12 112 C12 160 46 192 74 226 L126 226 '
    'C154 192 188 160 188 112 C188 58 156 12 100 12 Z',
  );
  static final gores = [
    _p('M100 12 C72 40 66 160 88 226'),
    _p('M100 12 C128 40 134 160 112 226'),
    _p('M100 12 C52 30 38 150 78 224'),
    _p('M100 12 C148 30 162 150 122 224'),
  ];
  static final bands = [
    _p('M24 78 Q100 96 176 78'),
    _p('M14 132 Q100 152 186 132'),
    _p('M30 180 Q100 198 170 180'),
  ];
  static final neck = _p('M76 226 L124 226 L120 244 L80 244 Z');
  static final ropes = _p('M82 244 L88 262 M118 244 L112 262');
  static final basket = _p('M84 262 L116 262 L113 292 L87 292 Z');
  static final flame = _p(
    'M100 260 C94 253 95 246 100 240 C105 246 106 253 100 260 Z',
  );

  /// The sticker's line art: the envelope, two gores, the neck, the
  /// ropes, the basket.
  static final sticker = Path()
    ..addPath(envelope, Offset.zero)
    ..addPath(gores[0], Offset.zero)
    ..addPath(gores[1], Offset.zero)
    ..addPath(neck, Offset.zero)
    ..addPath(ropes, Offset.zero)
    ..addPath(basket, Offset.zero);

  /// The tubes in lighting order: (paths, colour, lights at Ignition lb).
  static final tubes = <(List<Path>, Color, double)>[
    ([envelope], LrColors.neon, 0),
    (gores, LrColors.neon, 1),
    (bands, LrColors.neon, 2),
    ([neck, ropes], LrColors.neon, 2.5),
    ([basket], LrColors.amber, 3),
    ([flame], LrColors.amber, 3.5),
  ];

  double get _beat => timeline.beat.beat;

  /// The first scene after Ignition starts here (the prototype's `Plan`).
  double get _afterIgnition => timeline.scenes[1].start;

  /// `balloonPose`: Ignition's pose until the beat before the next scene,
  /// to the corner over that beat; to [end] from the Ending's lb 1 over
  /// 1.5 beats.
  LrPose poseAt(double t) {
    final ending = timeline.ending.start;
    if (t < _afterIgnition - _beat) return ignition;
    if (t < ending) {
      return _lerp(
        ignition,
        corner,
        LrMotion.enter(LrMotion.p(t, _afterIgnition - _beat, _beat)),
      );
    }
    return _lerp(
      corner,
      end,
      LrMotion.enter(LrMotion.p(t, ending + _beat, 1.5 * _beat)),
    );
  }

  static LrPose _lerp(LrPose a, LrPose b, double e) => (
    x: LrMotion.lerp(a.x, b.x, e),
    y: LrMotion.lerp(a.y, b.y, e),
    w: LrMotion.lerp(a.w, b.w, e),
  );

  /// How lit each tube is at [t]: each buzzes on in Ignition.
  double litAt(int tube, double t) => t < _afterIgnition
      ? LrMotion.tubeOn(t, tubes[tube].$3 * _beat, reduced)
      : 1;

  /// The glow at [t]: a pulse on the beat, the Finale's glow-up, steady
  /// at the end.
  double glowAt(double t) {
    final finale = timeline.finale.start;
    final ending = timeline.ending.start;
    if (t >= ending) return 1.15;
    var g = .9 + .3 * timeline.beat.pulse(t);
    if (t >= finale) {
      g +=
          (reduced ? .3 : .9) *
          LrMotion.flare(
            t,
            finale + LastRoundTrack.finaleHitBeat * _beat,
            .5,
          );
    }
    return g;
  }

  void paint(Canvas canvas, double t) {
    final pose = poseAt(t);
    final w = pose.w, x = pose.x, y = pose.y;
    final s = w / 200;
    final px = 4.5 + 6.5 * ((w - 130) / 470).clamp(0.0, 1.0);
    final g = glowAt(t);
    final lit = [for (var k = 0; k < tubes.length; k++) litAt(k, t)];
    final avg = lit.reduce((a, b) => a + b) / lit.length;
    // The red spill.
    final spill = Offset(x + w / 2, y + .75 * w);
    canvas.drawCircle(
      spill,
      1.3 * w,
      Paint()
        ..shader = ui.Gradient.radial(
          spill,
          1.3 * w,
          [
            Color.fromRGBO(255, 46, 30, .55 * .4 * avg),
            const Color.fromRGBO(255, 46, 30, 0),
          ],
          const [0, .62],
        ),
    );
    // The back plate, only near the corner.
    final plate = ((330 - w) / 130).clamp(0.0, 1.0);
    if (plate > 0) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - .12 * w, y - .08 * w, 1.24 * w, 1.62 * w),
        Radius.circular(.06 * w),
      );
      canvas
        ..drawRRect(
          r.shift(const Offset(0, 8)),
          Paint()
            ..color = Color.fromRGBO(0, 0, 0, .5 * plate)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        )
        ..drawRRect(r, Paint()..color = Color.fromRGBO(22, 6, 5, .62 * plate))
        ..drawRRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = Color.fromRGBO(255, 140, 120, .2 * plate),
        );
    }
    canvas
      ..save()
      ..translate(x, y)
      ..scale(s);
    for (final (k, (paths, colour, _)) in tubes.indexed) {
      tube(
        canvas,
        paths,
        colour,
        width: px / s,
        glow: 6 * g / s,
        level: math.max(.08, lit[k]),
      );
    }
    canvas.restore();
  }

  /// [paths] as one neon tube (the prototype's `lrGlow` filter): two
  /// blurred copies (σ [glow] and 3 ×) under the tube, a pale core on top;
  /// [level] dims the whole tube; [drawn] 0–1 draws it on along its length.
  static void tube(
    Canvas canvas,
    List<Path> paths,
    Color colour, {
    required double width,
    required double glow,
    double level = 1,
    double drawn = 1,
    double coreWidth = .4,
  }) {
    if (level <= 0 || drawn <= 0) return;
    Paint stroke(double w, Color c, [double sigma = 0]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w
      ..color = c
      ..maskFilter = sigma > 0
          ? MaskFilter.blur(BlurStyle.normal, sigma)
          : null;
    final c = colour.withValues(alpha: level);
    for (final path in paths) {
      final part = drawn >= 1 ? path : _partial(path, drawn);
      canvas
        ..drawPath(part, stroke(width, c, glow * 3))
        ..drawPath(part, stroke(width, c, glow))
        ..drawPath(part, stroke(width, c))
        ..drawPath(
          part,
          stroke(
            width * coreWidth,
            LrColors.tubeCore.withValues(alpha: .85 * level),
          ),
        );
    }
  }

  static Path _partial(Path path, double p) {
    final out = Path();
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold(0.0, (n, m) => n + m.length);
    var left = total * p;
    for (final m in metrics) {
      if (left <= 0) break;
      out.addPath(m.extractPath(0, math.min(left, m.length)), Offset.zero);
      left -= m.length;
    }
    return out;
  }
}

/// The neon script (`NeonScript`): the title in Ignition, "Storyni" at
/// the end.
abstract final class LrNeonScript {
  /// [text] at [size], its top centre at [top], glowing by [glow], at
  /// [opacity], revealed left to right to [reveal].
  static void draw(
    Canvas canvas,
    LrText cache,
    String text,
    Offset top,
    double size, {
    double glow = 1,
    double opacity = 1,
    double reveal = 1,
  }) {
    final key =
        'script|$text|${size.toStringAsFixed(1)}|'
        '${glow.toStringAsFixed(2)}';
    final painter = cache.custom(
      key,
      () => TextPainter(
        text: TextSpan(
          text: text,
          style: LrType.script(
            size,
            core: LrColors.neonCore,
            glow: LrColors.neon,
            glowScale: glow,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
    LrText.draw(
      canvas,
      painter,
      top,
      anchor: const Offset(.5, 0),
      opacity: opacity,
      reveal: reveal,
    );
  }
}
