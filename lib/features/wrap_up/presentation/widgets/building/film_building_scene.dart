import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/balloon/balloon_drawing.dart';
import '../../../../../core/widgets/balloon/balloon_motion.dart';
import '../../../../../core/widgets/balloon/balloon_pose.dart';

typedef _M = BalloonMotion;

/// One frame of the film-building screen (#618, BALLOON-LOADING.md §2, the
/// prototype's `renderBuilding`): the night sky with its stars, three
/// cloud layers drifting down, a blank polaroid flown into the basket every
/// 5.4 s with its sparkle, and the balloon. A pure function of its fields.
class FilmBuildingFrame {
  const FilmBuildingFrame({
    required this.t,
    this.reduced = false,
    this.failedFor,
    this.liftOff,
  });

  /// Seconds since the build started.
  final double t;

  /// Reduce Motion (§5): nothing travels.
  final bool reduced;

  /// Seconds since the build failed (`descend`), else null.
  final double? failedFor;

  /// 0–1 through the lift-off handoff (§2.5), else null.
  final double? liftOff;

  /// The sky's and clouds' alpha: 1, down to 0.1 as the film fades in
  /// (Reduce Motion: a crossfade to 0, balloon included).
  double get skyAlpha {
    final v = liftOff;
    if (v == null) return 1;
    return reduced ? 1 - _M.clamp01(v) : 1 - _M.easeOutCubic(v) * 0.9;
  }
}

/// Paints [FilmBuildingFrame]s.
abstract final class FilmBuildingScene {
  static const _tau = math.pi * 2;

  /// The balloon's resting centre and height on a [size] screen (§2.1):
  /// (0.5 W, 0.40 H), min(0.19 H, 0.45 W) tall.
  static Offset balloonCentre(Size size) =>
      Offset(size.width / 2, 0.40 * size.height);

  static double balloonHeight(Size size) =>
      math.min(0.19 * size.height, 0.45 * size.width);

  /// Whether a polaroid is mid-flight at [t] (0.8–2.6 s into its cycle):
  /// lift-off waits for it to land, at most 1.2 s (§2.5).
  static bool polaroidInFlight(double t) {
    if (t < _M.collectOffset) return false;
    final u = _M.wrap(t - _M.collectOffset, _M.collectPeriod);
    return u >= 0.8 && u < _M.collectFly;
  }

  /// The balloon's pose for [frame] on a screen [height] tall.
  static BalloonPose poseOf(FilmBuildingFrame frame, double height) {
    final failed = frame.failedFor;
    if (failed != null) {
      return _M.descend(failed, height: height, reduced: frame.reduced);
    }
    final base = frame.reduced
        ? _M.breathing(frame.t)
        : _M.climb(frame.t, height: height);
    final v = frame.liftOff;
    if (v == null) return base;
    if (frame.reduced) return base.copyWith(alpha: base.alpha * (1 - v));
    return _M.liftOff(v, base, height: height);
  }

  static void paint(Canvas canvas, Size size, FilmBuildingFrame frame) {
    final h = size.height;
    final skyA = frame.skyAlpha;
    _sky(canvas, size, frame.t, skyA);
    final failed = frame.failedFor;
    if (failed != null) _cloudBank(canvas, size, failed);
    _clouds(canvas, size, _climbOf(frame), skyA);

    final centre = balloonCentre(size);
    final bh = balloonHeight(size);
    final pose = poseOf(frame, h);
    if (failed == null && !frame.reduced && frame.liftOff == null) {
      _collect(canvas, size, frame.t, centre, bh, pose.dy);
    }
    BalloonDrawing.paint(canvas, center: centre, height: bh, pose: pose);
  }

  /// How far the clouds have climbed: time, slowing to a stop over 2.4 s
  /// once the build failed; none under Reduce Motion.
  static double _climbOf(FilmBuildingFrame frame) {
    if (frame.reduced) return 0;
    final failed = frame.failedFor;
    if (failed == null) return frame.t;
    final atFail = frame.t - failed;
    final slowed = failed < 2.4 ? failed - failed * failed / 4.8 : 1.2;
    return atFail + slowed;
  }

  // --- Sky ---------------------------------------------------------------

