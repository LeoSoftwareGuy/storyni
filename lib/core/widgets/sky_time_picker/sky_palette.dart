import 'dart:math' as math;
import 'dart:ui';

import 'time_minutes.dart';

/// Which body crosses the dial's sky.
enum SkyBody { sun, moon }

/// The dial's geometry and the maths of its two arcs (spec § 3). A 358 × 172
/// card; x is linear in time, so any tap jumps straight to a time.
abstract final class SkyGeometry {
  static const width = 358.0;
  static const height = 172.0;
  static const padding = 20.0;

  /// The horizon's y.
  static const horizonY = 126.0;
  static const dayHeight = 100.0;
  static const nightHeight = 64.0;

  /// The sun hands over to the moon here (06:00 / 20:00).
  static const sunrise = 360;
  static const sunset = 1200;

  /// Dragging snaps to this many minutes.
  static const step = 5;
  static const lastStep = minutesPerDay - step;

  static double xOf(num minutes) =>
      padding + (minutes / minutesPerDay) * (width - 2 * padding);

  /// The time under [x] (card coordinates), snapped to [step] and clamped to
  /// 00:00 … 23:55.
  static int minutesAt(double x) {
    final raw = (x - padding) / (width - 2 * padding) * minutesPerDay;
    return ((raw / step).round() * step).clamp(0, lastStep);
  }

  static SkyBody bodyAt(int minutes) =>
      minutes >= sunrise && minutes <= sunset ? SkyBody.sun : SkyBody.moon;

  /// How high the body is, 0 (horizon) … 1 (top of its arc).
  static double altitudeAt(int minutes) {
    if (minutes >= sunrise && minutes <= sunset) {
      return math.sin(math.pi * (minutes - sunrise) / (sunset - sunrise));
    }
    final p =
        ((minutes - sunset + minutesPerDay) % minutesPerDay) /
        (minutesPerDay - sunset + sunrise);
    return math.sin(math.pi * p);
  }

  static double yOf(int minutes) {
    final h = bodyAt(minutes) == SkyBody.sun ? dayHeight : nightHeight;
    return horizonY - h * altitudeAt(minutes);
  }
}

/// The sky's colours by hour (spec § 3): a vertical gradient from the top to
/// the horizon, interpolated between these stops. This is the dial's own art,
/// not the app's theme.
abstract final class SkyPalette {
  static const _stops = <(double, Color, Color)>[
    (0, Color(0xFF060918), Color(0xFF121638)),
    (4.5, Color(0xFF0B1030), Color(0xFF1E2350)),
    (5.5, Color(0xFF1F2D5E), Color(0xFF5A5A8C)),
    (6.5, Color(0xFF3F64A8), Color(0xFFE9B4A0)),
    (8, Color(0xFF3C86CF), Color(0xFFBFDDF2)),
    (12, Color(0xFF2E8EE6), Color(0xFFCDEBFF)),
    (15.5, Color(0xFF3F82CC), Color(0xFFE8D7B0)),
    (18, Color(0xFF5A4C8C), Color(0xFFF2A65A)),
    (19.5, Color(0xFF3E2F6E), Color(0xFFF29520)),
    (20.5, Color(0xFF1A1A45), Color(0xFF6A3550)),
    (21.5, Color(0xFF0E1234), Color(0xFF241E4E)),
    (24, Color(0xFF060918), Color(0xFF121638)),
  ];

  /// The night tracks and the sun's low-horizon core, from the same art.
  static const nightTrack = Color(0xFFB89AE8);
  static const sunLow = Color(0xFFF29520);
  static const sunHigh = Color(0xFFFFE9A8);

  /// The sky's (top, horizon) colours at [minutes].
  static (Color, Color) at(int minutes) {
    final h = wrapMinutes(minutes) / 60;
    for (var i = 0; i < _stops.length - 1; i++) {
      final (h0, top0, bottom0) = _stops[i];
      final (h1, top1, bottom1) = _stops[i + 1];
      if (h >= h0 && h <= h1) {
        final k = (h - h0) / (h1 - h0);
        return (Color.lerp(top0, top1, k)!, Color.lerp(bottom0, bottom1, k)!);
      }
    }
    return (_stops.first.$2, _stops.first.$3);
  }

  /// How much of the night shows: 1 before 04:30 and after 21:00, 0 from
  /// 06:30 to 19:30, ramping over dawn and dusk. Drives the stars.
  static double nightness(int minutes) {
    final h = wrapMinutes(minutes) / 60;
    if (h < 4.5 || h > 21) return 1;
    if (h < 6.5) return (6.5 - h) / 2;
    if (h > 19.5) return (h - 19.5) / 1.5;
    return 0;
  }

  /// The sun's core: orange near the horizon, pale gold when high.
  static Color sunCore(double altitude) =>
      Color.lerp(sunLow, sunHigh, math.min(1, altitude * 1.4))!;
}
