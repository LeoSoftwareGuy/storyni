import '../neon_night/neon_random.dart';

/// Last Round's seeded random (#476): the same mulberry32 as Neon Night,
/// so every jitter, tilt and spray is the same on every render and every
/// platform.
typedef LrRandom = NeonRandom;

/// The seeds Last Round draws from, named so each effect has its own
/// stream.
abstract final class LrSeeds {
  /// A contact-sheet or wall tile's tilt and offset.
  static int tile(int chapter, int k) => chapter * 1000 + k * 7 + 11;

  /// A print's tilt in a moment.
  static int print(int chapter, int moment, int k) =>
      chapter * 5000 + moment * 100 + k;

  /// A Finale cell's flight.
  static int finale(int k) => k * 53 + 9;

  /// A placeholder photo's look (fixtures only).
  static int placeholder(int i) => i * 977 + 31;
}
