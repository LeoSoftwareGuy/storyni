import 'dart:math' as math;
import 'dart:ui';

import 'fn_ctx.dart';
import 'fn_motion.dart';
import 'fn_random.dart';
import 'fn_text.dart';
import 'fn_tokens.dart';

/// The engine's ink and paper props (#494), drawn procedurally so they
/// follow any background: the Storyni balloon, the rubber stamps, masking
/// tape, brass pins, wooden pegs, paper slips and stars.
abstract final class FnProps {
  /// The stamp ring's words.
  static const ring = 'STORYNI · FIELD NOTES · ';

  /// The engine's `balloonPath`: envelope top at (x, y − s), neck at
  /// (x, y + 0.55 s).
  static Path balloonPath(double x, double y, double s) => Path()
    ..moveTo(x, y - s)
    ..cubicTo(
      x + s * 0.78,
      y - s,
      x + s * 0.86,
      y - s * 0.05,
      x + s * 0.2,
      y + s * 0.5,
    )
    ..lineTo(x + s * 0.14, y + s * 0.6)
    ..lineTo(x - s * 0.14, y + s * 0.6)
    ..lineTo(x - s * 0.2, y + s * 0.5)
    ..cubicTo(x - s * 0.86, y - s * 0.05, x - s * 0.78, y - s, x, y - s)
    ..close();

  /// The Storyni balloon in hand-drawn ink.
  static void balloon(
    FnCtx ctx,
    double x,
    double y,
    double s, {
    Color color = FnColors.inkBlue,
    Color? fill,
    double alpha = 1,
  }) {
    ctx.save();
    ctx.fade(alpha);
    const cap = StrokeCap.round;
    const join = StrokeJoin.round;
    final body = balloonPath(x, y, s);
    if (fill != null) ctx.fillPath(body, fill);
    ctx.strokePath(body, color, math.max(1.6, s * 0.07), cap: cap, join: join);
    final thin = math.max(1.1, s * 0.045);
    ctx.strokePath(
      Path()
        ..moveTo(x, y - s)
        ..cubicTo(
          x + s * 0.3,
          y - s * 0.6,
          x + s * 0.28,
          y,
          x + s * 0.08,
          y + s * 0.58,
        ),
      color,
      thin,
      cap: cap,
      join: join,
    );
    ctx.strokePath(
      Path()
        ..moveTo(x, y - s)
        ..cubicTo(
          x - s * 0.3,
          y - s * 0.6,
          x - s * 0.28,
          y,
          x - s * 0.08,
          y + s * 0.58,
        ),
      color,
      thin,
      cap: cap,
      join: join,
    );
    ctx.strokePath(
      Path()
        ..moveTo(x - s * 0.62, y - s * 0.3)
        ..quadraticBezierTo(x, y - s * 0.16, x + s * 0.62, y - s * 0.3),
      color,
      thin,
      cap: cap,
      join: join,
    );
    // Ropes and basket.
    ctx.strokePath(
      Path()
        ..moveTo(x - s * 0.13, y + s * 0.6)
        ..lineTo(x - s * 0.12, y + s * 0.86)
        ..moveTo(x + s * 0.13, y + s * 0.6)
        ..lineTo(x + s * 0.12, y + s * 0.86),
      color,
      thin,
      cap: cap,
      join: join,
    );
    ctx.strokePath(
      Path()
        ..addRect(Rect.fromLTWH(x - s * 0.15, y + s * 0.86, s * 0.3, s * 0.2)),
      color,
      math.max(1.4, s * 0.06),
      cap: cap,
      join: join,
    );
    ctx.restore();
  }

