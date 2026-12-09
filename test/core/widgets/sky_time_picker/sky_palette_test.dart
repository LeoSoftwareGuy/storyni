import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/sky_time_picker/sky_dial_painter.dart';
import 'package:traviato/core/widgets/sky_time_picker/sky_palette.dart';

void main() {
  group('geometry', () {
    test('x is linear across the whole day', () {
      expect(SkyGeometry.xOf(0), 20);
      expect(SkyGeometry.xOf(1440), 338);
      expect(SkyGeometry.xOf(720), 179);
    });

    test('a position snaps to 5 minutes and clamps to 00:00 … 23:55', () {
      expect(SkyGeometry.minutesAt(-50), 0);
      expect(SkyGeometry.minutesAt(900), 1435);
      expect(SkyGeometry.minutesAt(179), 720);
      // 12:02 and 12:03 (raw) both sit near 12:00 / 12:05.
      expect(SkyGeometry.minutesAt(SkyGeometry.xOf(722)), 720);
      expect(SkyGeometry.minutesAt(SkyGeometry.xOf(723)), 725);
      expect(SkyGeometry.minutesAt(SkyGeometry.xOf(1437)) % 5, 0);
    });

    test('the sun runs 06:00–20:00, the moon the rest, handing over at the '
        'horizon', () {
      expect(SkyGeometry.bodyAt(359), SkyBody.moon);
      expect(SkyGeometry.bodyAt(360), SkyBody.sun);
      expect(SkyGeometry.bodyAt(1200), SkyBody.sun);
      expect(SkyGeometry.bodyAt(1201), SkyBody.moon);
      expect(SkyGeometry.yOf(360), closeTo(SkyGeometry.horizonY, .001));
      expect(SkyGeometry.yOf(1200), closeTo(SkyGeometry.horizonY, .001));
      expect(SkyGeometry.yOf(359), closeTo(SkyGeometry.horizonY, .5));
      expect(SkyGeometry.yOf(1201), closeTo(SkyGeometry.horizonY, .5));
    });

    test('the sun peaks at 13:00; the moon is high around midnight', () {
      expect(SkyGeometry.yOf(780), closeTo(SkyGeometry.horizonY - 100, .001));
      expect(SkyGeometry.yOf(0), lessThan(SkyGeometry.horizonY - 55));
      expect(SkyGeometry.yOf(1439), lessThan(SkyGeometry.horizonY - 55));
      // Never above the arc's height.
      for (var t = 0; t < 1440; t += 5) {
        expect(SkyGeometry.yOf(t), greaterThanOrEqualTo(26));
        expect(SkyGeometry.yOf(t), lessThanOrEqualTo(SkyGeometry.horizonY));
      }
    });
  });

  group('palette', () {
    test('hits the table\'s stops exactly', () {
      expect(SkyPalette.at(0), (
        const Color(0xFF060918),
        const Color(0xFF121638),
      ));
      expect(
        SkyPalette.at(12 * 60),
        (const Color(0xFF2E8EE6), const Color(0xFFCDEBFF)),
      );
      expect(
        SkyPalette.at(19 * 60 + 30),
        (const Color(0xFF3E2F6E), const Color(0xFFF29520)),
      );
    });

    test('blends between stops and wraps at 24 h', () {
      final (top, _) = SkyPalette.at(10 * 60); // between 08:00 and 12:00
      expect(
        top,
        Color.lerp(const Color(0xFF3C86CF), const Color(0xFF2E8EE6), .5),
      );
      expect(SkyPalette.at(1440), SkyPalette.at(0));
    });

    test('nightness: full at night, none by day, ramping at dawn and dusk', () {
      expect(SkyPalette.nightness(0), 1);
      expect(SkyPalette.nightness(4 * 60), 1);
      expect(SkyPalette.nightness(21 * 60 + 30), 1);
      expect(SkyPalette.nightness(12 * 60), 0);
      expect(SkyPalette.nightness(6 * 60 + 30), 0);
      expect(SkyPalette.nightness(5 * 60 + 30), closeTo(.5, .001));
      expect(SkyPalette.nightness(20 * 60 + 15), closeTo(.5, .001));
    });

    test('the sun core goes from orange (low) to gold (high)', () {
      expect(SkyPalette.sunCore(0), SkyPalette.sunLow);
      expect(SkyPalette.sunCore(1), SkyPalette.sunHigh);
    });
  });

  test('22 fixed stars, twinkling .35 … 1, still when asked', () {
    expect(SkyStar.all.length, 22);
    expect(SkyStar.all.first.x, 32); // (0*97+23)%340+9
    final star = SkyStar.all.first;
    for (var s = 0.0; s < 3; s += .25) {
      expect(star.twinkle(s, still: false), inInclusiveRange(.35, 1));
    }
    expect(star.twinkle(1.2, still: true), 1);
  });
}
