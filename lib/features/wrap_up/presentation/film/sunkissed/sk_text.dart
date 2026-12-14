import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'sk_math.dart';
import 'sk_tokens.dart';

/// Sunkissed's hand lettering (#551, the engine's `hand`): Caveat written
/// left to right by a growing clip, [p] 0…1 of its width.
abstract final class SkText {
  static final _cache = <String, TextPainter>{};

  static TextPainter _painter(
    String text,
    double size,
    int weight,
    Color color,
    double? shadowBlur,
    Color? shadow,
  ) {
    final key = '$weight|$size|${color.toARGB32()}|$shadowBlur|$text';
    final hit = _cache[key];
    if (hit != null) return hit;
    if (_cache.length > 160) _cache.clear();
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: SkFonts.family(weight),
          fontSize: size,
          color: color,
          height: 1,
          shadows: shadow == null
              ? null
              : [Shadow(color: shadow, blurRadius: shadowBlur ?? 8)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    return _cache[key] = tp;
  }

  /// The width of [text] at [size] (for sizing a label to its caption).
  static double widthOf(String text, double size, {int weight = 700}) =>
      _painter(text, size, weight, SkColors.ink, null, null).width;

  /// Writes [text] with its baseline at [y]; [align] is where [x] sits in
  /// it. Returns the full text width. Nothing is drawn at `p <= 0`.
  static double hand(
    ui.Canvas canvas,
    String text,
    double x,
    double y,
    double size,
    double p, {
    int weight = 700,
    TextAlign align = TextAlign.center,
    Color color = SkColors.ink,
    double alpha = 1,
    double rot = 0,
    Color? shadow,
  }) {
    final tp = _painter(text, size, weight, color, 8, shadow);
    final w = tp.width;
    if (p <= 0) return w;
    final x0 = switch (align) {
      TextAlign.right || TextAlign.end => x - w,
      TextAlign.left || TextAlign.start || TextAlign.justify => x,
      TextAlign.center => x - w / 2,
    };
    final baseline = tp.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    canvas.save();
    canvas.translate(x0, y);
    if (rot != 0) canvas.rotate(rot);
    canvas.clipRect(
      Rect.fromLTWH(-4, -size * 1.2, (w + 8) * skSat(p), size * 1.8),
    );
    if (alpha < 1) {
      canvas.saveLayer(
        Rect.fromLTWH(-8, -size * 1.4, w + 16, size * 2.2),
        Paint()..color = Color.fromRGBO(0, 0, 0, math.max(0, alpha)),
      );
    }
    tp.paint(canvas, Offset(0, -baseline));
    if (alpha < 1) canvas.restore();
    canvas.restore();
    return w;
  }
}
