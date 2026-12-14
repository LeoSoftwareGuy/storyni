import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../field_notes/fn_ctx.dart';
import '../field_notes/fn_motion.dart';
import 'fs_tokens.dart';

/// Text that fits its box (the engine's `fit`): a size and its lines.
class FsFitted {
  const FsFitted(this.size, this.lines);

  final double size;
  final List<String> lines;
}

enum FsAlign { left, center, right }

/// Where `y` sits on a line: Canvas 2D's `alphabetic` or `middle`.
enum FsBaseline { alphabetic, middle }

/// Canvas 2D's `shadowColor` / `shadowBlur` for text.
class FsGlow {
  const FsGlow(this.color, this.blur);

  final Color color;

  /// Canvas 2D's blur: twice the Gaussian sigma.
  final double blur;
}

/// First Snow's text (#508) on [TextPainter]: measuring, wrapping (a long
/// word breaks, never "…"), the engine's `fit` (largest size that fits in
/// its lines, step 2 px), the write-on reveal, a finger in frost
/// (`fingerInk`) and letters pressed into snow (`pressed`). Layouts are
/// cached, so frames stay cheap and identical.
class FsText {
  final _painters = <_Key, TextPainter>{};
  final _widths = <(String, FsFont, int, int), double>{};
  final _fits = <Object, FsFitted>{};

  void dispose() {
    for (final p in _painters.values) {
      p.dispose();
    }
    _painters.clear();
    _widths.clear();
    _fits.clear();
  }

  static int px(double size) => size.round();

