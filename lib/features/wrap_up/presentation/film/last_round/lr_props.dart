import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'lr_random.dart';
import 'lr_text.dart';
import 'lr_tokens.dart';
import 'lr_type.dart';

/// Where the film's photos come from, decoded at two sizes.
abstract interface class LrPhotoSource {
  /// Small: contact sheets, the wall, the Finale's balloon.
  ui.Image? thumb(String id);

  /// Large: zooms and every print a moment shows.
  ui.Image? large(String id);
}

/// The film's paper and props (#476), ported from `last-round.jsx`
/// (`Print`, `FlashPop`, `MarkerCircle`, `Ring`, `TornTag`, `Slip`,
/// `Board`, `Pint`, `BalloonSticker`, `Splash`), in 1080 × 1920 frame
/// units. Angles are degrees, as in the prototype.
abstract final class LrProps {
  static double rad(double degrees) => degrees * math.pi / 180;

  /// A CSS box shadow `0 [dy] [blur] colour` under [rrect].
  static void boxShadow(
    Canvas canvas,
    RRect rrect, {
    required double dy,
    required double blur,
    required Color colour,
  }) {
    if (colour.a <= 0) return;
    canvas.drawRRect(
      rrect.shift(Offset(0, dy)),
      Paint()
        ..color = colour
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2),
    );
  }

  /// [image] cropped to fill [dst] (`background-size: cover`), scaled by
  /// 1 + [kb] about its centre (Ken Burns), with CSS `brightness(bright)`
  /// (and `contrast(0.9)` past 1.2) and an optional [blur]. Without an
  /// image, a warm dim placeholder.
  static void photo(
    Canvas canvas,
    ui.Image? image,
    Rect dst, {
    double kb = 0,
    double bright = 1,
    double blur = 0,
  }) {
    canvas
      ..save()
      ..clipRect(dst);
    final filter = bright == 1 ? null : ColorFilter.matrix(_grade(bright));
    if (image == null) {
      canvas.drawRect(
        dst,
        Paint()
          ..colorFilter = filter
          ..shader = ui.Gradient.radial(
            dst.center,
            dst.longestSide * .7,
            const [Color(0xFF6A3A1E), Color(0xFF2A140A)],
          ),
      );
      canvas.restore();
      return;
    }
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    final aspect = dst.width / dst.height;
    final src = iw / ih > aspect
        ? Rect.fromLTWH((iw - ih * aspect) / 2, 0, ih * aspect, ih)
        : Rect.fromLTWH(0, (ih - iw / aspect) / 2, iw, iw / aspect);
    final to = Rect.fromCenter(
      center: dst.center,
      width: dst.width * (1 + kb),
      height: dst.height * (1 + kb),
    );
    canvas
      ..drawImageRect(
        image,
        src,
        to,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = filter
          ..imageFilter = blur > 0
              ? ui.ImageFilter.blur(
                  sigmaX: blur / 2,
                  sigmaY: blur / 2,
                  tileMode: TileMode.clamp,
                )
              : null,
      )
      ..restore();
  }

  /// `brightness(b) contrast(b > 1.2 ? 0.9 : 1)` as one colour matrix.
  static List<double> _grade(double b) {
    final c = b > 1.2 ? 0.9 : 1.0;
    final o = 255 * (0.5 - 0.5 * c);
    return [
      b * c, 0, 0, 0, o, //
      0, b * c, 0, 0, o,
      0, 0, b * c, 0, o,
      0, 0, 0, 1, 0,
    ];
  }

  /// An instant print (`Print`): the outer box [rect], turned [rot]°
  /// and scaled by [scale] about its centre. Paper inset 5 % of the width
  /// at the top and sides, 15 % at the bottom (its caption strip, where
  /// [label] shows in marker). [lift] 0–1 raises its shadow; [flash] 0–1
  /// overexposes it like a camera flash. A long label shrinks, then takes
  /// two lines: never cut.
  static void print(
    Canvas canvas,
    LrText text, {
    required Rect rect,
    ui.Image? image,
    double rot = 0,
    double scale = 1,
    double flash = 0,
    double lift = 0,
    String? label,
    double? labelSize,
    Color labelColour = LrColors.ink,
    double labelOpacity = 1,
    double kb = 0,
    double bright = 1,
    double opacity = 1,
    double? tape,
  }) {
    if (opacity <= 0 || scale <= 0) return;
    final w = rect.width, h = rect.height;
    final pad = math.max(4.0, w * .05), bot = math.max(10.0, w * .15);
    canvas
      ..save()
      ..translate(rect.center.dx, rect.center.dy)
      ..scale(scale)
      ..rotate(rad(rot));
    final box = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    if (opacity < 1) {
      canvas.saveLayer(
        box.inflate(60),
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity.clamp(0.0, 1.0)),
      );
    }
    final card = RRect.fromRectAndRadius(box, Radius.zero);
    boxShadow(
      canvas,
      card,
      dy: 3 + 18 * lift,
      blur: 8 + 30 * lift,
      colour: Color.fromRGBO(0, 0, 0, .5 + .15 * lift),
    );
    boxShadow(
      canvas,
      card,
      dy: 1,
      blur: 2,
      colour: const Color.fromRGBO(0, 0, 0, .4),
    );
    canvas.drawRect(
      box,
      Paint()
        ..shader = ui.Gradient.linear(
          box.topLeft,
          box.bottomRight.translate(-w * .8, 0),
          const [LrColors.print, LrColors.printShade],
        ),
    );
    final photoRect = Rect.fromLTRB(
      box.left + pad,
      box.top + pad,
      box.right - pad,
      box.bottom - bot,
    );
    photo(canvas, image, photoRect, kb: kb, bright: bright * (1 + .55 * flash));
    if (flash > .02) {
      final c = Offset(
        photoRect.left + photoRect.width * .68,
        photoRect.top + photoRect.height * .26,
      );
      final r = math.sqrt(
        math.pow(photoRect.width * .68, 2) +
            math.pow(photoRect.height * .74, 2),
      );
      canvas
        ..save()
        ..clipRect(photoRect)
        ..drawRect(
          photoRect,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = ui.Gradient.radial(
              c,
              r,
              [
                Color.fromRGBO(255, 255, 250, .95 * .8 * flash.clamp(0, 1)),
                const Color.fromRGBO(255, 250, 235, 0),
              ],
              const [0, .62],
            ),
        )
        ..restore();
    }
    if (label != null && label.isNotEmpty && labelOpacity > 0) {
      final strip = Rect.fromLTRB(
        box.left + pad,
        box.bottom - bot,
        box.right - pad,
        box.bottom,
      );
      final p = fitLabel(
        text,
        label,
        labelSize ?? bot * .5,
        strip.width,
        strip.height,
        labelColour,
      );
      LrText.draw(
        canvas,
        p,
        strip.center,
        anchor: const Offset(.5, .5),
        opacity: labelOpacity,
      );
    }
    if (tape != null && tape != 0) {
      tapeStrip(
        canvas,
        Rect.fromLTWH(-w * .2, box.top - w * .05, w * .4, w * .1),
        rot: tape,
      );
    }
    if (opacity < 1) canvas.restore();
    canvas.restore();
  }

  /// [label] in marker at [size] on one line when it fits [width]; else
  /// smaller (to 45 %), then on two lines within [height]. Never cut.
  static TextPainter fitLabel(
    LrText text,
    String label,
    double size,
    double width,
    double height,
    Color colour,
  ) {
    final one = text.layout(label, LrType.hand(size, color: colour));
    if (one.width <= width) return one;
    final shrunk = size * width / one.width;
    if (shrunk >= size * .45) {
      return text.layout(label, LrType.hand(shrunk, color: colour));
    }
    var s = size * .45;
    for (var k = 0; k < 12; k++) {
      final two = text.layout(
        label,
        LrType.hand(s, color: colour, height: 1.05),
        maxWidth: width,
        align: TextAlign.center,
      );
      if (two.computeLineMetrics().length <= 2 && two.height <= height * 1.1) {
        return two;
      }
      s *= .9;
    }
    return text.layout(
      label,
      LrType.hand(s, color: colour, height: 1.05),
      maxWidth: width,
      align: TextAlign.center,
    );
  }

  /// A strip of tape over [rect] (in the current frame), turned [rot]°.
  static void tapeStrip(
    Canvas canvas,
    Rect rect, {
    double rot = 0,
    Color colour = LrColors.tape,
  }) {
    canvas
      ..save()
      ..translate(rect.center.dx, rect.center.dy)
      ..rotate(rad(rot));
    final r = Rect.fromCenter(
      center: Offset.zero,
      width: rect.width,
      height: rect.height,
    );
    boxShadow(
      canvas,
      RRect.fromRectAndRadius(r, Radius.zero),
      dy: 1,
      blur: 2,
      colour: const Color(0x33000000),
    );
    canvas
      ..drawRect(r, Paint()..color = colour)
      ..restore();
  }

  /// The camera-flash pop (`FlashPop`) at [centre], [size] across, amount
  /// [a]: a hot white core, a warm falloff and three streaks, screened.
  static void flashPop(Canvas canvas, Offset centre, double size, double a) {
    if (a <= .01) return;
    final alpha = math.min(1.0, a);
    final r = size / 2 * math.sqrt2;
    final screen = Paint()..blendMode = BlendMode.screen;
    canvas
      ..save()
      ..clipRect(Rect.fromCenter(center: centre, width: size, height: size))
      ..drawCircle(
        centre,
        size / 2,
        screen
          ..shader = ui.Gradient.radial(
            centre,
            r,
            [
              Color.fromRGBO(255, 255, 255, alpha),
              Color.fromRGBO(255, 246, 228, .9 * alpha),
              Color.fromRGBO(255, 214, 160, .35 * alpha),
              const Color.fromRGBO(255, 180, 100, 0),
            ],
            const [0, .09, .28, .64],
          ),
      )
      ..restore();
    for (final deg in const [15.0, 75.0, 135.0]) {
      canvas
        ..save()
        ..translate(centre.dx, centre.dy)
        ..rotate(rad(deg))
        ..drawRect(
          Rect.fromLTWH(-size / 2, -2, size, 4),
          Paint()
            ..blendMode = BlendMode.screen
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .5)
            ..shader = ui.Gradient.linear(
              Offset(-size / 2, 0),
              Offset(size / 2, 0),
              [
                const Color(0x00FFFFFF),
                Color.fromRGBO(255, 255, 255, alpha),
                const Color(0x00FFFFFF),
              ],
              const [0, .5, 1],
            ),
        )
        ..restore();
    }
  }

  /// The hand-drawn ellipse (`MarkerCircle`) in [rect], turned −8°,
  /// drawn to [p] (it closes at p ≈ 0.93 and overlaps 8 %, as
  /// `strokeDasharray 1.08`). [neon]: a glowing tube with a pale core.
  static void markerCircle(
    Canvas canvas,
    Rect rect,
    double p, {
    Color colour = LrColors.red,
    double stroke = 5,
    double opacity = 1,
    bool neon = false,
  }) {
    if (p <= 0 || opacity <= 0) return;
    final path = Path();
    const steps = 72;
    final shown = math.min(1.0, 1.08 * p);
    final rx = rect.width / 2, ry = rect.height / 2;
    for (var i = 0; i <= steps; i++) {
      final a = 2 * math.pi * i / steps * shown;
      final pt = Offset(rx * math.cos(a), ry * math.sin(a));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    if (shown >= 1) path.close();
    canvas
      ..save()
      ..translate(rect.center.dx, rect.center.dy)
      ..rotate(rad(-8));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    if (neon) {
      for (final sigma in const [9.0, 3.0]) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..color = colour.withValues(alpha: opacity)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
        );
      }
    }
    canvas.drawPath(path, paint..color = colour.withValues(alpha: opacity));
    if (neon) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke * .35
          ..color = LrColors.neonCore.withValues(alpha: opacity),
      );
    }
    canvas.restore();
  }

  /// [path] drawn up to [progress] of its length.
  static void drawPartial(
    Canvas canvas,
    Path path,
    double progress,
    Paint paint,
  ) {
    if (progress <= 0) return;
    if (progress >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold(0.0, (n, m) => n + m.length);
    var left = total * progress;
    for (final m in metrics) {
      if (left <= 0) break;
      canvas.drawPath(m.extractPath(0, math.min(left, m.length)), paint);
      left -= m.length;
    }
  }

  /// A ring stain (`Ring`) [d] across at [centre], opacity [o].
  static void ring(Canvas canvas, Offset centre, double d, {double o = .45}) {
    final bw = d * .045;
    canvas
      ..drawCircle(
        centre,
        d / 2 - bw / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = bw
          ..color = Color.fromRGBO(40, 14, 3, o)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .6),
      )
      ..drawCircle(
        centre,
        d / 2 - bw - d * .02,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = d * .04
          ..color = Color.fromRGBO(40, 14, 3, o * .25)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, d * .02),
      );
  }

  /// A thermal-paper slip (`Slip`) with [lines] in mono, its top-left at
  /// [at], turned [rot]°.
  static void slip(
    Canvas canvas,
    LrText text,
    String lines,
    Offset at, {
    double size = 36,
    double rot = 0,
    double opacity = 1,
  }) {
    if (opacity <= 0) return;
    final p = text.layout(
      lines,
      LrType.mono(size, color: LrColors.ink, letterSpacing: 2),
    );
    final box = Rect.fromLTWH(0, 0, p.width + 44, p.height + 24);
    canvas
      ..save()
      ..translate(at.dx + box.width / 2, at.dy + box.height / 2)
      ..rotate(rad(rot))
      ..translate(-box.width / 2, -box.height / 2);
    if (opacity < 1) {
      canvas.saveLayer(
        box.inflate(30),
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    }
    boxShadow(
      canvas,
      RRect.fromRectAndRadius(box, Radius.zero),
      dy: 6,
      blur: 14,
      colour: const Color.fromRGBO(0, 0, 0, .5),
    );
    canvas.drawRect(box, Paint()..color = LrColors.receipt);
    p.paint(canvas, const Offset(22, 12));
    if (opacity < 1) canvas.restore();
    canvas.restore();
  }

  /// A torn receipt tag (`TornTag`): [lines] in mono on paper [width]
  /// wide at [at], a 16 × 12 zig-zag along its bottom.
  static Rect tornTag(
    Canvas canvas,
    LrText text,
    String lines,
    Offset at, {
    required double width,
    double size = 36,
  }) {
    final p = text.layout(
      lines,
      LrType.mono(size, color: LrColors.ink, letterSpacing: 2),
      maxWidth: width - 64,
    );
    final h = 30 + p.height + 16;
    final path = Path()
      ..moveTo(at.dx, at.dy)
      ..lineTo(at.dx + width, at.dy)
      ..lineTo(at.dx + width, at.dy + h);
    for (var x = at.dx + width; x > at.dx; x -= 16) {
      path
        ..lineTo(x - 8, at.dy + h + 12)
        ..lineTo(math.max(at.dx, x - 16), at.dy + h);
    }
    path.close();
    canvas
      ..drawPath(
        path.shift(const Offset(0, 8)),
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, .5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawPath(path, Paint()..color = LrColors.receipt);
    p.paint(canvas, at.translate(32, 30));
    return Rect.fromLTWH(at.dx, at.dy, width, h + 12);
  }

  /// A chalkboard (`Board`) at [rect]: a 20 px wooden frame, the board
  /// with two soft smudges and old wipes, an inner shadow.
  static void board(Canvas canvas, Rect rect) {
    final outer = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    boxShadow(
      canvas,
      outer,
      dy: 18,
      blur: 40,
      colour: const Color.fromRGBO(0, 0, 0, .6),
    );
    canvas.drawRRect(
      outer,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.bottomRight,
          const [LrColors.frame, LrColors.frameDark],
        ),
    );
    canvas.drawRRect(
      outer.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color.fromRGBO(255, 210, 150, .12),
    );
    final b = rect.deflate(20);
    canvas
      ..save()
      ..clipRect(b)
      ..drawRect(b, Paint()..color = LrColors.slate);
    for (final (cx, cy, a, stop) in const [
      (.3, .28, .08, .6),
      (.72, .78, .05, .55),
    ]) {
      final c = Offset(b.left + b.width * cx, b.top + b.height * cy);
      final rx = b.width * math.max(cx, 1 - cx) * math.sqrt2;
      final ry = b.height * math.max(cy, 1 - cy) * math.sqrt2;
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..scale(1, ry / rx)
        ..drawCircle(
          Offset.zero,
          rx,
          Paint()
            ..shader = ui.Gradient.radial(
              Offset.zero,
              rx,
              [Color.fromRGBO(255, 255, 255, a), const Color(0x00FFFFFF)],
              [0, stop],
            ),
        )
        ..restore();
    }
    // Old wipes at 168°.
    canvas
      ..save()
      ..translate(b.center.dx, b.center.dy)
      ..rotate(rad(168 - 90));
    final span = b.longestSide * 1.5;
    final wipe = Paint()..color = const Color.fromRGBO(255, 255, 255, .022);
    for (var x = -span; x < span; x += 96) {
      canvas.drawRect(Rect.fromLTWH(x, -span, 42, 2 * span), wipe);
    }
    canvas.restore();
    // Inner shadow 40 px.
    final inner = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(b.inflate(60))
      ..addRect(b);
    canvas
      ..drawPath(
        inner,
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, .7)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
      )
      ..restore();
  }

  /// A pint (`Pint`): the glass [rect] tapering to 74 % at the foot,
  /// beer to [fill], foam on top, turned [rot]° about its bottom centre.
  static void pint(
    Canvas canvas,
    Rect rect, {
    double rot = 0,
    double fill = 1,
    double opacity = 1,
  }) {
    final w = rect.width, h = rect.height;
    canvas
      ..save()
      ..translate(rect.bottomCenter.dx, rect.bottomCenter.dy)
      ..rotate(rad(rot))
      ..translate(-w / 2, -h);
    if (opacity < 1) {
      canvas.saveLayer(
        Rect.fromLTWH(-20, -20, w + 40, h + 40),
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    }
    final glass = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w * .87, h)
      ..lineTo(w * .13, h)
      ..close();
    final bh = fill * h * .94;
    final foam = math.min(h * .12, bh * .35);
    canvas
      ..save()
      ..clipPath(glass)
      ..drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(w, 0),
            const [
              Color.fromRGBO(255, 235, 210, .24),
              Color.fromRGBO(255, 235, 210, .05),
              Color.fromRGBO(255, 235, 210, .16),
            ],
            const [0, .4, 1],
          ),
      )
      ..drawRect(
        Rect.fromLTWH(0, h - bh, w, bh),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, h - bh),
            Offset(0, h),
            const [LrColors.beer, LrColors.beerDeep],
          ),
      )
      ..drawRect(
        Rect.fromLTWH(0, h - bh, w, foam),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, h - bh),
            Offset(0, h - bh + foam),
            const [LrColors.foam, LrColors.foamShade],
          ),
      )
      ..drawRect(
        Rect.fromLTWH(w * .18, h * .04, w * .07, h * .88),
        Paint()..color = const Color.fromRGBO(255, 255, 255, .28),
      )
      ..restore()
      ..drawPath(
        Path()
          ..moveTo(1, 1)
          ..lineTo(w - 1, 1)
          ..lineTo(w * .87, h - 1)
          ..lineTo(w * .13, h - 1)
          ..close(),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = math.max(1.5, w / 60)
          ..color = const Color.fromRGBO(255, 240, 220, .7),
      );
    if (opacity < 1) canvas.restore();
    canvas.restore();
  }

  /// The balloon sticker (`BalloonSticker`): a cream disc [d] across at
  /// [centre] with the red line-art balloon ([balloon]: the envelope, two
  /// gores, the neck, the ropes and the basket in the 200 × 300 viewBox).
  static void balloonSticker(
    Canvas canvas,
    Offset centre,
    double d,
    Path balloon,
  ) {
    canvas
      ..drawCircle(
        centre.translate(0, 6),
        d / 2,
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, .45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      )
      ..drawCircle(
        centre,
        d / 2,
        Paint()
          ..shader = ui.Gradient.radial(
            centre.translate(-d * .1, -d * .15),
            d * .7,
            const [Color(0xFFF6EEDC), Color(0xFFE4D5B6)],
          ),
      )
      ..drawCircle(
        centre,
        d / 2 - 1.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color.fromRGBO(214, 38, 43, .25),
      );
    final s = d * .48 / 200;
    canvas
      ..save()
      ..translate(centre.dx - 100 * s, centre.dy - 150 * s)
      ..scale(s)
      ..drawPath(
        balloon,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = LrColors.red,
      )
      ..restore();
  }

  /// A foam splash (`Splash`) [t] s after the clink, from [origin]:
  /// [count] seeded drops thrown up and falling, gone by 2.6 s.
  static void splash(
    Canvas canvas,
    double t,
    int seed, {
    int count = 60,
    Offset origin = const Offset(540, 1400),
  }) {
    if (t < 0) return;
    final o = 1 - ((t - 1.4) / 1.2).clamp(0.0, 1.0);
    if (o <= 0) return;
    final d = (1 - math.exp(-2.6 * t)) / 2.6;
    for (var k = 0; k < count; k++) {
      final r = LrRandom(seed * 1000 + k);
      final a = -math.pi / 2 + (r.next() - .5) * 2.6;
      final sp = 500 + r.next() * 1100;
      final x = origin.dx + math.cos(a) * sp * d;
      final y = origin.dy + math.sin(a) * sp * d + 900 * t * t;
      final s = 8 + r.next() * 14;
      final colour = r.next() > .45
          ? const Color(0xFFFFF6E2)
          : const Color(0xFFF7A526);
      final drop = Rect.fromLTWH(x, y, s, s * 1.2);
      canvas
        ..drawOval(
          drop.inflate(4),
          Paint()
            ..color = Color.fromRGBO(255, 220, 160, .6 * o * .95)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        )
        ..drawOval(drop, Paint()..color = colour.withValues(alpha: o * .95));
    }
  }
}
