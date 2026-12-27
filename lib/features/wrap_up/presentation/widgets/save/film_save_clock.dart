import 'dart:async';

import 'package:flutter/scheduler.dart';

/// The save sheet's clock (#633): every vsync while the balloon lands,
/// flies back or waits, but only [slowRate] times a second while a video
/// is being saved ([slow]). The app draws at up to 120 Hz, and each frame
/// of the sheet takes the GPU from the export; at 30 a second the balloon
/// still moves smoothly, and still draws on screen, which Impeller needs
/// to free its scratch textures (#634).
///
/// [seconds] runs on: from the ticker's elapsed time at full rate, by a
/// step of 1 / [slowRate] per timer tick when slow.
class FilmSaveClock {
  FilmSaveClock(TickerProvider vsync, this.onTick) {
    _ticker = vsync.createTicker((elapsed) {
      _seconds =
          _base + elapsed.inMicroseconds / Duration.microsecondsPerSecond;
      onTick(_seconds);
    });
  }

  static const slowRate = 30;

  final void Function(double seconds) onTick;
  late final Ticker _ticker;
  Timer? _timer;
  bool _slow = false;
  double _base = 0;
  double _seconds = 0;

  double get seconds => _seconds;
  bool get slow => _slow;

  void start() => _apply();

  set slow(bool value) {
    if (value == _slow) return;
    _slow = value;
    _apply();
  }

  void _apply() {
    _base = _seconds;
    if (_slow) {
      if (_ticker.isActive) _ticker.stop();
      _timer ??= Timer.periodic(
        const Duration(
          microseconds: Duration.microsecondsPerSecond ~/ slowRate,
        ),
        (_) => onTick(_seconds += 1 / slowRate),
      );
    } else {
      _timer?.cancel();
      _timer = null;
      // The ticker's elapsed starts again from 0: [_base] carries on.
      if (!_ticker.isActive) unawaited(_ticker.start());
    }
  }

  void dispose() {
    _timer?.cancel();
    _ticker.dispose();
  }
}
