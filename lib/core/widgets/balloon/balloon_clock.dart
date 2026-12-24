import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Seconds since an animation started, from a [Ticker] (#618), for
/// painters that draw a pure function of time: hand [time] to
/// `CustomPaint(repaint:)`, so a frame repaints without rebuilding.
///
/// The ticker follows [TickerMode]: under a route pushed on top, or in a
/// subtree switched off, it stops firing, so an off-screen balloon spends
/// no battery. The clock keeps counting real time, so it picks up where
/// the animation is when it shows again.
class BalloonClock extends StatefulWidget {
  const BalloonClock({
    required this.builder,
    this.initialSeconds = 0,
    super.key,
  });

  /// Builds once; [time] then drives the repaints.
  final Widget Function(BuildContext context, ValueListenable<double> time)
  builder;

  /// Where the clock starts: a state reopened mid-way resumes there.
  final double initialSeconds;

  @override
  State<BalloonClock> createState() => _BalloonClockState();
}

class _BalloonClockState extends State<BalloonClock>
    with SingleTickerProviderStateMixin {
  late final ValueNotifier<double> _time = ValueNotifier(
    widget.initialSeconds,
  );
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _time.value =
          widget.initialSeconds +
          elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    });
    // Runs until dispose; nothing waits on it.
    unawaited(_ticker.start());
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _time);
}