  static void _sky(Canvas canvas, Size size, double t, double alpha) {
    final rect = Offset.zero & size;
    canvas
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), [
            AppColors.buildSkyTop.withValues(alpha: alpha),
            AppColors.buildSkyBottom.withValues(alpha: alpha),
          ]),
      )
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(size.width / 2, size.height * 1.05),
            size.height * 0.55,
            [
              AppColors.primary.withValues(alpha: 0.10 * alpha),
              AppColors.primary.withValues(alpha: 0),
            ],
          ),
      );
    for (final star in _stars) {
      final a =
          _M.smooth(star.appear, star.appear + 2, t) *
          (0.55 +
              0.45 *
                  (0.5 + 0.5 * math.sin(_tau * t / star.period + star.phase)));
      if (a <= 0.01) continue;
      canvas.drawCircle(
        Offset(star.x * size.width, star.y * size.height),
        star.size,
        Paint()
          ..color = AppColors.textPrimary.withValues(alpha: alpha * a * 0.8),
      );
    }
  }

  static void _cloudBank(Canvas canvas, Size size, double failed) {
    final a = 0.9 * _M.smooth(0, 1.5, failed);
    final c = Offset(size.width / 2, 0.66 * size.height);
    canvas.drawRect(
      Rect.fromLTWH(0, 0.45 * size.height, size.width, 0.45 * size.height),
      Paint()
        ..shader = ui.Gradient.radial(c, 0.55 * size.width, [
          AppColors.buildCloud.withValues(alpha: 0.16 * a),
          AppColors.buildCloud.withValues(alpha: 0),
        ]),
    );
  }

  static void _clouds(Canvas canvas, Size size, double climb, double alpha) {
    final w = size.width, h = size.height;
    for (final layer in _cloudLayers) {
      final r = _seeded(layer.count * 2, layer.seed);
      final paint = Paint()
        ..color = AppColors.buildCloud.withValues(alpha: layer.alpha * alpha);
      final base = 0.06 * w * layer.size;
      for (var i = 0; i < layer.count; i++) {
        final x = r[i * 2] * w;
        final y =
            _M.wrap(r[i * 2 + 1] * 1.4 * h + layer.speed * h * climb, 1.4 * h) -
            0.2 * h;
        final path = Path();
        for (final p in _puffs) {
          path.addOval(
            Rect.fromCircle(
              center: Offset(x + p[0] * base, y + p[1] * base),
              radius: p[2] * base,
            ),
          );
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  // --- collect (§2.3) ----------------------------------------------------

  static void _collect(
    Canvas canvas,
    Size size,
    double t,
    Offset centre,
    double bh,
    double balloonDy,
  ) {
    if (t < _M.collectOffset) return;
    final w = size.width, h = size.height;
    final u = _M.wrap(t - _M.collectOffset, _M.collectPeriod);
    final n = ((t - _M.collectOffset) / _M.collectPeriod).floor();
    final side = n.isEven ? -1.0 : 1.0;
    // The basket: 0.43 of the balloon's height below its centre, with the
    // bob (and the dip) the balloon has now.
    final basket = Offset(centre.dx, centre.dy + balloonDy + 0.43 * bh);
    if (u < _M.collectFly) {
      final p = _M.easeInOutSine(u / _M.collectFly);
      final x =
          _M.lerp(centre.dx + side * 0.2 * w, centre.dx, p) +
          side * 0.06 * w * math.sin(math.pi * p);
      final y = _M.lerp(1.08 * h, basket.dy, p);
      _polaroid(
        canvas,
        Offset(x, y),
        0.15 * w * (1 - 0.62 * p),
        side * 0.21 * (1 - p),
        1 - _M.smooth(2.35, 2.6, u),
      );
    }
    _sparkle(canvas, basket, (u - 2.5) / 0.45, 0.05 * w);
  }

  static void _polaroid(
    Canvas canvas,
    Offset at,
    double width,
    double rotation,
    double alpha,
  ) {
    if (alpha <= 0) return;
    final height = width * 1.18;
    final card = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: width, height: height),
      Radius.circular(width * 0.04),
    );
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(rotation)
      ..drawRRect(
        card.shift(Offset(0, width * 0.04)),
        Paint()
          ..color = AppColors.buildCardShadow.withValues(
            alpha: AppColors.buildCardShadow.a * alpha,
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 0.06),
      )
      ..drawRRect(
        card,
        Paint()..color = AppColors.buildPolaroid.withValues(alpha: alpha),
      )
      ..drawRect(
        Rect.fromLTWH(
          -width / 2 + width * 0.08,
          -height / 2 + width * 0.08,
          width * 0.84,
          height * 0.66,
        ),
        Paint()..color = AppColors.buildPolaroidWindow.withValues(alpha: alpha),
      )
      ..restore();
  }

  static void _sparkle(Canvas canvas, Offset at, double v, double size) {
    if (v <= 0 || v >= 1) return;
    final paint = Paint()..color = AppColors.primary.withValues(alpha: 1 - v);
    final r = size * _M.easeOutCubic(v);
    for (var i = 0; i < 4; i++) {
      final a = i * _tau / 4 + math.pi / 4;
      canvas.drawCircle(
        at + Offset(math.cos(a) * r, math.sin(a) * r),
        1.6,
        paint,
      );
    }
  }

  // --- Seeds (the prototype's, so every frame matches it) -----------------

  /// Park–Miller, as the prototype's `seeded`.
  static List<double> _seeded(int n, int seed) {
    final out = <double>[];
    var s = seed;
    for (var i = 0; i < n; i++) {
      s = (s * 16807) % 2147483647;
      out.add((s - 1) / 2147483646);
    }
    return out;
  }

  static final List<_Star> _stars = () {
    final r = _seeded(46 * 6, 7);
    return [
      for (var i = 0; i < 46; i++)
        _Star(
          x: r[i * 6],
          y: r[i * 6 + 1] * 0.72,
          size: 0.5 + r[i * 6 + 2] * 0.9,
          appear: r[i * 6 + 3] * 32,
          period: 3 + r[i * 6 + 4] * 4,
          phase: r[i * 6 + 5] * _tau,
        ),
    ];
  }();

  static const _cloudLayers = [
    _CloudLayer(count: 4, speed: 0.025, alpha: 0.07, size: 0.9, seed: 11),
    _CloudLayer(count: 4, speed: 0.05, alpha: 0.11, size: 1.2, seed: 23),
    _CloudLayer(count: 3, speed: 0.09, alpha: 0.15, size: 1.6, seed: 41),
  ];

  static const _puffs = [
    [0.0, 0.0, 1.0],
    [-0.9, 0.25, 0.7],
    [0.9, 0.2, 0.75],
    [0.35, -0.35, 0.65],
    [-0.4, -0.25, 0.55],
  ];
}

class _Star {
  const _Star({
    required this.x,
    required this.y,
    required this.size,
    required this.appear,
    required this.period,
    required this.phase,
  });

  final double x, y, size, appear, period, phase;
}

class _CloudLayer {
  const _CloudLayer({
    required this.count,
    required this.speed,
    required this.alpha,
    required this.size,
    required this.seed,
  });

  final int count;
  final double speed, alpha, size;
  final int seed;
}
