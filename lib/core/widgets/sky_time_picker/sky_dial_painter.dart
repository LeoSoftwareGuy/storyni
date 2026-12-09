import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'sky_palette.dart';
import 'time_minutes.dart';

/// The dial's fixed stars: x, y, radius and twinkle delay, from the design's
/// formula so they never move between opens.
class SkyStar {
  const SkyStar(this.x, this.y, this.radius, this.delay);

  final double x;
  final double y;
  final double radius;

  /// Seconds into the 3 s twinkle loop.
  final double delay;

  static final all = List<SkyStar>.unmodifiable([
    for (var i = 0; i < 22; i++)
      SkyStar(
        ((i * 97 + 23) % 340 + 9).toDouble(),
        ((i * 53 + 11) % 96 + 8).toDouble(),
        i % 5 == 0 ? 1.4 : 0.9,
        (i % 7) * 0.45,
      ),
  ]);

  /// A star's twinkle, .35 … 1, [seconds] into the loop. 1 when [still].
  double twinkle(double seconds, {required bool still}) {
    if (still) return 1;
    final p = (((seconds - delay) / 3) % 1 + 1) % 1;
    final tri = 1 - (2 * p - 1).abs();
    return .35 + .65 * Curves.easeInOut.transform(tri);
  }
}

/// Paints the sky, stars and the dotted sun and moon tracks. The body, the
/// hills and the balloon are widgets above it.
class SkyDialPainter extends CustomPainter {
  SkyDialPainter({
    required this.top,
    required this.horizon,
    required this.nightness,
    required this.untimed,
    required this.twinkle,
    required this.still,
  }) : super(repaint: twinkle);

  final Color top;
  final Color horizon;
  final double nightness;
  final bool untimed;

  /// Seconds into the twinkle loop; null holds the stars still.
  final ValueListenable<double>? twinkle;
  final bool still;

  static final _dayTrack = _track(SkyGeometry.sunrise, SkyGeometry.sunset);
  static final _nightEvening = _track(SkyGeometry.sunset, minutesPerDay);
  static final _nightMorning = _track(0, SkyGeometry.sunrise);

  static Path _track(int from, int to) {
    final path = Path();
    for (var t = from; t <= to; t += 10) {
      final p = Offset(SkyGeometry.xOf(t), SkyGeometry.yOf(t % minutesPerDay));
      if (t == from) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path;
  }

  /// The untimed sky: saturation .2 and brightness .55 (spec § 3).
  static const _untimedFilter = ColorFilter.matrix(<double>[
    // saturate(.2) …
    .2126 * .8 + .2 * 1, .7152 * .8, .0722 * .8, 0, 0,
    .2126 * .8, .7152 * .8 + .2, .0722 * .8, 0, 0,
    .2126 * .8, .7152 * .8, .0722 * .8 + .2, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final sky = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, horizon, horizon],
        stops: [0, SkyGeometry.horizonY / SkyGeometry.height, 1],
      ).createShader(rect);
    if (untimed) {
      // brightness(.55) on top of the desaturation.
      canvas.saveLayer(
        rect,
        Paint()
          ..colorFilter = const ColorFilter.mode(
            Color(0xFF8C8C8C),
            BlendMode.modulate,
          ),
      );
      canvas.saveLayer(rect, Paint()..colorFilter = _untimedFilter);
      canvas.drawRect(rect, sky);
      canvas
        ..restore()
        ..restore();
    } else {
      canvas.drawRect(rect, sky);
    }

    final seconds = twinkle?.value ?? 0;
    for (final star in SkyStar.all) {
      final alpha = nightness * .85 * star.twinkle(seconds, still: still);
      if (alpha <= 0) continue;
      canvas.drawCircle(
        Offset(star.x, star.y),
        star.radius,
        Paint()..color = AppColors.tint(AppColors.paper, alpha),
      );
    }

    _dots(
      canvas,
      _dayTrack,
      AppColors.tint(AppColors.textPrimary, untimed ? .18 : .42),
    );
    final night = AppColors.tint(SkyPalette.nightTrack, untimed ? .15 : .45);
    _dots(canvas, _nightEvening, night);
    _dots(canvas, _nightMorning, night);
  }

  /// A dotted line: a round dot every 5 px along [path] (dash `0.1 5`).
  void _dots(Canvas canvas, Path path, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d <= metric.length; d += 5) {
        final tangent = metric.getTangentForOffset(math.min(d, metric.length));
        if (tangent != null) {
          canvas.drawPoints(PointMode.points, [tangent.position], paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(SkyDialPainter old) =>
      old.top != top ||
      old.horizon != horizon ||
      old.nightness != nightness ||
      old.untimed != untimed ||
      old.still != still ||
      old.twinkle != twinkle;
}
