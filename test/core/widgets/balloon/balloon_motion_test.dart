import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/balloon/balloon_motion.dart';
import 'package:traviato/core/widgets/balloon/balloon_pose.dart';

void expectPose(BalloonPose a, BalloonPose b) {
  expect(a.dy, closeTo(b.dy, 1e-6));
  expect(a.rotation, closeTo(b.rotation, 1e-6));
  expect(a.burner, closeTo(b.burner, 1e-6));
  expect(a.alpha, closeTo(b.alpha, 1e-6));
  expect(a.scale, closeTo(b.scale, 1e-6));
}

void main() {
  const h = 844.0;

  group('flicker (§1)', () {
    test('the pilot light between flares', () {
      for (final t in [0.0, 0.61, 2.0, 5.39]) {
        expect(BalloonMotion.flicker(t), closeTo(0.12, 1e-9), reason: '$t');
      }
    });

    test('a 0.6 s flare every 5.4 s, near full at its middle', () {
      final peak = BalloonMotion.flicker(0.3);
      expect(peak, greaterThan(0.8));
      expect(peak, lessThanOrEqualTo(1.0001));
      expect(BalloonMotion.flicker(5.4 + 0.3), closeTo(peak, 1e-9));
      expect(
        BalloonMotion.flicker(0.4 + 0.3, offset: 0.4),
        closeTo(peak, 1e-9),
      );
    });

    test('stays within 0–1', () {
      for (var t = 0.0; t < 11; t += 0.01) {
        final f = BalloonMotion.flicker(t);
        expect(f, inInclusiveRange(0, 1.0001));
      }
    });
  });

  group('climb (§2.2)', () {
    test('no seam: climb(t) == climb(t + 10.8)', () {
      for (var t = 3.2; t < 14; t += 0.37) {
        expectPose(
          BalloonMotion.climb(t, height: h),
          BalloonMotion.climb(t + BalloonMotion.loop, height: h),
        );
      }
    });

    test('bob 0.8 % of the screen, sway 2.2°', () {
      var maxDy = 0.0, maxRot = 0.0;
      for (var t = 0.0; t < 10.8; t += 0.01) {
        final p = BalloonMotion.climb(t, height: h);
        maxDy = math.max(maxDy, p.dy.abs());
        maxRot = math.max(maxRot, p.rotation.abs());
      }
      // The bob plus the basket's dip as a card lands.
      expect(maxDy, lessThanOrEqualTo(0.008 * h + 0.005 * h + 1e-6));
      expect(maxDy, greaterThan(0.008 * h * 0.99));
      expect(maxRot, closeTo(0.038, 1e-3));
    });

    test('the basket dips as each polaroid lands, never before the first', () {
      expect(BalloonMotion.collectDip(0.2, height: h), 0);
      // u = 2.85 s into the cycle: the dip's middle.
      expect(
        BalloonMotion.collectDip(2.7 + 2.85, height: h),
        closeTo(0.005 * h, 1e-6),
      );
      expect(BalloonMotion.collectDip(2.7 + 4, height: h), 0);
    });
  });

  test('reduced motion: nothing travels, alpha and scale breathe (§5)', () {
    for (var t = 0.0; t < 8; t += 0.1) {
      final p = BalloonMotion.breathing(t);
      expect(p.dy, 0);
      expect(p.rotation, 0);
      expect(p.burner, 0.12);
      expect(p.alpha, inInclusiveRange(0.86 - 1e-9, 1 + 1e-9));
      expect(p.scale, inInclusiveRange(0.988 - 1e-9, 1.012 + 1e-9));
    }
  });

  group('descend (§2.6)', () {
    test('drifts down 13 % over 2.4 s, the burner out by 1.2 s', () {
      final start = BalloonMotion.descend(0, height: h);
      expect(start.dy, closeTo(0, 1e-9));
      expect(BalloonMotion.descend(1.3, height: h).burner, 0);
      final settled = BalloonMotion.descend(2.4, height: h);
      expect(settled.dy, closeTo(0.13 * h, 0.003 * h));
      expect(settled.alpha, closeTo(0.9, 1e-9));
    });

    test('settled, it keeps breathing: never frozen', () {
      final a = BalloonMotion.descend(3.0, height: h);
      final b = BalloonMotion.descend(4.0, height: h);
      expect(a.dy == b.dy && a.rotation == b.rotation, isFalse);
    });

    test('reduced motion: settled at once, no descent', () {
      final p = BalloonMotion.descend(0, height: h, reduced: true);
      expect(p.dy, 0.13 * h);
      expect(p.alpha, 0.9);
      expect(p.rotation, 0);
    });
  });

  test('lift_off: up 75 % of the screen and down to 85 % (§2.5)', () {
    const from = BalloonPose(dy: 4);
    final mid = BalloonMotion.liftOff(0.5, from, height: h);
    expect(mid.dy, closeTo(4 - 0.75 * h * 0.125, 1e-9));
    final end = BalloonMotion.liftOff(1, from, height: h);
    expect(end.dy, closeTo(4 - 0.75 * h, 1e-9));
    expect(end.scale, closeTo(0.85, 1e-9));
  });

  group('inline (§4)', () {
    test('bob 1.2 pt × size / 28, the burner offset by 0.4 s', () {
      var max24 = 0.0;
      for (var t = 0.0; t < 3.6; t += 0.01) {
        max24 = math.max(max24, BalloonMotion.inline(t, size: 24).dy.abs());
      }
      // The prototype's formula: 1.03 pt at 24 (the spec's matrix says ≤ 1).
      expect(max24, closeTo(1.2 * 24 / 28, 1e-3));
      expect(BalloonMotion.inline(0, size: 28).rotation, 0);
    });

    test('reduced motion: alpha only', () {
      final p = BalloonMotion.inline(3, size: 28, reduced: true);
      expect(p.dy, 0);
      expect(p.scale, 1);
      expect(p.alpha, lessThan(1));
    });
  });

  group('the flight path (§3, for #617)', () {
    test('travel: 9 pt above the path, leaning into travel', () {
      var sum = 0.0;
      for (var t = 0.0; t < 5.4; t += 0.01) {
        sum += BalloonMotion.travel(t).rotation;
      }
      expect(sum / 540, closeTo(0.035, 2e-3));
      expect(BalloonMotion.travel(0).dy, closeTo(-9, 1e-9));
    });

    test('land settles onto the check with a squash, then sits on it', () {
      final start = BalloonMotion.land(0, 0);
      expect(start.dy, closeTo(-20, 1e-9));
      final end = BalloonMotion.land(1, 0.9);
      expect(end.dy, closeTo(-11, 1e-9));
      expect(BalloonMotion.land(0.775, 0.7).squash, closeTo(0.04, 1e-3));
      expect(BalloonMotion.landed(0).dy, closeTo(-11, 1e-9));
    });

    test('reduced motion: no bob, sway or lean on the path', () {
      expect(BalloonMotion.travel(1, reduced: true).rotation, 0);
      expect(BalloonMotion.travel(1, reduced: true).dy, -9);
    });
  });
}
