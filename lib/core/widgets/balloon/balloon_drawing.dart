import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../theme/app_colors.dart';
import 'balloon_pose.dart';

/// Draws the Storyni balloon (`assets/images/create/balloon.svg`, a 60 × 84
/// drawing) at a [BalloonPose] (#618, BALLOON-LOADING.md §1). One balloon
/// everywhere: the app's colours, coral band included (Leo: not the spec's
/// orange `#E8692E`).
///
/// Layers, back to front: envelope, shade gore, light gore, band,
/// highlight, burner glow (clipped to the envelope), ropes, flame, basket,
/// basket band. [simplified] is the 24–32 pt version
/// (`svg/balloon-inline.svg`): no highlight or basket band, thicker ropes
/// and band, so they survive at that size.
abstract final class BalloonDrawing {
  /// The drawing's own size, in units.
  static const Size artboard = Size(60, 84);

  /// The box centre: the balloon is placed by it.
  static const Offset _anchor = Offset(30, 42);

  /// Sway turns about the envelope's centre (30, 27): 15 units above the
  /// box centre, so the basket swings and the envelope barely moves.
  static const double _swayAbove = 15;

  static final Path _envelope = Path()
    ..moveTo(30, 3)
    ..cubicTo(14.5, 3, 5, 13.5, 5, 27)
    ..cubicTo(5, 38.5, 13.5, 46.5, 19.5, 55.5)
    ..lineTo(40.5, 55.5)
    ..cubicTo(46.5, 46.5, 55, 38.5, 55, 27)
    ..cubicTo(55, 13.5, 45.5, 3, 30, 3)
    ..close();

  static final Path _shade = Path()
    ..moveTo(30, 3)
    ..cubicTo(14.5, 3, 5, 13.5, 5, 27)
    ..cubicTo(5, 38.5, 13.5, 46.5, 19.5, 55.5)
    ..lineTo(25, 55.5)
    ..cubicTo(18, 44, 15.5, 16, 30, 3)
    ..close();

  static final Path _light = Path()
    ..moveTo(30, 3)
    ..cubicTo(22.5, 12, 21.5, 40, 25.8, 55.5)
    ..lineTo(34.2, 55.5)
    ..cubicTo(38.5, 40, 37.5, 12, 30, 3)
    ..close();

  static final Path _band = Path()
    ..moveTo(6.6, 34.5)
    ..cubicTo(20.6, 38.7, 39.4, 38.7, 53.4, 34.5);

  static final Path _ropes = Path()
    ..moveTo(20.5, 55.5)
    ..lineTo(25.1, 68.5)
    ..moveTo(39.5, 55.5)
    ..lineTo(34.9, 68.5);

  static final RRect _basket = RRect.fromRectAndRadius(
    const Rect.fromLTWH(23.6, 68.2, 12.8, 10.6),
    const Radius.circular(2),
  );

  /// Paints the balloon with its box centre at [center] (plus the pose's
  /// offset), [height] points tall.
  static void paint(
    Canvas canvas, {
    required Offset center,
    required double height,
    BalloonPose pose = const BalloonPose(),
    bool simplified = false,
  }) {
    if (pose.alpha <= 0 || height <= 0) return;
    final k = height / artboard.height;
    final alpha = pose.alpha.clamp(0.0, 1.0);
    final burner = pose.burner.clamp(0.0, 1.0);

    canvas
      ..save()
      ..translate(center.dx, center.dy + pose.dy)
      ..scale(pose.scale)
      ..translate(0, -_swayAbove * k)
      ..rotate(pose.rotation)
      ..translate(0, _swayAbove * k);
    if (pose.squash != 0) {
      // Anchored at the basket's bottom (+42 units below the centre).
      canvas
        ..translate(0, 42 * k)
        ..scale(1 + pose.squash, 1 - pose.squash)
        ..translate(0, -42 * k);
    }
    canvas
      ..scale(k)
      ..translate(-_anchor.dx, -_anchor.dy);

    Paint fill(Color c) => Paint()..color = c.withValues(alpha: c.a * alpha);
    Paint stroke(Color c, double width) => fill(c)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    canvas
      ..drawPath(_envelope, fill(AppColors.primary))
      ..drawPath(_shade, fill(AppColors.balloonShade))
      ..drawPath(_light, fill(AppColors.primaryLight))
      ..drawPath(
        _band,
        stroke(AppColors.accentCoral, simplified ? 3.2 : 2.6),
      );

    if (!simplified) {
      canvas
        ..save()
        ..translate(20, 16)
        ..rotate(24 * math.pi / 180)
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: 8.4, height: 14),
          fill(AppColors.balloonHighlight.withValues(alpha: 0.32)),
        )
        ..restore();
    }

    if (burner > 0.01) {
      canvas
        ..save()
        ..clipPath(_envelope)
        ..drawRect(
          const Rect.fromLTWH(0, 20, 60, 40),
          Paint()
            ..shader = ui.Gradient.radial(const Offset(30, 60), 36, [
              AppColors.balloonGlow.withValues(alpha: 0.6 * burner * alpha),
              AppColors.balloonGlow.withValues(alpha: 0),
            ]),
        )
        ..restore();
    }

    canvas.drawPath(
      _ropes,
      stroke(AppColors.balloonRopes, simplified ? 2 : 1.3),
    );

    if (burner > 0.05) {
      final tip = 66.5 - (3 + 6 * burner);
      final flame = Path()
        ..moveTo(30, tip)
        ..quadraticBezierTo(33, 64, 30, 67.5)
        ..quadraticBezierTo(27, 64, 30, tip)
        ..close();
      canvas.drawPath(
        flame,
        fill(
          AppColors.balloonFlame.withValues(alpha: math.min(1, burner * 1.4)),
        ),
      );
    }

    canvas.drawRRect(_basket, fill(AppColors.balloonBasket));
    if (!simplified) {
      canvas.drawLine(
        const Offset(23.6, 71.6),
        const Offset(36.4, 71.6),
        stroke(AppColors.balloonBasketBand, 1.1)..strokeCap = StrokeCap.butt,
      );
    }
    canvas.restore();
  }
}
