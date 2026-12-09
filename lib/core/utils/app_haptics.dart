import 'dart:async';

import 'package:flutter/services.dart';

/// The haptic moments of the create-memory journey (spec § 4). Android's
/// finer constants (`CLOCK_TICK`, `CONFIRM`, `REJECT`) would need a platform
/// channel, so every platform falls back to Flutter's [HapticFeedback]
/// (which the spec allows).
abstract class AppHaptics {
  /// At most one day tick per this long. At top auto-scroll speed days pass
  /// faster, so ticks are skipped rather than queued.
  static const tickInterval = Duration(milliseconds: 16);

  static final _tickClock = Stopwatch()..start();
  static Duration? _lastTick;

  /// A drag or handle picked up, and the first of two taps.
  static void pickUp() => _fire(HapticFeedback.selectionClick);

  /// Each new day entered while dragging, rate-limited.
  static void dayTick() {
    final now = _tickClock.elapsed;
    final last = _lastTick;
    if (last != null && now - last < tickInterval) return;
    _lastTick = now;
    _fire(HapticFeedback.selectionClick);
  }

  /// The second tap and a quick pick.
  static void light() => _fire(HapticFeedback.lightImpact);

  /// A drag released and committed.
  static void release() => _fire(HapticFeedback.mediumImpact);

  /// Next with the name or dates missing.
  static void validation() => _fire(HapticFeedback.heavyImpact);

  /// The balloon leaves for the finish, and is caught back home.
  static void strong() => _fire(HapticFeedback.heavyImpact);

  /// A − / + press or repeat, and each 5-minute step of the time picker's
  /// dial (the dial rate-limits its own).
  static void tick() => _fire(HapticFeedback.selectionClick);

  /// Each new 5-minute step while dragging the time picker's dial,
  /// rate-limited like the calendar's day ticks.
  static void dialTick() => dayTick();

  /// Done in the time picker.
  static void done() => _fire(HapticFeedback.mediumImpact);

  /// The memory was created.
  static void created() => _fire(HapticFeedback.mediumImpact);

  // Haptics are decoration: never let a missing platform handler (tests,
  // desktop) surface as an error.
  static void _fire(Future<void> Function() haptic) {
    unawaited(haptic().catchError((Object _) {}));
  }
}
