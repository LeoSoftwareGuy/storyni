import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'balloon_clock.dart';
import 'balloon_drawing.dart';
import 'balloon_motion.dart';

/// The 24–32 pt balloon (#618, BALLOON-LOADING.md §4): the simplified
/// drawing, 0.92 of its [size] tall, with a small bob and the burner; Reduce
/// Motion (the system setting, followed live) breathes its alpha only.
/// Decorative: the text next to it says what's happening.
class InlineBalloon extends StatelessWidget {
  const InlineBalloon({this.size = 28, super.key})
    : assert(size >= 24 && size <= 32, 'The inline balloon is 24–32 pt');

  final double size;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: BalloonClock(
          builder: (context, time) => CustomPaint(
            painter: _InlineBalloonPainter(time, reduced: reduced),
          ),
        ),
      ),
    );
  }
}

class _InlineBalloonPainter extends CustomPainter {
  _InlineBalloonPainter(this.time, {required this.reduced})
    : super(repaint: time);

  final ValueListenable<double> time;
  final bool reduced;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    BalloonDrawing.paint(
      canvas,
      center: size.center(Offset.zero),
      height: s * 0.92,
      pose: BalloonMotion.inline(time.value, size: s, reduced: reduced),
      simplified: true,
    );
  }

  @override
  bool shouldRepaint(_InlineBalloonPainter old) =>
      old.time != time || old.reduced != reduced;
}
