import '../neon_night/neon_random.dart';

/// First Snow's seeded random (#508): the engine's `hash`, `rnd` and `rng`
/// ported exactly, so every flake, crack, shard and sparkle is the same on
/// every render and every platform. `hash` takes several keys (each
/// written as JS's `String()` writes it, with a separator), unlike Field
/// Notes' one-string hash.
typedef FsRandom = NeonRandom;

/// The engine's `hash(...args)`: FNV-1a over each key's UTF-16 units, a
/// separator after each, then a final mix. Unsigned 32-bit.
int fsHash(List<Object?> args) {
  var h = 2166136261;
  for (final a in args) {
    for (final unit in jsString(a).codeUnits) {
      h ^= unit;
      h = _imul(h, 16777619);
    }
    h ^= 0x2f;
    h = _imul(h, 16777619);
  }
  h ^= h >>> 15;
  h = _imul(h, 0x85ebca6b);
  h ^= h >>> 13;
  return h & 0xFFFFFFFF;
}

/// The engine's `rnd(...args)`: [fsHash] in [0, 1).
double fsRnd(List<Object?> args) => fsHash(args) / 4294967296;

/// The engine's `rng(seed)`: mulberry32 seeded by `hash(seed)`.
FsRandom fsRng(Object seed) => FsRandom(fsHash([seed]));

/// JS's `String(a)`: a whole number without ".0".
String jsString(Object? a) => switch (a) {
  null => 'null',
  final double d when d.isFinite && d == d.truncateToDouble() =>
    d.toInt().toString(),
  _ => a.toString(),
};

int _imul(int a, int b) {
  final lo = (a & 0xFFFF) * b;
  final hi = (((a >>> 16) * b) & 0xFFFF) << 16;
  return (lo + hi) & 0xFFFFFFFF;
}
