import 'dart:async';

/// Runs [onStep] once on press, then again every [interval] once the press
/// has lasted [delay] — and switches to [fastStep] after [fastAfter]
/// repeats (spec § 4: 380 ms, every 70 ms, ±5 after 15 repeats).
class HoldRepeat {
  HoldRepeat({
    required this.direction,
    required this.onStep,
    this.delay = const Duration(milliseconds: 380),
    this.interval = const Duration(milliseconds: 70),
    this.fastAfter = 15,
    this.fastStep = 5,
  });

  /// −1 or +1.
  final int direction;

  /// Called with the minutes to move by; `repeat` is false for the press.
  final void Function(int delta, {required bool repeat}) onStep;
  final Duration delay;
  final Duration interval;
  final int fastAfter;
  final int fastStep;

  Timer? _timer;
  var _repeats = 0;

  bool get isHolding => _timer != null;

  void start() {
    stop();
    _repeats = 0;
    onStep(direction, repeat: false);
    _timer = Timer(delay, () {
      _timer = Timer.periodic(interval, (_) {
        _repeats++;
        onStep(
          _repeats > fastAfter ? direction * fastStep : direction,
          repeat: true,
        );
      });
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
