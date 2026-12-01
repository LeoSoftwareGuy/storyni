import '../neon_night/neon_random.dart';

/// Last Round's seeded random (#476): the same mulberry32 as Neon Night,
/// so every jitter, tilt and spray is the same on every render and every
/// platform.
typedef LrRandom = NeonRandom;

/// Seeds outside the prototype's own (its scenes seed `LrRandom` inline,
/// as `last-round.jsx` does).
abstract final class LrSeeds {
  /// A placeholder photo's look (fixtures only).
  static int placeholder(int i) => i * 977 + 31;
}
