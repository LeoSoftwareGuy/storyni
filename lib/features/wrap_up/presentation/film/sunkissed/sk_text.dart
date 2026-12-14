import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'sk_math.dart';
import 'sk_tokens.dart';

/// Sunkissed's hand lettering (#551, the engine's `hand`): Caveat written
/// left to right by a growing clip, [p] 0…1 of its width.
abstract final class SkText {
  static final _cache = <String, TextPainter>{};

  /// The safe area free-standing words keep to, as fractions of the frame
  /// width (#557: a stop label ran off the left edge).
  static const safeLeft = 0.12;
  static const safeRight = 0.88;

  /// The canvas transform a scene starts drawing with (set by
  /// `SkSceneContext`), so a word's place on screen is measured in frame
  /// units whatever the scene's camera — and whatever scale a test or the
  /// player draws the frame at.
  static Float64List? frameBase;

  /// For tests: every free-standing word drawn, with its box on screen in
  /// frame units. Null (the default) records nothing.
  @visibleForTesting
  static List<(String, Rect)>? debugDrawn;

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

  /// The current transform relative to [frameBase]: its x scale and where
  /// the local origin lands (x, y), in frame units. Null without a base.
  static (double, double, double)? _screen(ui.Canvas canvas) {
    final base = frameBase;
    if (base == null) return null;
    // 2D affine parts of the column-major 4 × 4 matrices.
    final m = canvas.getTransform();
    final (a, b, c, d) = (base[0], base[1], base[4], base[5]);
    final det = a * d - b * c;
    if (det == 0) return null;
    // Where local (px, py) lands: base⁻¹ · m · (px, py).
    (double, double) at(double px, double py) {
      final sx = m[0] * px + m[4] * py + m[12] - base[12];
      final sy = m[1] * px + m[5] * py + m[13] - base[13];
      return ((d * sx - c * sy) / det, (-b * sx + a * sy) / det);
    }

    final o = at(0, 0);
    final e = at(1, 0);
    final dx = e.$1 - o.$1;
    final dy = e.$2 - o.$2;
    return (math.sqrt(dx * dx + dy * dy), o.$1, o.$2);
  }

  /// [text] in at most [maxLines] lines of at most [maxWidth], centred on
  /// [x] (or from [x] with [align] left), the first baseline at [y]: words
  /// wrap; past [maxLines] at [size] the type gets smaller (to 70 %),
  /// then the last line holds the rest. Written line by line as [p] runs
  /// 0…1, each line's share by its length (#557: a scene's note line).
  /// Returns the lines' height.
  static double lines(
    ui.Canvas canvas,
    String text,
    double x,
    double y,
    double size,
    double p, {
    required double maxWidth,
    int maxLines = 2,
    int weight = 500,
    TextAlign align = TextAlign.center,
    Color color = SkColors.ink,
    Color? shadow,
  }) {
    var s = size;
    var rows = wrap(text, s, maxWidth, weight: weight);
    while (rows.length > maxLines && s > size * 0.7) {
      s -= 1;
      rows = wrap(text, s, maxWidth, weight: weight);
    }
    if (rows.length > maxLines) {
      rows = [
        ...rows.take(maxLines - 1),
        rows.skip(maxLines - 1).join(' '),
      ];
    }
    final total = rows.fold<int>(0, (a, r) => a + r.length);
    var acc = 0;
    final lineH = s * 1.12;
    for (var i = 0; i < rows.length; i++) {
      final a = total == 0 ? 0.0 : acc / total;
      acc += rows[i].length;
      final b = total == 0 ? 1.0 : acc / total;
      hand(
        canvas,
        rows[i],
        x,
        y + i * lineH,
        s,
        skSeg(p, a, b),
        weight: weight,
        align: align,
        color: color,
        shadow: shadow,
        maxWidth: maxWidth,
      );
    }
    return rows.length * lineH;
  }

  /// [text]'s words in lines of at most [maxWidth] at [size].
  static List<String> wrap(
    String text,
    double size,
    double maxWidth, {
    int weight = 500,
  }) {
    final out = <String>[];
    var cur = '';
    for (final word in text.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      final t = cur.isEmpty ? word : '$cur $word';
      if (cur.isNotEmpty && widthOf(t, size, weight: weight) > maxWidth) {
        out.add(cur);
        cur = word;
      } else {
        cur = t;
      }
    }
    if (cur.isNotEmpty) out.add(cur);
    return out;
  }

  /// [text] at most [max] characters: past it, cut at a word with "…"
  /// (#557: a stop label is a place name, or a short caption).
  static String short(String text, int max) {
    final t = text.trim();
    if (t.runes.length <= max) return t;
    final cut = String.fromCharCodes(t.runes.take(max - 1));
    final space = cut.lastIndexOf(' ');
    final head = space >= max * 0.5 ? cut.substring(0, space) : cut;
    return '${head.trimRight().replaceAll(RegExp(r'[,;:.\-–—]+$'), '')}…';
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
    double size0,
    double p, {
    int weight = 700,
    TextAlign align = TextAlign.center,
    Color color = SkColors.ink,
    double alpha = 1,
    double rot = 0,
    Color? shadow,
    double? maxWidth,
    bool safe = true,
  }) {
    var size = size0;
    var tp = _painter(text, size, weight, color, 8, shadow);
    // Too wide for [maxWidth]: smaller, never below 55 %.
    if (maxWidth != null && tp.width > maxWidth) {
      size = math.max(size * 0.55, size * maxWidth / tp.width);
      tp = _painter(text, size, weight, color, 8, shadow);
    }
    var w = tp.width;
    if (p <= 0) return w;
    var x0 = switch (align) {
      TextAlign.right || TextAlign.end => x - w,
      TextAlign.left || TextAlign.start || TextAlign.justify => x,
      TextAlign.center => x - w / 2,
    };
    // Free-standing words stay inside the safe area on screen (#557):
    // smaller when wider than it, else moved in. A print's caption travels
    // with its print ([safe] false).
    final screen = _screen(canvas);
    if (safe && screen != null && rot == 0) {
      final sx = screen.$1;
      const lo = safeLeft * SkFrame.width;
      const hi = safeRight * SkFrame.width;
      if (w * sx > hi - lo) {
        size *= (hi - lo) / (w * sx);
        tp = _painter(text, size, weight, color, 8, shadow);
        final nw = tp.width;
        x0 += switch (align) {
          TextAlign.right || TextAlign.end => w - nw,
          TextAlign.center => (w - nw) / 2,
          _ => 0,
        };
        w = nw;
      }
      final left = screen.$2 + x0 * sx;
      final right = left + w * sx;
      if (left < lo) x0 += (lo - left) / sx;
      if (right > hi) x0 -= (right - hi) / sx;
    }
    if (debugDrawn != null && safe && screen != null) {
      debugDrawn!.add((
        text,
        Rect.fromLTWH(
          screen.$2 + x0 * screen.$1,
          screen.$3 + (y - size) * screen.$1,
          w * screen.$1,
          size * 1.2 * screen.$1,
        ),
      ));
    }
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
