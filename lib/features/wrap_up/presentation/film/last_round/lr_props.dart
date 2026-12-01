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

/// The film's paper and props (#476), drawn in 1080 × 1920 frame units.
abstract final class LrProps {
  /// [image] cropped to fill [dst] (BoxFit.cover); without one a warm,
  /// dim placeholder.
  static void photo(Canvas canvas, ui.Image? image, Rect dst) {
    if (image == null) {
      canvas.drawRect(
        dst,
        Paint()
          ..shader = ui.Gradient.radial(
            dst.center,
            dst.longestSide * .7,
            const [Color(0xFF6A3A1E), Color(0xFF2A140A)],
          ),
      );
      return;
    }
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    final aspect = dst.width / dst.height;
    final src = iw / ih > aspect
        ? Rect.fromLTWH((iw - ih * aspect) / 2, 0, ih * aspect, ih)
        : Rect.fromLTWH(0, (ih - iw / aspect) / 2, iw, iw / aspect);
    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// A soft drop shadow under [rrect].
  static void shadow(Canvas canvas, RRect rrect, {double blur = 14}) {
    canvas.drawRRect(
      rrect.shift(const Offset(6, 12)),
      Paint()
        ..color = const Color(0x8C000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
    );
  }

  /// A print: white border, a square photo, a deeper bottom margin with
  /// [label] in marker (a caption or a time), at [centre], [width] wide,
  /// turned [angle] radians. A long label wraps and the margin grows: the
  /// user's words are never cut.
  static void polaroid(
    Canvas canvas,
    LrText text, {
    required Offset centre,
    required double width,
    double angle = 0,
    ui.Image? image,
    String? label,
    double opacity = 1,
    bool shadowed = true,
    double photoAspect = 1,
    double marginRatio = .2,
  }) {
    if (opacity <= 0) return;
    final side = width * .06;
    final photoSide = width - 2 * side;
    final photoHeight = photoSide * photoAspect;
    final style = LrType.chalk(width * .085, color: LrColors.ink);
    var margin = width * marginRatio;
    TextPainter? painter;
    if (label != null && label.isNotEmpty) {
      painter = text.layout(
        label,
        _fitStyle(text, label, style, photoSide),
        maxWidth: photoSide,
        align: TextAlign.center,
      );
      margin = math.max(margin, painter.height + side * 1.6);
    }
    final height = side + photoHeight + margin;
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: width,
      height: height,
    );
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..rotate(angle);
    if (opacity < 1) {
      canvas.saveLayer(
        rect.inflate(40),
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    }
    final card = RRect.fromRectAndRadius(rect, Radius.circular(width * .008));
    if (shadowed) shadow(canvas, card, blur: width * .03);
    canvas.drawRRect(card, Paint()..color = LrColors.print);
    final photoRect = Rect.fromLTWH(
      rect.left + side,
      rect.top + side,
      photoSide,
      photoHeight,
    );
    photo(canvas, image, photoRect);
    // The photo's paper edge and a faint sheen.
    canvas.drawRect(
      photoRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0x33000000),
    );
    if (painter != null) {
      LrText.draw(
        canvas,
        painter,
        Offset(0, photoRect.bottom + margin / 2),
        anchor: const Offset(.5, .5),
      );
    }
    if (opacity < 1) canvas.restore();
    canvas.restore();
  }

  /// [base] shrunk (to 60 %) until [label] fits [width] on two lines.
  static TextStyle _fitStyle(
    LrText text,
    String label,
    TextStyle base,
    double width,
  ) {
    var style = base;
    for (var k = 0; k < 4; k++) {
      final p = text.layout(
        label,
        style,
        maxWidth: width,
        align: TextAlign.center,
      );
      if (p.computeLineMetrics().length <= 2) return style;
      style = style.copyWith(fontSize: base.fontSize! * (0.9 - 0.1 * k));
    }
    return style;
  }

  /// A strip of masking tape over [rect], turned [angle].
  static void tape(Canvas canvas, Rect rect, {double angle = 0}) {
    canvas
      ..save()
      ..translate(rect.center.dx, rect.center.dy)
      ..rotate(angle)
      ..drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: rect.width,
          height: rect.height,
        ),
        Paint()..color = LrColors.tape.withValues(alpha: .82),
      )
      ..restore();
  }

  /// A chalkboard in a wooden frame filling [rect].
  static void chalkboard(Canvas canvas, Rect rect, {double frame = 16}) {
    final outer = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    shadow(canvas, outer, blur: 18);
    canvas.drawRRect(
      outer,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.bottomRight,
          const [LrColors.frame, LrColors.frameDark],
        ),
    );
    final slate = rect.deflate(frame);
    canvas.drawRect(
      slate,
      Paint()
        ..shader = ui.Gradient.linear(
          slate.topLeft,
          slate.bottomRight,
          const [LrColors.slateLight, LrColors.slate, Color(0xFF242421)],
          const [0, .5, 1],
        ),
    );
    // Old chalk wiped across the slate.
    canvas
      ..save()
      ..clipRect(slate);
    final wipe = Paint()
      ..color = const Color(0x0FFFFFFF)
      ..strokeWidth = 34
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    for (var y = slate.top - slate.width; y < slate.bottom; y += 120) {
      canvas.drawLine(
        Offset(slate.left, y + slate.width * .35),
        Offset(slate.right, y),
        wipe,
      );
    }
    canvas.restore();
  }

  /// Receipt paper over [rect]: torn zigzag top and/or bottom.
  static void receipt(
    Canvas canvas,
    Rect rect, {
    bool zigTop = false,
    bool zigBottom = true,
    Color colour = LrColors.receipt,
  }) {
    const tooth = 9.0;
    final path = Path()..moveTo(rect.left, rect.top);
    if (zigTop) {
      for (var x = rect.left; x < rect.right; x += 2 * tooth) {
        path
          ..lineTo(x + tooth, rect.top + tooth)
          ..lineTo(math.min(x + 2 * tooth, rect.right), rect.top);
      }
    } else {
      path.lineTo(rect.right, rect.top);
    }
    path.lineTo(rect.right, rect.bottom);
    if (zigBottom) {
      for (var x = rect.right; x > rect.left; x -= 2 * tooth) {
        path
          ..lineTo(x - tooth, rect.bottom - tooth)
          ..lineTo(math.max(x - 2 * tooth, rect.left), rect.bottom);
      }
    } else {
      path.lineTo(rect.left, rect.bottom);
    }
    path.close();
    canvas
      ..drawPath(
        path.shift(const Offset(5, 10)),
        Paint()
          ..color = const Color(0x80000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      )
      ..drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(
            rect.topLeft,
            rect.bottomLeft,
            [colour, Color.lerp(colour, const Color(0xFFD8D2C4), .35)!],
          ),
      );
  }

  /// A dashed rule across [width] from [from].
  static void dashes(
    Canvas canvas,
    Offset from,
    double width, {
    Color colour = LrColors.inkSoft,
    double dash = 8,
    double gap = 6,
    double stroke = 2,
  }) {
    final paint = Paint()
      ..color = colour
      ..strokeWidth = stroke;
    for (var x = 0.0; x < width; x += dash + gap) {
      canvas.drawLine(
        from.translate(x, 0),
        from.translate(math.min(x + dash, width), 0),
        paint,
      );
    }
  }

  /// A square cardboard beer mat with a printed ring, at [centre], [size]
  /// wide, turned [angle].
  static void beerMat(
    Canvas canvas,
    Offset centre,
    double size, {
    double angle = 0,
  }) {
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..rotate(angle);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: size,
      height: size,
    );
    final mat = RRect.fromRectAndRadius(rect, Radius.circular(size * .1));
    shadow(canvas, mat, blur: 8);
    canvas
      ..drawRRect(mat, Paint()..color = LrColors.coaster)
      ..drawCircle(
        Offset.zero,
        size * .33,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size * .035
          ..color = LrColors.coasterRing,
      )
      ..restore();
  }

  /// A round coaster at [centre] (the date in Ignition, the stamp at the
  /// end).
  static void roundCoaster(
    Canvas canvas,
    Offset centre,
    double radius, {
    Color colour = const Color(0xFFD9B87E),
  }) {
    canvas
      ..drawCircle(
        centre.translate(5, 10),
        radius,
        Paint()
          ..color = const Color(0x8C000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      )
      ..drawCircle(
        centre,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(
            centre.translate(-radius * .3, -radius * .3),
            radius * 1.3,
            [Color.lerp(colour, const Color(0xFFFFFFFF), .2)!, colour],
          ),
      )
      ..drawCircle(
        centre,
        radius * .9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0x33000000),
      );
  }

  /// A hand-drawn marker ellipse around [rect], drawn up to [progress]
  /// (0–1), overshooting its start a little like a real stroke.
  static void markerCircle(
    Canvas canvas,
    Rect rect,
    double progress, {
    Color colour = LrColors.marker,
    double stroke = 6,
    double opacity = 1,
  }) {
    if (progress <= 0 || opacity <= 0) return;
    final path = Path();
    const steps = 48;
    for (var i = 0; i <= steps; i++) {
      // 1.12 turns, the radius wobbling so the end misses the start.
      final a = -math.pi * .6 + 2 * math.pi * 1.12 * i / steps;
      final wobble = 1 + .05 * math.sin(i * .7) + .03 * i / steps;
      final p = Offset(
        rect.center.dx + rect.width / 2 * wobble * math.cos(a),
        rect.center.dy + rect.height / 2 * wobble * math.sin(a),
      );
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    drawPartial(
      canvas,
      path,
      progress,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = stroke
        ..color = colour.withValues(alpha: opacity),
    );
  }

  /// [path] drawn up to [progress] of its length.
  static void drawPartial(
    Canvas canvas,
    Path path,
    double progress,
    Paint paint,
  ) {
    if (progress >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold(0.0, (n, m) => n + m.length);
    var left = total * progress.clamp(0.0, 1.0);
    for (final m in metrics) {
      if (left <= 0) break;
      canvas.drawPath(m.extractPath(0, math.min(left, m.length)), paint);
      left -= m.length;
    }
  }

  /// A chalk tick in a [size] box at [topLeft], drawn up to [progress].
  static void tick(
    Canvas canvas,
    Offset topLeft,
    double size,
    double progress, {
    Color colour = LrColors.chalk,
  }) {
    final path = Path()
      ..moveTo(topLeft.dx, topLeft.dy + size * .55)
      ..lineTo(topLeft.dx + size * .35, topLeft.dy + size * .9)
      ..lineTo(topLeft.dx + size, topLeft.dy);
    drawPartial(
      canvas,
      path,
      progress,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = size * .1
        ..color = colour,
    );
  }

  /// A camera-flash glint: a 4-point star with a soft halo.
  static void glint(Canvas canvas, Offset centre, double size, double alpha) {
    if (alpha <= 0) return;
    final a = alpha.clamp(0.0, 1.0);
    canvas.drawCircle(
      centre,
      size * .5,
      Paint()
        ..shader = ui.Gradient.radial(centre, size * .5, [
          Color.fromRGBO(255, 246, 225, .55 * a),
          const Color.fromRGBO(255, 246, 225, 0),
        ]),
    );
    final ray = Paint()
      ..color = Color.fromRGBO(255, 250, 238, .8 * a)
      ..strokeWidth = size * .025
      ..strokeCap = StrokeCap.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * .01);
    for (var k = 0; k < 4; k++) {
      final angle = k * math.pi / 4 + .3;
      final r = k.isEven ? size : size * .6;
      final d = Offset(math.cos(angle), math.sin(angle)) * r;
      canvas.drawLine(centre - d, centre + d, ray);
    }
  }

  /// A five-point star outline (doodles) or filled (stickers).
  static Path star(Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r : r * .45;
      final p = c + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  /// A pint of beer in [rect] (the glass's bounding box upright), tilted
  /// [angle] about its bottom centre.
  static void pint(Canvas canvas, Rect rect, {double angle = 0}) {
    canvas
      ..save()
      ..translate(rect.bottomCenter.dx, rect.bottomCenter.dy)
      ..rotate(angle)
      ..translate(-rect.bottomCenter.dx, -rect.bottomCenter.dy);
    final inset = rect.width * .1;
    final glass = Path()
      ..moveTo(rect.left, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right - inset, rect.bottom)
      ..lineTo(rect.left + inset, rect.bottom)
      ..close();
    final foamLine = rect.top + rect.height * .1;
    canvas
      ..drawPath(
        glass.shift(const Offset(8, 14)),
        Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      )
      ..save()
      ..clipPath(glass)
      ..drawRect(
        Rect.fromLTRB(rect.left, foamLine, rect.right, rect.bottom),
        Paint()
          ..shader = ui.Gradient.linear(
            rect.topLeft,
            rect.topRight,
            const [LrColors.beerDeep, LrColors.beer, LrColors.beerDeep],
            const [0, .45, 1],
          ),
      )
      ..drawRect(
        Rect.fromLTRB(rect.left, rect.top, rect.right, foamLine + 6),
        Paint()..color = LrColors.foam,
      )
      ..drawLine(
        Offset(rect.left + rect.width * .22, foamLine + 20),
        Offset(rect.left + rect.width * .28, rect.bottom - 20),
        Paint()
          ..color = const Color(0x66FFFFFF)
          ..strokeWidth = rect.width * .06,
      )
      ..restore()
      ..drawPath(
        glass,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0x88FFF8EC),
      )
      ..restore();
  }

  /// A ballpoint pen from [from] (nib) to [to].
  static void pen(Canvas canvas, Offset from, Offset to) {
    final d = to - from;
    final angle = math.atan2(d.dy, d.dx);
    canvas
      ..save()
      ..translate(from.dx, from.dy)
      ..rotate(angle)
      ..drawRRect(
        RRect.fromLTRBR(30, -11, d.distance, 11, const Radius.circular(10)),
        Paint()..color = const Color(0xFFE9E6E0),
      )
      ..drawRect(
        Rect.fromLTRB(d.distance * .55, -11, d.distance * .62, 11),
        Paint()..color = LrColors.pen,
      )
      ..drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(32, -9)
          ..lineTo(32, 9)
          ..close(),
        Paint()..color = const Color(0xFF8C8880),
      )
      ..restore();
  }

  /// Confetti-like foam droplets for the clink, seeded.
  static void spray(
    Canvas canvas,
    Offset origin,
    double p, {
    int count = 46,
    int seed = 476,
  }) {
    if (p <= 0 || p >= 1) return;
    final r = LrRandom(seed);
    for (var k = 0; k < count; k++) {
      final angle = -math.pi / 2 + (r.next() - .5) * math.pi * 1.3;
      final speed = 260 + 420 * r.next();
      final size = 4 + 9 * r.next();
      final colour = r.next() < .6 ? LrColors.foam : LrColors.beer;
      final pos =
          origin +
          Offset(math.cos(angle), math.sin(angle)) * speed * p +
          Offset(0, 520 * p * p);
      canvas.drawCircle(
        pos,
        size * (1 - .4 * p),
        Paint()..color = colour.withValues(alpha: 1 - p),
      );
    }
  }
}
