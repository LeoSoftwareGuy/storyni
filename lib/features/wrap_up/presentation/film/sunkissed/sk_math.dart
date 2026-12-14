import 'dart:math' as math;

/// Sunkissed's math (#551, `SUNKISSED.md` §0, `engine.js` "math"): the
/// engine's clamp / lerp / eases and its seeded hashing, ported so every
/// leaf, dapple and bulb is the same on every render and every platform.
/// There is no wall clock and no `Random` here: a frame is a pure
/// function of film time.
double skClamp(double x, double a, double b) => math.max(a, math.min(b, x));

double skSat(double x) => skClamp(x, 0, 1);

double skLerp(double a, double b, double t) => a + (b - a) * t;

/// `(u − a) / (b − a)` clamped to 0…1: where [u] is in the span a…b.
double skSeg(double u, double a, double b) => skSat((u - a) / (b - a));

/// The spec's easing: `io` cubic in-out, `out` cubic out, `in` cubic in,
/// `sine`, `back` (overshoot 1.9) and `bounce`.
abstract final class SkEase {
  static double io(double t) =>
      t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;

  static double out(double t) => 1 - math.pow(1 - t, 3).toDouble();

  static double inn(double t) => t * t * t;

  static double sine(double t) => -(math.cos(math.pi * t) - 1) / 2;

  static double back(double t) {
    const c1 = 1.9;
    const c3 = c1 + 1;
    return 1 + c3 * math.pow(t - 1, 3) + c1 * math.pow(t - 1, 2);
  }

  static double bounce(double t) {
    const n = 7.5625;
    const d = 2.75;
    if (t < 1 / d) return n * t * t;
    if (t < 2 / d) {
      t -= 1.5 / d;
      return n * t * t + 0.75;
    }
    if (t < 2.5 / d) {
      t -= 2.25 / d;
      return n * t * t + 0.9375;
    }
    t -= 2.625 / d;
    return n * t * t + 0.984375;
  }
}

/// JS's `Math.imul` on unsigned 32-bit values (result unsigned).
int _imul(int a, int b) {
  final lo = (a & 0xFFFF) * b;
  final hi = (((a >>> 16) * b) & 0xFFFF) << 16;
  return (lo + hi) & 0xFFFFFFFF;
}

/// The engine's `hash(n)`: an integer mixed to [0, 1). Works on the
/// unsigned 32-bit pattern of [n] (JS's `ToInt32`), which is the same
/// bits.
double skHash(int n) {
  var h = _imul((n & 0xFFFFFFFF) ^ 0x5bd1e995, 0x27d4eb2d);
  h ^= h >>> 15;
  h = _imul(h, 0x85ebca6b);
  h ^= h >>> 13;
  return ((h & 0xFFFFFFFF) % 100000) / 100000;
}

/// The engine's `h2(a, b)`.
double skH2(int a, int b) => skHash(a * 7919 + b * 104729 + 13);

/// The engine's `rng(seed)`: a xorshift32 generator, seeded by
/// `seed · 2654435761`.
class SkRng {
  SkRng(int seed)
    : _s = ((seed * 2654435761) & 0xFFFFFFFF) == 0
          ? 1
          : (seed * 2654435761) & 0xFFFFFFFF;

  int _s;

  double next() {
    _s = (_s ^ (_s << 13)) & 0xFFFFFFFF;
    _s ^= _s >>> 17;
    _s = (_s ^ (_s << 5)) & 0xFFFFFFFF;
    return _s / 4294967296;
  }
}

/// The engine's value noise: smooth between the hashes of the whole
/// numbers around [x].
double skVnoise(double x, int seed) {
  final i = x.floor();
  final f = x - i;
  final a = skH2(i, seed);
  final b = skH2(i + 1, seed);
  final t = f * f * (3 - 2 * f);
  return a + (b - a) * t;
}

/// The engine's `wob(t, f, seed)`: noise in −1…1 at frequency [f].
double skWob(double t, double f, int seed) => skVnoise(t * f, seed) * 2 - 1;