  /// The engine's `grunge`: seeded speckles erased from the ink around
  /// (x, y), so a stamp reads as rubber. Call inside [FnCtx.layer].
  static void grunge(
    FnCtx ctx,
    double x,
    double y,
    double r,
    Object seed, [
    int n = 60,
  ]) {
    final g = fnRng(seed);
    for (var i = 0; i < n; i++) {
      final a = g.next() * math.pi * 2;
      final d = math.sqrt(g.next()) * r;
      final alpha = 0.25 + g.next() * 0.6;
      final rad = 1 + g.next() * r * 0.035;
      ctx.canvas.drawCircle(
        Offset(x + math.cos(a) * d, y + math.sin(a) * d),
        rad,
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, alpha)
          ..blendMode = BlendMode.dstOut,
      );
    }
  }

  /// The round ink stamp with the balloon, pressed in at 1.25× → 1×.
  static void stampRound(
    FnCtx ctx,
    FnText text,
    double x,
    double y,
    double r,
    String words,
    Color color,
    double rot,
    double p,
    Object seed,
  ) {
    if (p <= 0) return;
    final k = 1 + 0.25 * (1 - FnMotion.eOut(p));
    final a = FnMotion.clamp(p * 2.5) * 0.88;
    ctx.save();
    ctx.fade(a);
    ctx.translate(x, y);
    ctx.rotate(rot);
    ctx.scale(k);
    final side = (r * 2.4).ceilToDouble();
    ctx.layer(
      Rect.fromCenter(center: Offset.zero, width: side, height: side),
      () {
        ctx.strokePath(
          Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)),
          color,
          r * 0.06,
        );
        ctx.strokePath(
          Path()
            ..addOval(Rect.fromCircle(center: Offset.zero, radius: r * 0.72)),
          color,
          r * 0.025,
        );
        final chars = words.runes.map(String.fromCharCode).toList();
        final step = math.pi * 2 / chars.length;
        for (var i = 0; i < chars.length; i++) {
          ctx.save();
          ctx.rotate(-math.pi / 2 + i * step);
          ctx.translate(r * 0.86, 0);
          ctx.rotate(math.pi / 2);
          text.glyph(ctx, chars[i], FnFont.stamp, r * 0.16, color);
          ctx.restore();
        }
        balloon(ctx, 0, -r * 0.05, r * 0.42, color: color);
        grunge(ctx, 0, 0, r * 1.05, seed, 140);
      },
    );
    ctx.restore();
  }

  /// The boxed ink stamp (`DAY 3`), pressed in at 1.3× → 1×.
  static void stampBox(
    FnCtx ctx,
    FnText text,
    double x,
    double y,
    String words,
    double size,
    Color color,
    double rot,
    double p,
    Object seed,
  ) {
    if (p <= 0) return;
    final tw = text.measure(words, FnFont.stamp, size);
    final w = (tw + size).ceilToDouble();
    final h = (size * 1.55).ceilToDouble();
    final k = 1 + 0.3 * (1 - FnMotion.eOut(p));
    ctx.save();
    ctx.fade(FnMotion.clamp(p * 2.5) * 0.9);
    ctx.translate(x, y);
    ctx.rotate(rot);
    ctx.scale(k);
    ctx.layer(
      Rect.fromCenter(center: Offset.zero, width: w + 20, height: h + 20),
      () {
        final box = Rect.fromCenter(center: Offset.zero, width: w, height: h);
        ctx.strokePath(Path()..addRect(box), color, size * 0.07);
        ctx.strokePath(
          Path()..addRect(box.deflate(size * 0.14)),
          color,
          size * 0.03,
        );
        // Canvas 2D's middle baseline sits about 0.35 em above the
        // alphabetic one for Oswald's capitals.
        text.label(
          ctx,
          words,
          0,
          size * 0.04 + size * 0.35,
          FnFont.stamp,
          size,
          color,
          align: FnAlign.center,
        );
        grunge(ctx, 0, 0, math.max(w, h) * 0.6, seed, 90);
      },
    );
    ctx.restore();
  }

  /// A strip of masking tape with torn ends.
  static void tape(
    FnCtx ctx,
    double x,
    double y,
    double w,
    double h,
    double rot,
    Object seed, {
    double alpha = 1,
  }) {
    final g = fnRng(seed);
    ctx.save();
    ctx.fade(alpha);
    ctx.translate(x, y);
    ctx.rotate(rot);
    const n = 5;
    final path = Path()
      ..moveTo(-w / 2, -h / 2)
      ..lineTo(w / 2, -h / 2);
    for (var i = 1; i <= n; i++) {
      path.lineTo(
        w / 2 + (i.isOdd ? -6 : 0) - g.next() * 3,
        -h / 2 + h * i / n,
      );
    }
    path.lineTo(-w / 2, h / 2);
    for (var i = n - 1; i >= 0; i--) {
      path.lineTo(
        -w / 2 + (i.isOdd ? 6 : 0) + g.next() * 3,
        -h / 2 + h * i / n,
      );
    }
    path.close();
    ctx.fillPath(
      path,
      FnColors.tape,
      shadow: const FnShadow(Color.fromRGBO(0, 0, 0, 0.12), 4),
    );
    ctx.restore();
  }

  /// A brass pin.
  static void pin(FnCtx ctx, double x, double y, [double r = 13]) {
    if (ctx.alpha <= 0) return;
    const FnShadow(Color.fromRGBO(0, 0, 0, 0.35), 6, dy: 3).paintPath(
      ctx,
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)),
    );
    ctx.canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()
        ..shader = Gradient.radial(
          Offset(x, y),
          r,
          [
            ctx.tint(const Color(0xFFF3DC96)),
            ctx.tint(FnColors.pin),
            ctx.tint(const Color(0xFF6E5320)),
          ],
          [0, 0.5, 1],
          TileMode.clamp,
          null,
          Offset(x - r * 0.35, y - r * 0.35),
          r * 0.1,
        ),
    );
  }

  /// A wooden clothes peg.
  static void peg(FnCtx ctx, double x, double y, [double s = 1]) {
    ctx.save();
    ctx.translate(x, y);
    ctx.scale(s);
    ctx.fillRect(
      const Rect.fromLTWH(-9, -26, 18, 62),
      const Color(0xFFC9A476),
      shadow: const FnShadow(Color.fromRGBO(0, 0, 0, 0.3), 5, dy: 3),
    );
    ctx.fillRect(const Rect.fromLTWH(-9, 4, 18, 3), const Color(0xFFA7855A));
    ctx.restore();
  }

  /// A torn paper slip behind text over a busy background.
  static void paperTag(
    FnCtx ctx,
    double x,
    double y,
    double w,
    double h,
    double rot,
    Object seed,
  ) {
    final g = fnRng(seed);
    ctx.save();
    ctx.translate(x, y);
    ctx.rotate(rot);
    final path = Path()..moveTo(-w / 2, -h / 2);
    for (var i = 0; i <= 24; i++) {
      path.lineTo(-w / 2 + w * i / 24, -h / 2 + (g.next() - 0.5) * 7);
    }
    path.lineTo(w / 2, h / 2);
    for (var i = 24; i >= 0; i--) {
      path.lineTo(-w / 2 + w * i / 24, h / 2 + (g.next() - 0.5) * 9);
    }
    path.close();
    ctx.fillPath(
      path,
      FnColors.paper,
      shadow: FnShadow.warm(blur: 18, dy: 8, a: 0.28),
    );
    ctx.restore();
  }

  /// Twinkling stars in [area].
  static void stars(
    FnCtx ctx,
    Object seed,
    int n,
    Rect area,
    double alpha,
    double time,
  ) {
    final g = fnRng(seed);
    ctx.save();
    for (var i = 0; i < n; i++) {
      final x = area.left + g.next() * area.width;
      final y = area.top + g.next() * area.height;
      final r = 0.8 + g.next() * 2.2;
      final ph = g.next() * 6;
      ctx.alpha = alpha * (0.55 + 0.45 * math.sin(time * 2 + ph));
      ctx.fillCircle(Offset(x, y), r, const Color(0xFFFFF8E6));
    }
    ctx.restore();
  }
}
