import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/balloon/balloon_drawing.dart';
import '../../../../../core/widgets/balloon/balloon_motion.dart';
import '../../../../../core/widgets/balloon/balloon_pose.dart';

/// What the save sheet's flight path shows on one frame (#617,
/// BALLOON-LOADING.md §3.2–§3.4).
enum FilmSavePathLook {
  /// `travel(progress)`.
  travel,

  /// `land` onto the check ([FilmSavePathFrame.phaseTime] / 0.9 s).
  land,

  /// Sitting on the check.
  landed,

  /// Hovering at progress, burner off (the app went to the background).
  paused,

  /// Sinking onto the path at progress, burner off, the trail dimmed.
  failed,

  /// Waiting on the start mark (no space, no Photos access).
  waiting,
}

/// One frame of the flight path: every value is a pure function of the
/// sheet's clock, so a frame at `t` is always the same frame.
class FilmSavePathFrame {
  const FilmSavePathFrame({
    required this.look,
    required this.progress,
    required this.time,
    required this.phaseTime,
    required this.reduced,
  });

  final FilmSavePathLook look;

  /// Where the balloon is on the path, 0–1.
  final double progress;

  /// The sheet's clock, s (bob, sway, burner).
  final double time;

  /// Seconds since this look began (land, sink).
  final double phaseTime;

  /// The system's Reduce Motion (§5): the balloon still sits at progress.
  final bool reduced;

  /// How long `failed`'s sink takes.
  static const sinkSeconds = 1.6;
}

/// Paints the save sheet's flight path (§3.2): the arc, its dots and
/// trail, the start ring, the landing check and the balloon.
class FilmSavePathPainter extends CustomPainter {
  FilmSavePathPainter(this.frame);

  final FilmSavePathFrame frame;

  /// The canvas's height, pt.
  static const height = 132.0;

  static const _tau = math.pi * 2;

  /// The arc: `point(u)`, a shallow curve that peaks in the middle.
  static Offset point(Size size, double u) => Offset(
    BalloonMotion.lerp(0.12 * size.width, 0.88 * size.width, u),
    0.80 * size.height - 0.13 * size.height * math.sin(math.pi * u),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final look = frame.look;
    final landedish =
        look == FilmSavePathLook.land || look == FilmSavePathLook.landed;
    final p = switch (look) {
      FilmSavePathLook.waiting => 0.0,
      FilmSavePathLook.land || FilmSavePathLook.landed => 1.0,
      _ => frame.progress.clamp(0.0, 1.0),
    };
    final failed = look == FilmSavePathLook.failed;

    // Trail, from the start to the balloon.
    if (p > 0) {
      final trail = Path()..moveTo(point(size, 0).dx, point(size, 0).dy);
      const steps = 48;
      for (var i = 1; i <= steps; i++) {
        final q = point(size, p * i / steps);
        trail.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(
        trail,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.primary.withValues(alpha: failed ? 0.18 : 0.35),
      );
    }

    // Dots every ~9 pt.
    final n = math.max(1, (0.76 * size.width / 9).round());
    for (var i = 0; i <= n; i++) {
      final u = i / n;
      final filled = u <= p + 1e-9;
      canvas.drawCircle(
        point(size, u),
        filled ? 1.8 : 1.5,
        Paint()
          ..color = filled
              ? AppColors.primary
              : AppColors.textSecondary.withValues(alpha: 0.45),
      );
    }

    // Start ring.
    canvas.drawCircle(
      point(size, 0),
      4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.textSecondary.withValues(alpha: 0.6),
    );

    // Landing check: fills amber as the balloon lands.
    final fill = switch (look) {
      FilmSavePathLook.landed => 1.0,
      FilmSavePathLook.land =>
        frame.reduced
            ? BalloonMotion.clamp01(frame.phaseTime / BalloonMotion.landSeconds)
            : BalloonMotion.smooth(
                0.6,
                0.95,
                frame.phaseTime / BalloonMotion.landSeconds,
              ),
      _ => 0.0,
    };
    final end = point(size, 1);
    if (fill > 0) {
      canvas.drawCircle(
        end,
        BalloonMotion.checkRadius,
        Paint()..color = AppColors.primary.withValues(alpha: fill),
      );
    }
    canvas.drawCircle(
      end,
      BalloonMotion.checkRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Color.lerp(
          AppColors.textSecondary.withValues(alpha: 0.5),
          AppColors.primary,
          fill,
        )!,
    );
    final check = Path()
      ..moveTo(end.dx - 4.5, end.dy + 0.3)
      ..lineTo(end.dx - 1.2, end.dy + 3.5)
      ..lineTo(end.dx + 4.8, end.dy - 3.4);
    canvas.drawPath(
      check,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Color.lerp(
          AppColors.textSecondary.withValues(alpha: 0.7),
          AppColors.background,
          fill,
        )!,
    );

    // The balloon: its basket bottom sits `pose.dy` above its point.
    final balloonHeight = 64.0 * math.min<double>(1, size.width / 342);
    final k = balloonHeight / BalloonDrawing.artboard.height;
    final at = point(size, p);
    final pose = _pose(landedish);
    BalloonDrawing.paint(
      canvas,
      center: Offset(at.dx, at.dy - 42 * k),
      height: balloonHeight,
      pose: pose,
    );
  }

  BalloonPose _pose(bool landedish) {
    final t = frame.time;
    final v = frame.phaseTime;
    final reduced = frame.reduced;
    switch (frame.look) {
      case FilmSavePathLook.travel:
        return BalloonMotion.travel(t, reduced: reduced);
      case FilmSavePathLook.land:
        return BalloonMotion.land(
          v / BalloonMotion.landSeconds,
          t,
          reduced: reduced,
        );
      case FilmSavePathLook.landed:
        return BalloonMotion.landed(t, reduced: reduced);
      case FilmSavePathLook.paused:
        if (reduced) {
          return BalloonMotion.breathing(
            t,
            alphaFloor: 0.88,
            scaleAmplitude: 0,
            burner: 0,
          ).copyWith(dy: -BalloonMotion.pathGap);
        }
        return BalloonPose(
          dy:
              -BalloonMotion.pathGap +
              2.5 * math.sin(_tau * t / BalloonMotion.bobPeriod),
        );
      case FilmSavePathLook.failed:
        final sink = reduced
            ? 1.0
            : BalloonMotion.easeInOutSine(v / FilmSavePathFrame.sinkSeconds);
        return BalloonPose(
          dy: -BalloonMotion.pathGap * (1 - sink),
          alpha: 0.85,
        );
      case FilmSavePathLook.waiting:
        if (reduced) {
          return BalloonMotion.breathing(
            t,
            alphaFloor: 0.88,
            scaleAmplitude: 0,
          ).copyWith(dy: -BalloonMotion.pathGap);
        }
        return BalloonPose(
          dy: -BalloonMotion.pathGap + math.sin(_tau * t / 4),
          burner: BalloonMotion.pilot,
        );
    }
  }

  @override
  bool shouldRepaint(FilmSavePathPainter old) =>
      old.frame.look != frame.look ||
      old.frame.progress != frame.progress ||
      old.frame.time != frame.time ||
      old.frame.phaseTime != frame.phaseTime ||
      old.frame.reduced != frame.reduced;
}
