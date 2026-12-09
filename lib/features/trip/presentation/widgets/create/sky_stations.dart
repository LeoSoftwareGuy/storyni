import 'dart:ui';

/// Where the balloon sits in the sky band (create-memory spec § 2).
abstract final class SkyMetrics {
  /// The band's design width; stations scale to the real width.
  static const designWidth = 402.0;

  /// The design's height, which the station, cloud and star offsets are in.
  static const designHeight = 168.0;

  /// The band as drawn: taller than the design (#529), every offset scaled
  /// down it by [yScale]; the balloon keeps its size.
  static const height = 224.0;
  static const yScale = height / designHeight;
  static const balloonWidth = 32.0;
  static const balloonHeight = 45.0;

  /// Top-left of the balloon at each station, in design px. Station `n` is
  /// where the balloon sits on step `n + 1`.
  static const stations = <Offset>[
    Offset(34, 116),
    Offset(94, 104),
    Offset(156, 92),
    Offset(216, 80),
    Offset(272, 69),
    Offset(326, 58),
  ];

  /// The balloon's top-left at [station], for a band [width] wide.
  static Offset balloonTopLeft(int station, double width) {
    final s = stations[station];
    return Offset(s.dx * width / designWidth, s.dy * yScale);
  }

  /// The point the trail runs through at [station]: the balloon's centre-x,
  /// 2 px above its bottom.
  static Offset anchor(int station, double width) {
    final topLeft = balloonTopLeft(station, width);
    return Offset(
      topLeft.dx + balloonWidth / 2,
      topLeft.dy + balloonHeight - 2,
    );
  }
}

/// The trail's dots, [spacing] px apart, along the line through the
/// stations from [from] to the last one.
List<Offset> trailDots(int from, double width, {double spacing = 6}) {
  final path = Path();
  for (var i = from; i < SkyMetrics.stations.length; i++) {
    final a = SkyMetrics.anchor(i, width);
    if (i == from) {
      path.moveTo(a.dx, a.dy);
    } else {
      path.lineTo(a.dx, a.dy);
    }
  }
  final dots = <Offset>[];
  for (final metric in path.computeMetrics()) {
    for (var d = 0.0; d <= metric.length; d += spacing) {
      dots.add(metric.getTangentForOffset(d)!.position);
    }
  }
  return dots;
}
