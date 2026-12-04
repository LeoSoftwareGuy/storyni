import 'dart:math' as math;

/// The engine's easing and timing helpers (#494), exactly: every move in
/// the film is one of these over a scene's 0–1 progress.
abstract final class FnMotion {
  static double clamp(double x, [double a = 0, double b = 1]) =>
      x < a ? a : (x > b ? b : x);

  static double lerp(double a, double b, double t) => a + (b - a) * t;

  /// 0 before [a], 1 after [b], linear between.
  static double seg(double t, double a, double b) => clamp((t - a) / (b - a));

  /// Cubic ease-out.
  static double eOut(double t) => 1 - math.pow(1 - clamp(t), 3).toDouble();

  /// Cubic ease-in-out.
  static double eInOut(double t) {
    final x = clamp(t);
    return x < 0.5 ? 4 * x * x * x : 1 - math.pow(-2 * x + 2, 3).toDouble() / 2;
  }

  /// Back ease-out (overshoot 1.4).
  static double eBack(double t) {
    final x = clamp(t);
    const c1 = 1.4;
    const c3 = c1 + 1;
    return 1 + c3 * math.pow(x - 1, 3) + c1 * math.pow(x - 1, 2);
  }

  /// The reading-time rule: 0.8 s + 1 s per 12 characters.
  static double readSec(String? s) =>
      s == null || s.isEmpty ? 0 : 0.8 + s.length / 12;
}
