import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/balloon/balloon_clock.dart';
import 'director_painter.dart';

/// The sign-up screen's balloon with its clapperboard, bobbing ±1.5 pt every
/// 3.6 s; still with Reduce Motion. Decorative.
class DirectorBalloon extends StatelessWidget {
  const DirectorBalloon({super.key});

  @override
  Widget build(BuildContext context) {
    Widget draw(ValueListenable<double>? time) => RepaintBoundary(
      child: CustomPaint(size: const Size(60, 66), painter: _Painter(time)),
    );
    return ExcludeSemantics(
      child: MediaQuery.disableAnimationsOf(context)
          ? draw(null)
          : BalloonClock(builder: (context, time) => draw(time)),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.time) : super(repaint: time);

  final ValueListenable<double>? time;

  @override
  void paint(Canvas canvas, Size size) {
    const art = directorBalloonArt;
    final k = math.min(size.width / art.width, size.height / art.height);
    final bob = -1.5 * math.sin((time?.value ?? 0) / 3.6 * 2 * math.pi);
    canvas
      ..translate(
        (size.width - art.width * k) / 2,
        (size.height - art.height * k) / 2 + bob,
      )
      ..scale(k);
    paintDirectorBalloon(canvas);
  }

  @override
  bool shouldRepaint(_Painter old) => old.time != time;
}
