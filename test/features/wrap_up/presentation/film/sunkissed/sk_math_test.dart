import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_math.dart';

// Reference values come from running the design's `engine.js` functions
// (`hash`, `h2`, `rng`, `vnoise`) in Node.
void main() {
  group('hash', () {
    test('matches the engine', () {
      expect(skHash(0), 0.53865);
      expect(skHash(1), 0.72581);
      expect(skHash(2), 0.67934);
      expect(skHash(12345), 0.19128);
      expect(skHash(-7), 0.56977);
    });

    test('h2 matches the engine', () {
      expect(skH2(0, 0), 0.60701);
      expect(skH2(3, 5), 0.88328);
      expect(skH2(-2, 9), 0.2221);
      expect(skH2(400, 31), 0.27871);
    });
  });

  group('rng', () {
    test('matches the engine (xorshift32)', () {
      final r = SkRng(91);
      expect(r.next(), closeTo(0.5200556537602097, 1e-12));
      expect(r.next(), closeTo(0.07226887159049511, 1e-12));
      expect(r.next(), closeTo(0.6158556786831468, 1e-12));
      expect(r.next(), closeTo(0.8778886832296848, 1e-12));
      final r2 = SkRng(1000 * 31 + 7);
      expect(r2.next(), closeTo(0.3737721012439579, 1e-12));
      expect(r2.next(), closeTo(0.279803060926497, 1e-12));
    });

    test('the same seed is the same sequence', () {
      final a = SkRng(5);
      final b = SkRng(5);
      expect(
        [for (var i = 0; i < 8; i++) a.next()],
        [
          for (var i = 0; i < 8; i++) b.next(),
        ],
      );
    });
  });

  test('vnoise matches the engine', () {
    expect(skVnoise(0.5, 3), closeTo(0.48482, 1e-9));
    expect(skVnoise(2.25, 7), closeTo(0.5136259375, 1e-9));
    expect(skVnoise(-1.3, 2), closeTo(0.30633696, 1e-9));
  });

  group('eases', () {
    test('start at 0 and end at 1', () {
      for (final f in [
        SkEase.io,
        SkEase.out,
        SkEase.inn,
        SkEase.sine,
        SkEase.back,
        SkEase.bounce,
      ]) {
        expect(f(0), closeTo(0, 1e-9));
        expect(f(1), closeTo(1, 1e-9));
      }
    });

    test('back overshoots, bounce does not leave 0…1', () {
      expect(SkEase.back(0.7), greaterThan(1));
      for (var i = 0; i <= 100; i++) {
        final v = SkEase.bounce(i / 100);
        expect(v, inInclusiveRange(0, 1));
      }
    });
  });

  test('seg runs 0…1 across a span', () {
    expect(skSeg(1, 2, 4), 0);
    expect(skSeg(3, 2, 4), 0.5);
    expect(skSeg(9, 2, 4), 1);
  });
}
