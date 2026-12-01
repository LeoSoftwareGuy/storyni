import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../film_eases.dart';
import '../neon_night/neon_svg_path.dart';
import 'last_round_timeline.dart';
import 'lr_beat.dart';
import 'lr_props.dart';
import 'lr_text.dart';
import 'lr_tokens.dart';
import 'lr_type.dart';

/// Where the neon balloon sign sits: its top-left corner and width
/// (height = 1.5 × width).
typedef LrPose = ({double x, double y, double width});

/// The neon balloon sign (#476): one persistent element. It draws itself
/// big in Ignition, hangs in the top-right corner through the night, and
/// comes down to the left of the ending receipt.
class LrBalloon {
  LrBalloon(this.timeline, {this.reduced = false});

  final LastRoundTimeline timeline;
  final bool reduced;

  LrBeat get beat => timeline.beat;

  static const LrPose ignition = (x: 330, y: 80, width: 420);
  static const LrPose corner = (x: 893, y: 28, width: 140);
  static const LrPose end = (x: 70, y: 430, width: 310);

  /// The sign's viewBox: 200 × 300.
  static const double viewWidth = 200;

  /// The pink envelope and its gores and bands, in drawing order.
  static final Path envelope = parseNeonSvgPath(
    'M100 14 C46 14 12 56 12 108 C12 156 44 186 72 222 L128 222 '
    'C156 186 188 156 188 108 C188 56 154 14 100 14 Z',
  );
  static final Path gores = _join([
    'M100 14 L100 222',
    'M100 14 C62 34 52 150 82 222',
    'M100 14 C138 34 148 150 118 222',
    'M100 14 C30 40 26 150 72 222',
    'M100 14 C170 40 174 150 128 222',
  ]);
  static final Path bands = _join([
    'M22 66 Q100 86 178 66',
    'M12 112 Q100 134 188 112',
    'M26 162 Q100 182 174 162',
  ]);
  static final Path ropes = _join([
    'M74 222 L86 258',
    'M126 222 L114 258',
  ]);
  static final Path basket = parseNeonSvgPath(
    'M84 258 L116 258 L113 290 L87 290 Z',
  );
  static final Path flame = parseNeonSvgPath(
    'M100 254 C94 247 95 240 100 233 C105 240 106 247 100 254 Z',
  );

  static Path _join(List<String> data) {
    final path = Path();
    for (final d in data) {
      path.addPath(parseNeonSvgPath(d), Offset.zero);
    }
    return path;
  }

  /// Where the sign is at [t]: Ignition until lb 6.5, to the corner by
  /// lb 7.2, there until the Ending, then over to the receipt's left.
  LrPose poseAt(double t) {
    final toCornerFrom = beat.beatToSec(6.5);
    final toCornerTo = beat.beatToSec(7.2);
    final ending = timeline.ending.start;
    if (t < ending) {
      final p = ((t - toCornerFrom) / (toCornerTo - toCornerFrom)).clamp(
        0.0,
        1.0,
      );
      return _lerp(ignition, corner, FilmEases.power2InOut(p));
    }
    final p = ((t - ending) / beat.beatToSec(1)).clamp(0.0, 1.0);
    return _lerp(corner, end, FilmEases.power2Out(p));
  }

  static LrPose _lerp(LrPose a, LrPose b, double p) => (
    x: a.x + (b.x - a.x) * p,
    y: a.y + (b.y - a.y) * p,
    width: a.width + (b.width - a.width) * p,
  );

  /// How much of each tube is drawn at [t] (Ignition draws them on).
  ({double envelope, double gores, double bands, double basket}) drawnAt(
    double t,
  ) {
    double p(double from, double to) =>
        ((beat.secToBeat(t) - from) / (to - from)).clamp(0.0, 1.0);
    return (
      envelope: p(0, 1.6),
      gores: p(.6, 2.4),
      bands: p(1.2, 2.8),
      basket: p(2.8, 3.2),
    );
  }

  /// How bright the sign is at [t]: a faint glass outline while it draws,
  /// a buzz as it lights (a plain fade reduced), a soft pulse on the beat.
  double levelAt(double t) {
    final lb = beat.secToBeat(t);
    if (lb < 2.8) return .55;
    final dt = t - beat.beatToSec(2.8);
    final on = reduced
        ? (dt / .3).clamp(0.0, 1.0)
        : (dt < .06
              ? .9
              : dt < .14
              ? .35
              : (dt / .35).clamp(0.0, 1.0));
    return .55 + .45 * on;
  }