  TextPainter _painter(_Key key) {
    final hit = _painters[key];
    if (hit != null) return hit;
    if (_painters.length > 1500) dispose();
    final sigma = key.glowBlur / 2;
    return _painters[key] = TextPainter(
      text: TextSpan(
        text: key.text,
        style: TextStyle(
          fontFamily: key.font.family,
          fontStyle: key.font.italic ? FontStyle.italic : FontStyle.normal,
          fontSize: key.size.toDouble(),
          letterSpacing: key.spacing / 10,
          color: Color(key.color),
          height: 1,
          shadows: key.glow == 0
              ? null
              : [
                  Shadow(
                    color: Color(key.glow),
                    // Flutter's blur radius → the Canvas 2D sigma.
                    blurRadius: math.max(0, (sigma - 0.5) / 0.57735),
                  ),
                ],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
  }

  /// `ctx.measureText(text).width` at [size], with [spacing] px between
  /// letters.
  double measure(String text, FsFont font, double size, {double spacing = 0}) =>
      _widths[(text, font, px(size), (spacing * 10).round())] ??= _painter(
        _Key(text, font, px(size), 0xFF000000, (spacing * 10).round(), 0, 0),
      ).width;

  /// The engine's `wrap`; a word wider than the box breaks by letter.
  List<String> wrap(String text, FsFont font, double size, double maxW) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final lines = <String>[];
    var cur = '';
    for (final w in words) {
      final t = cur.isEmpty ? w : '$cur $w';
      if (measure(t, font, size) <= maxW || cur.isEmpty) {
        if (cur.isEmpty && measure(w, font, size) > maxW) {
          var part = '';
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
  /// lines — never cut.
  FsFitted fit(
    String text,
    FsFont font,
    double maxW,
    int maxLines,
    double maxSize,
    double minSize,
  ) => _fits[(text, font, maxW, maxLines, maxSize, minSize)] ??= () {
    for (var s = maxSize; s >= minSize; s -= 2) {
      final l = wrap(text, font, px(s).toDouble(), maxW);
      if (l.length <= maxLines) return FsFitted(px(s).toDouble(), l);
    }
    return FsFitted(
      px(minSize).toDouble(),
      wrap(text, font, px(minSize).toDouble(), maxW),
    );
  }();

  /// One line at (x, y) — left x, its baseline (or middle) at y.
  void line(
    FnCtx ctx,
    String text,
    FsFont font,
    double size,
    Color color,
    double x,
    double y, {
    FsAlign align = FsAlign.left,
    FsBaseline baseline = FsBaseline.alphabetic,
    FsGlow? glow,
    double spacing = 0,
  }) {
    if (text.isEmpty) return;
    final c = ctx.tint(color);
    if (c.a <= 0) return;
    // Alpha in 1/64 steps keeps the cache small through a fade.
    final a = (c.a * 64).round() / 64;
    if (a <= 0) return;
    final g = glow == null
        ? 0
        : ctx
              .tint(glow.color)
              .withValues(
                alpha: (ctx.tint(glow.color).a * 64).round() / 64,
              )
              .toARGB32();
    final painter = _painter(
      _Key(
        text,
        font,
        px(size),
        c.withValues(alpha: a).toARGB32(),
        (spacing * 10).round(),
        g,
        glow == null ? 0 : glow.blur.round(),
      ),
    );
    final w = painter.width;
    final lx = switch (align) {
      FsAlign.center => x - w / 2,
      FsAlign.right => x - w,
      FsAlign.left => x,
    };
    final base = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final ly = switch (baseline) {
      FsBaseline.alphabetic => y - base,
      // Canvas 2D's `middle`: the em box's middle.
      FsBaseline.middle => y - base + px(size) * 0.32,
    };
    painter.paint(ctx.canvas, Offset(lx, ly));
  }

  /// The engine's `revealText`: [f] written left to right, line by line,
  /// [p] of its letters shown; each line drawn by [draw] at its left x
  /// and baseline.
  void reveal(
    FnCtx ctx,
    FsFitted f,
    FsFont font,
    double x,
    double y,
    double lh,
    FsAlign align,
    double p,
    void Function(String line, double lx, double ly) draw,
  ) {
    final total = f.lines.fold<int>(0, (a, l) => a + l.length);
    final tot = total == 0 ? 1 : total;
    var acc = 0;
    for (final (i, l) in f.lines.indexed) {
      final lp = FnMotion.clamp((p * tot - acc) / math.max(1, l.length));
      acc += l.length;
      if (lp <= 0) continue;
      final w = measure(l, font, f.size);
      final lx = switch (align) {
        FsAlign.center => x - w / 2,
        FsAlign.right => x - w,
        FsAlign.left => x,
      };
      final ly = y + i * lh;
      ctx.save();
      ctx.canvas.clipRect(
        Rect.fromLTWH(lx - 20, ly - f.size * 1.2, (w + 40) * lp, f.size * 1.8),
      );
      draw(l, lx, ly);
      ctx.restore();
    }
  }

  /// The engine's `fingerInk`: a letter wiped in frost — a faint offset
  /// highlight (dark on a light pane), then the ink with a soft shadow.
  void fingerInk(
    FnCtx ctx,
    String l,
    double x,
    double y,
    double size,
    Color ink, {
    bool light = false,
  }) {
    line(
      ctx,
      l,
      FsFont.hand,
      size,
      light
          ? const Color.fromRGBO(10, 20, 40, 0.5)
          : const Color.fromRGBO(255, 255, 255, 0.35),
      x + size * 0.025,
      y + size * 0.03,
    );
    line(
      ctx,
      l,
      FsFont.hand,
      size,
      ink,
      x,
      y,
      glow: FsGlow(const Color.fromRGBO(10, 20, 40, 0.35), size * 0.08),
    );
  }

  /// The engine's `pressed`: an imprint in snow lit from the top left.
  void pressed(
    FnCtx ctx,
    String l,
    double x,
    double y,
    double size, {
    Color ink = FsColors.pressedInk,
    FsAlign align = FsAlign.left,
  }) {
    line(
      ctx,
      l,
      FsFont.hand,
      size,
      const Color.fromRGBO(255, 255, 255, 0.85),
      x + size * 0.035,
      y + size * 0.04,
      align: align,
    );
    line(
      ctx,
      l,
      FsFont.hand,
      size,
      const Color.fromRGBO(20, 40, 80, 0.35),
      x - size * 0.02,
      y - size * 0.025,
      align: align,
    );
    line(ctx, l, FsFont.hand, size, ink, x, y, align: align);
  }

  /// The engine's `pressedBlock`: [text] fitted and pressed into snow,
  /// [p] of it written. Returns the fit.
  FsFitted pressedBlock(
    FnCtx ctx,
    String text,
    double x,
    double y,
    double maxW,
    double size,
    double minSize,
    int maxLines,
    FsAlign align, {
    double p = 1,
    Color ink = FsColors.pressedInk,
  }) {
    final f = fit(text, FsFont.hand, maxW, maxLines, size, minSize);
    reveal(
      ctx,
      f,
      FsFont.hand,
      x,
      y,
      f.size * 1.05,
      align,
      p,
      (l, lx, ly) => pressed(ctx, l, lx, ly, f.size, ink: ink),
    );
    return f;
  }
}

class _Key {
  const _Key(
    this.text,
    this.font,
    this.size,
    this.color,
    this.spacing,
    this.glow,
    this.glowBlur,
  );

  final String text;
  final FsFont font;
  final int size;
  final int color;

  /// Letter spacing in tenths of a pixel.
  final int spacing;
  final int glow;
  final int glowBlur;

  @override
  bool operator ==(Object other) =>
      other is _Key &&
      other.text == text &&
      other.font == font &&
      other.size == size &&
      other.color == color &&
      other.spacing == spacing &&
      other.glow == glow &&
      other.glowBlur == glowBlur;

  @override
  int get hashCode =>
      Object.hash(text, font, size, color, spacing, glow, glowBlur);
}
