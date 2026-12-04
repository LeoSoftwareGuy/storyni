import '../neon_night/neon_random.dart';

/// Field Notes' seeded random (#494): the engine's `rng` — mulberry32, the
/// same generator as Neon Night's — seeded by a number, or by a string
/// through the engine's FNV-1a `hash`. Every tilt, speckle and star is the
/// same on every render and every platform.
typedef FnRandom = NeonRandom;

/// The engine's `rng(seed)`: a number is used as it is (truncated to 32
/// bits, as `>>> 0` does), a string is hashed first.
FnRandom fnRng(Object seed) => FnRandom(switch (seed) {
  final int n => n & 0xFFFFFFFF,
  final double d => d.isFinite ? d.truncate() & 0xFFFFFFFF : 0,
  _ => fnHash(seed.toString()),
});

/// The engine's `hash`: FNV-1a over UTF-16 code units, unsigned 32-bit.
int fnHash(String s) {
  var h = 2166136261;
  for (final unit in s.codeUnits) {
    h ^= unit;
    h = _imul(h, 16777619);
  }
  return h & 0xFFFFFFFF;
}

int _imul(int a, int b) {
  final lo = (a & 0xFFFF) * b;
  final hi = (((a >>> 16) * b) & 0xFFFF) << 16;
  return (lo + hi) & 0xFFFFFFFF;
}
