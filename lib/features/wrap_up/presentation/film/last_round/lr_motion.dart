import 'dart:math' as math;

import '../film_eases.dart';

/// The prototype's motion set (#476; `last-round.jsx` `MOTION`, `P`,
/// `flare`, `lerp`; LAST_ROUND_SPEC §3.4), so scenes read like the
/// prototype they were ported from.
abstract final class LrMotion {
  /// easeOutCubic.
  static double enter(double p) => FilmEases.power2Out(p.clamp(0.0, 1.0));

  /// easeOutBack.
  static double pop(double p) => FilmEases.backOut(p.clamp(0.0, 1.0));

  /// easeOutExpo: slaps, stamps.
  static double slam(double p) => FilmEases.expoOut(p.clamp(0.0, 1.0));

  /// easeInCubic: glasses swinging in.
  static double inQ(double p) => FilmEases.power2In(p.clamp(0.0, 1.0));

  /// easeInOutCubic: scrolls, zooms going back.
  static double scroll(double p) => FilmEases.power2InOut(p.clamp(0.0, 1.0));

  /// `P(T, s, d)`: 0 before [start], 1 after [start] + [length].
  static double p(double t, double start, double length) =>
      ((t - start) / length).clamp(0.0, 1.0);

  /// `flare(T, at, τ)`: 0 before [at], 1 on it, then decaying.
  static double flare(double t, double at, [double tau = .22]) =>
      t < at ? 0 : math.exp(-(t - at) / tau);

  static double lerp(double a, double b, double e) => a + (b - a) * e;

  /// The neon tube switching on (`tubeOn`): a flicker over 0.32 s, or a
  /// 0.3 s fade [reduced].
  static double tubeOn(double t, double at, bool reduced) {
    if (t < at) return 0;
    final dt = t - at;
    if (reduced) return p(t, at, .3);
    if (dt < .07) return .75;
    if (dt < .17) return .12;
    if (dt < .32) return .12 + .88 * ((dt - .17) / .15);
    return 1;
  }
}
