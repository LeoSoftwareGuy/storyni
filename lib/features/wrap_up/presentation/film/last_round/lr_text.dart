import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Laid-out text for the film (#476), made once and reused every frame.
/// Typing and chalk writing reveal a laid-out line by clipping it, so no
/// frame lays text out again.
///
/// Styles are keyed by their values, so only plain styles (a colour, no
/// foreground paint) go through [layout]; glowing neon text goes through
/// [custom] with its own key.
class LrText {
  final _cache = <String, TextPainter>{};

  TextPainter layout(
    String text,
    TextStyle style, {
    double? maxWidth,
    TextAlign align = TextAlign.left,
  }) {
    final key = '${style.hashCode}|$maxWidth|${align.index}|$text';
    return _cache[key] ??= TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout(maxWidth: maxWidth ?? double.infinity);
  }

  /// A painter made by [build] once under [key].
  TextPainter custom(String key, TextPainter Function() build) =>
      _cache[key] ??= build();

  /// Draws [painter] with its [anchor] point at [at] (0,0 = top-left,
  /// 0.5,0.5 = centre), at [opacity], revealed from the left up to
  /// [reveal] (0–1) of its width.
  static void draw(
    Canvas canvas,
    TextPainter painter,
    Offset at, {
    Offset anchor = Offset.zero,
    double opacity = 1,
    double reveal = 1,
  }) {
    if (opacity <= 0 || reveal <= 0) return;
    final topLeft = at.translate(
      -painter.width * anchor.dx,
      -painter.height * anchor.dy,
    );
    final bounds = (topLeft & painter.size).inflate(80);
    canvas.save();
    if (reveal < 1) {
      // The write-on: `clip-path: inset(−25% (1−p)·100% −25% −6%)`.
      final w = painter.width, h = painter.height;
      canvas.clipRect(
        Rect.fromLTRB(
          topLeft.dx - .06 * w,
          topLeft.dy - .25 * h,
          topLeft.dx + w * reveal,
          topLeft.dy + 1.25 * h,
        ),
      );
    }
    if (opacity < 1) {
      canvas.saveLayer(
        bounds,
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity.clamp(0.0, 1.0)),
      );
      painter.paint(canvas, topLeft);
      canvas.restore();
    } else {
      painter.paint(canvas, topLeft);
    }
    canvas.restore();
  }

  /// Draws a one-line mono [painter] with its first [chars] characters
  /// shown, the type-writer way (the font is monospaced).
  static void typed(
    Canvas canvas,
    TextPainter painter,
    Offset topLeft,
    double chars, {
    double opacity = 1,
  }) {
    final length = painter.plainText.runes.length;
    if (length == 0 || chars <= 0) return;
    final shown = math.min(chars.floorToDouble(), length.toDouble());
    draw(
      canvas,
      painter,
      topLeft,
      opacity: opacity,
      reveal: shown / length,
    );
  }

  void dispose() {
    for (final p in _cache.values) {
      p.dispose();
    }
    _cache.clear();
  }
}
