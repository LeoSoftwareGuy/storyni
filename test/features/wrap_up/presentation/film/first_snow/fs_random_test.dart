import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_random.dart';

/// The engine's seeded randomness, bit for bit (#508): the values below
/// come from `engine.js`' `hash` / `rnd` / `rng` run in node, so every
/// crack, flake and drift lands where the design put it.
void main() {
  test('hash matches the engine', () {
    expect(fsHash(['he', 3]), 3560402638);
    expect(fsHash(['tip', 0]), 3448200400);
    expect(fsHash(['grain0']), 1352547897);
    expect(fsHash(['a', 'b']), 3549540214);
    // Numbers hash as JavaScript prints them.
    expect(fsHash([1.5]), 1373838878);
  });

  test('rnd and rng match the engine', () {
    expect(fsRnd(['fx', 7]), closeTo(0.7249695900827646, 1e-15));
    final r = fsRng('pw2');
    expect(r.next(), closeTo(0.3798763423692435, 1e-15));
    expect(r.next(), closeTo(0.6462795042898506, 1e-15));
    expect(r.next(), closeTo(0.41455555660650134, 1e-15));
  });
}
