import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'fn_ctx.dart';
import 'fn_motion.dart';
import 'fn_tokens.dart';

/// Text that fits its box (the engine's `fit`): a size and its lines.
class FnFitted {
  const FnFitted(this.size, this.lines);

  final double size;
  final List<String> lines;
}

enum FnAlign { left, center, right }

/// The engine's text (#494) on [TextPainter]: measuring, wrapping (a long
/// word breaks, never "…"), fitting, the handwritten write-on and plain
/// labels. Layouts are cached — the same text at the same size and colour
/// is laid out once — so frames stay cheap and identical.
class FnText {
  final _painters = <_Key, TextPainter>{};
  final _widths = <(String, FnFont, int), double>{};
  final _fits = <Object, FnFitted>{};

  void dispose() {
    for (final p in _painters.values) {
      p.dispose();
    }
    _painters.clear();
    _widths.clear();
    _fits.clear();
  }

  /// The engine's `fnt`: sizes are whole pixels.
  static int px(double size) => size.round();

  TextPainter _painter(_Key key) {
    final hit = _painters[key];
    if (hit != null) return hit;
    if (_painters.length > 1500) dispose();
    final shadowSigma = key.halo > 0 ? key.size * 0.35 / 2 : 0.0;
    return _painters[key] = TextPainter(
      text: TextSpan(
        text: key.text,
        style: TextStyle(
          fontFamily: key.font.family,
          fontSize: key.size.toDouble(),
          color: Color(key.color),
          height: 1,
          shadows: key.halo > 0
              ? [
                  Shadow(
                    color: Color.fromRGBO(243, 234, 217, key.halo / 100),
                    // Flutter's blur radius → the Canvas 2D sigma.
                    blurRadius: math.max(0, (shadowSigma - 0.5) / 0.57735),
                  ),
                ]
              : null,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
  }

  /// `ctx.measureText(text).width` at [size].
  double measure(String text, FnFont font, double size) =>
      _widths[(text, font, px(size))] ??= _painter(
        _Key(text, font, px(size), 0xFF000000, 0),
      ).width;

  /// The engine's `wrap`.
  List<String> wrap(String text, FnFont font, double size, double maxW) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final lines = <String>[];
    var cur = '';
    for (final w in words) {
      final t = cur.isEmpty ? w : '$cur $w';
      if (measure(t, font, size) <= maxW || cur.isEmpty) {
        if (cur.isEmpty && measure(w, font, size) > maxW) {
          // A very long word breaks, never with an ellipsis.
          var part = '';
          // By code point, as the engine's `for…of`.
          for (final ch in w.runes.map(String.fromCharCode)) {
            if (measure(part + ch, font, size) > maxW && part.isNotEmpty) {
              lines.add(part);
              part = ch;
            } else {
              part += ch;
            }
          }
          cur = part;
        } else {
          cur = t;
        }
      } else {
        lines.add(cur);
        cur = w;
      }
    }
    if (cur.isNotEmpty) lines.add(cur);
    return lines;
  }

  /// The engine's `fit`: the largest size from [maxSize] down to [minSize]
  /// (step 2) that fits in [maxLines]; below that, [minSize] with more
  /// lines.
  FnFitted fit(
    String text,
    FnFont font,
    double maxW,
    int maxLines,
    double maxSize,
    double minSize,
  ) => _fits[('fit', text, font, maxW, maxLines, maxSize, minSize)] ??= () {
    for (var s = maxSize; s >= minSize; s -= 2) {
      final l = wrap(text, font, px(s).toDouble(), maxW);
      if (l.length <= maxLines) return FnFitted(px(s).toDouble(), l);
    }
    return FnFitted(
      px(minSize).toDouble(),
      wrap(text, font, px(minSize).toDouble(), maxW),
    );
  }();

  /// The engine's `fitTitle`: one line at a good size, else a balanced
  /// two-line break (or up to three).
  FnFitted fitTitle(
    String text,
    FnFont font,
    double maxW,
    double maxSize,
    double minSize,
  ) => _fits[('title', text, font, maxW, maxSize, minSize)] ??= () {
    for (var s = maxSize; s >= (maxSize * 0.72).roundToDouble(); s -= 2) {
      if (measure(text, font, s) <= maxW) {
        return FnFitted(px(s).toDouble(), [text]);
      }
    }
    final f = fit(text, font, maxW, 3, maxSize, minSize);
    if (f.lines.length != 2) return f;
    final w = text.split(RegExp(r'\s+'));
    List<String>? best;
    var bestM = double.infinity;
    for (var k = 1; k < w.length; k++) {
      final a = w.sublist(0, k).join(' ');
      final b = w.sublist(k).join(' ');
      final m = math.max(measure(a, font, f.size), measure(b, font, f.size));
      if (m <= maxW && m < bestM) {
        bestM = m;
        best = [a, b];
      }
    }
    return best == null ? f : FnFitted(f.size, best);
  }();

  /// Paints one line with its alphabetic baseline at [y].
  void _line(
    FnCtx ctx,
    String text,
    FnFont font,
    double size,
    Color color,
    double x,
    double y, {
    double halo = 0,
  }) {
    final c = ctx.tint(color);
    if (c.a <= 0) return;
    // Alpha in 1/64 steps keeps the cache small through a fade.
    final a = (c.a * 64).round() / 64;
    final painter = _painter(
      _Key(
        text,
        font,
        px(size),
        c.withValues(alpha: a).toARGB32(),
        (halo * ctx.alpha * 100).round(),
      ),
    );
    final base = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    painter.paint(ctx.canvas, Offset(x, y - base));
  }

  /// The engine's `written`: [f] written on left to right, line by line,
  /// [p] of the way. Returns the block's height.
  double written(
    FnCtx ctx,
    FnFitted f,
    double x,
    double y, {
    required FnFont font,
    Color color = FnColors.ink,
    FnAlign align = FnAlign.left,
    double lh = 1.12,
    double p = 1,
    double rot = 0,
    double halo = 0,
  }) {
    ctx.save();
    var ox = x;
    var oy = y;
    if (rot != 0) {
      ctx.translate(x, y);
      ctx.rotate(rot);
      ox = 0;
      oy = 0;
    }
    final widths = [for (final l in f.lines) measure(l, font, f.size)];
    final total = widths.fold<double>(0, (a, b) => a + b);
    var budget = FnMotion.clamp(p) * (total == 0 ? 1 : total);
    for (var i = 0; i < f.lines.length; i++) {
      final w = widths[i];
      final ly = oy + f.size * 0.9 + i * f.size * lh;
      final lx = switch (align) {
        FnAlign.center => ox - w / 2,
        FnAlign.right => ox - w,
        FnAlign.left => ox,
      };
      final show = math.min(w, budget);
      budget -= w;
      if (show <= 0) continue;
      ctx.save();
      ctx.canvas.clipRect(
        Rect.fromLTWH(lx - 20, ly - f.size * 1.3, show + 22, f.size * 1.9),
      );
      _line(ctx, f.lines[i], font, f.size, color, lx, ly, halo: halo);
      ctx.restore();
    }
    ctx.restore();
    return f.lines.length * f.size * lh;
  }

  /// The engine's `label`: one line, its baseline at [y].
  void label(
    FnCtx ctx,
    String text,
    double x,
    double y,
    FnFont font,
    double size,
    Color color, {
    FnAlign align = FnAlign.left,
    double alpha = 1,
  }) {
    if (text.isEmpty) return;
    ctx.save();
    ctx.fade(alpha);
    final w = measure(text, font, size);
    final lx = switch (align) {
      FnAlign.center => x - w / 2,
      FnAlign.right => x - w,
      FnAlign.left => x,
    };
    _line(ctx, text, font, px(size).toDouble(), color, lx, y);
    ctx.restore();
  }

  /// One glyph centred on (0, 0) — the stamp ring's letters.
  void glyph(FnCtx ctx, String ch, FnFont font, double size, Color color) {
    final painter = _painter(
      _Key(ch, font, px(size), ctx.tint(color).toARGB32(), 0),
    );
    painter.paint(
      ctx.canvas,
      Offset(-painter.width / 2, -painter.height / 2),
    );
  }
}

class _Key {
  const _Key(this.text, this.font, this.size, this.color, this.halo);

  final String text;
  final FnFont font;
  final int size;
  final int color;

  /// The mist halo's alpha, in hundredths.
  final int halo;

  @override
  bool operator ==(Object other) =>
      other is _Key &&
      other.text == text &&
      other.font == font &&
      other.size == size &&
      other.color == color &&
      other.halo == halo;

  @override
  int get hashCode => Object.hash(text, font, size, color, halo);
}
