import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import 'sky_stations.dart';

/// The dotted trail from the balloon to the last station, hollow rings at
/// the stations still ahead and small filled dots at those passed.
class SkyTrailPainter extends CustomPainter {
  const SkyTrailPainter({required this.station});

  /// The station the balloon is at.
  final int station;

  @override
  void paint(Canvas canvas, Size size) {
    final dots = trailDots(station, size.width);
    canvas.drawPoints(
      PointMode.points,
      dots,
      Paint()
        ..color = AppColors.tint(AppColors.textPrimary, .55)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    final ahead = Paint()
      ..color = AppColors.tint(AppColors.textPrimary, .7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final passed = Paint()..color = AppColors.primaryLight;
    for (var i = 0; i < SkyMetrics.stations.length; i++) {
      if (i == station) continue;
      final at = SkyMetrics.anchor(i, size.width);
      if (i > station) {
        canvas.drawCircle(at, 3.2, ahead);
      } else {
        canvas.drawCircle(at, 2.2, passed);
      }
    }
  }

  @override
  bool shouldRepaint(SkyTrailPainter oldDelegate) =>
      oldDelegate.station != station;
}