  void paint(Canvas canvas, double t) {
    final pose = poseAt(t);
    final scale = pose.width / viewWidth;
    final drawn = drawnAt(t);
    final level = levelAt(t) * (reduced ? 1 : .94 + .06 * beat.pulse(t));
    // Behind the corner sign a dark mount, like the reference.
    final mount = Rect.fromLTWH(
      pose.x - 8 * scale,
      pose.y - 4 * scale,
      pose.width + 16 * scale,
      pose.width * 1.5 + 8 * scale,
    );
    final cornerness = ((corner.width + 60 - pose.width) / 60).clamp(0.0, 1.0);
    if (cornerness > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(mount, Radius.circular(6 * scale)),
        Paint()..color = Color.fromRGBO(20, 8, 6, .55 * cornerness),
      );
    }
    canvas
      ..save()
      ..translate(pose.x, pose.y)
      ..scale(scale);
    final w = LrNeon.tubeWidth(pose.width) / scale;
    LrNeon.tube(
      canvas,
      envelope,
      LrColors.neonPink,
      LrColors.neonPinkCore,
      width: w,
      level: level,
      drawn: drawn.envelope,
      scale: scale,
    );
    LrNeon.tube(
      canvas,
      gores,
      LrColors.neonPink,
      LrColors.neonPinkCore,
      width: w * .8,
      level: level,
      drawn: drawn.gores,
      scale: scale,
    );
    LrNeon.tube(
      canvas,
      bands,
      LrColors.neonPink,
      LrColors.neonPinkCore,
      width: w * .8,
      level: level,
      drawn: drawn.bands,
      scale: scale,
    );
    LrNeon.tube(
      canvas,
      ropes,
      LrColors.neonPink,
      LrColors.neonPinkCore,
      width: w * .7,
      level: level,
      drawn: drawn.basket,
      scale: scale,
    );
    final warm = drawn.basket >= 1 ? level : level * drawn.basket;
    LrNeon.tube(
      canvas,
      basket,
      LrColors.neonYellow,
      LrColors.neonYellowCore,
      width: w,
      level: warm,
      drawn: drawn.basket,
      scale: scale,
    );
    LrNeon.tube(
      canvas,
      flame,
      LrColors.neonYellow,
      LrColors.neonYellowCore,
      width: w * .7,
      level: warm,
      drawn: drawn.basket,
      scale: scale,
    );
    canvas.restore();
  }
}

/// Neon drawing: a glowing tube along a path, and neon script.
abstract final class LrNeon {
  /// A tube's stroke on screen for a sign [width] px wide: 4 in the
  /// corner, 9 at full size.
  static double tubeWidth(double width) =>
      4 + 5 * ((width - 140) / 280).clamp(0.0, 1.0);

  /// [path] as a lit tube: a wide glow, the coloured tube, a pale core;
  /// drawn up to [drawn] of its length, at brightness [level].
  static void tube(
    Canvas canvas,
    Path path,
    Color colour,
    Color core, {
    required double width,
    required double level,
    double drawn = 1,
    double scale = 1,
  }) {
    if (drawn <= 0) return;
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width * 3
      ..color = colour.withValues(alpha: .45 * level)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 7 / scale);
    LrProps.drawPartial(canvas, path, drawn, glow);
    LrProps.drawPartial(
      canvas,
      path,
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width
        ..color = colour.withValues(alpha: math.min(1, .35 + .65 * level)),
    );
    LrProps.drawPartial(
      canvas,
      path,
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width * .35
        ..color = core.withValues(alpha: .85 * level),
    );
  }

  /// Neon script ([text] in Yellowtail) centred at [centre], [size] px,
  /// revealed from the left up to [reveal], at [level].
  static void script(
    Canvas canvas,
    LrText cache,
    String text,
    Offset centre,
    double size, {
    double reveal = 1,
    double level = 1,
    Color colour = LrColors.neonPink,
    Color core = LrColors.neonPinkCore,
  }) {
    TextPainter make(String key, Paint paint) => cache.custom(
      'script|$key|$size|${colour.toARGB32()}|$text',
      () => TextPainter(
        text: TextSpan(
          text: text,
          style: LrType.script(size, foreground: paint),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
    final glow = make(
      'glow',
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * .09
        ..color = colour.withValues(alpha: .6)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * .09),
    );
    final tubeP = make(
      'tube',
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * .045
        ..color = colour,
    );
    final coreP = make(
      'core',
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * .016
        ..color = core,
    );
    for (final (p, alpha) in [
      (glow, level),
      (tubeP, .4 + .6 * level),
      (coreP, level),
    ]) {
      LrText.draw(
        canvas,
        p,
        centre,
        anchor: const Offset(.5, .5),
        reveal: reveal,
        opacity: alpha.clamp(0.0, 1.0),
      );
    }
  }

  /// The script's laid-out width at [size] (to fit it to the frame).
  static double scriptWidth(LrText cache, String text, double size) =>
      cache.layout(text, LrType.script(size, color: LrColors.neonPink)).width;
}
