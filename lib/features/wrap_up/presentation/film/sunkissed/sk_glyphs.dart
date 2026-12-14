import 'dart:math' as math;
import 'dart:ui' as ui;

import 'sk_math.dart';

/// The small hand-made marks of Sunkissed's scenes (#551, the engine's
/// `inkStamp`, `sunGlyph` and `puff`).
abstract final class SkGlyphs {
  /// The stamp's sans. The design uses DM Sans; the app bundles Open Sans.
  static const sans = 'OpenSans';

  /// A double-bordered ink stamp of [text] thumping onto the page: [p]
  /// 0…1 (scale 1.7→1 over the first 35 %, then a squash of 1.12 across
  /// and 1/1.12 down), the ink broken up with seeded speckle.
  static void inkStamp(
    ui.Canvas canvas,
    String text,
    double x,
    double y,
    double size,
    double p,
    double rot,
    ui.Color color,
  ) {
    if (p <= 0) return;
    final k = SkEase.out(skSeg(p, 0, 0.35));
    final sq = p < 0.35
        ? 1.0
        : 1 + math.sin(skSeg(p, 0.35, 0.7) * math.pi) * 0.12;
    final sc = skLerp(1.7, 1, k);
    final ink = color.withValues(alpha: skSat(p * 4) * 0.88);
    final builder =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              fontFamily: sans,
              fontSize: size,
              fontWeight: ui.FontWeight.w700,
            ),
          )
          ..pushStyle(
            ui.TextStyle(
              color: ink,
              fontFamily: sans,
              fontSize: size,
              fontWeight: ui.FontWeight.w700,
            ),
          )
          ..addText(text);
    final para = builder.build()
      ..layout(const ui.ParagraphConstraints(width: 4000));
    final w = para.longestLine;
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(rot);
    canvas.scale(sc * sq, sc / sq);
    canvas.saveLayer(
      ui.Rect.fromLTWH(-w / 2 - 24, -size * 1.4, w + 48, size * 2.6),
      ui.Paint(),
    );
    final stroke = ui.Paint()
      ..color = ink
      ..style = ui.PaintingStyle.stroke;
    canvas.drawRect(
      ui.Rect.fromLTWH(-w / 2 - 12, -size * 0.95, w + 24, size * 1.55),
      stroke..strokeWidth = 2.4,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(-w / 2 - 8, -size * 0.8, w + 16, size * 1.25),
      stroke..strokeWidth = 1,
    );
    canvas.drawParagraph(
      para,
      ui.Offset(-w / 2, size * 0.32 - para.alphabeticBaseline),
    );
    // Ink texture: seeded specks punched out of the stamp.
    final hole = ui.Paint()
      ..blendMode = ui.BlendMode.dstOut
      ..color = const ui.Color.fromRGBO(0, 0, 0, 0.5);
    for (var i = 0; i < 70; i++) {
      canvas.drawCircle(
        ui.Offset(
          (skH2(i, 3) - 0.5) * (w + 24),
          (skH2(i, 4) - 0.5) * size * 1.6,
        ),
        0.6 + skH2(i, 5) * 1.6,
        hole,
      );
    }
    canvas.restore();
    canvas.restore();
  }

  /// A sun tick (a sun with a check across it) thumping in: [p] 0…1
  /// (scale 1.8→1 over the first 40 %, then a 1.14 squash).
  static void sunGlyph(
    ui.Canvas canvas,
    double x,
    double y,
    double r,
    double p,
    ui.Color color,
  ) {
    if (p <= 0) return;
    final k = p < 0.4 ? SkEase.out(p / 0.4) : 1.0;
    final sq = p < 0.4
        ? 1.0
        : 1 + math.sin(skSeg(p, 0.4, 0.75) * math.pi) * 0.14;
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(skLerp(1.8, 1, k) * sq, skLerp(1.8, 1, k) / sq);
    final layerRect = ui.Rect.fromLTWH(-r * 2, -r * 2, r * 4, r * 4);
    canvas.saveLayer(
      layerRect,
      ui.Paint()..color = ui.Color.fromRGBO(0, 0, 0, skSat(p * 4) * 0.92),
    );
    final paint = ui.Paint()
      ..color = color
      ..style = ui.PaintingStyle.fill;
    canvas.drawCircle(ui.Offset.zero, r * 0.45, paint);
    paint
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = ui.StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(
        ui.Offset(math.cos(a) * r * 0.65, math.sin(a) * r * 0.65),
        ui.Offset(math.cos(a) * r, math.sin(a) * r),
        paint,
      );
    }
    canvas.drawPath(
      ui.Path()
        ..moveTo(-r * 0.2, 0)
        ..lineTo(-r * 0.04, r * 0.16)
        ..lineTo(r * 0.24, -r * 0.18),
      ui.Paint()
        ..color = const ui.Color(0xFFFFFAF0)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.restore();
    canvas.restore();
  }

  /// Ten grains of dust fanning out of a tick: [p] 0…1.
  static void puff(ui.Canvas canvas, double x, double y, double p, int seed) {
    if (p <= 0 || p >= 1) return;
    final paint = ui.Paint()..color = const ui.Color(0xFFC8AA82);
    for (var i = 0; i < 10; i++) {
      final a = skH2(i, seed) * 6.283;
      final d = SkEase.out(p) * (14 + skH2(i, seed + 1) * 18);
      paint.color = ui.Color.fromRGBO(200, 170, 130, (1 - p) * 0.5);
      canvas.drawCircle(
        ui.Offset(x + math.cos(a) * d, y + math.sin(a) * d * 0.6),
        1.5 + (1 - p) * 2,
        paint,
      );
    }
  }
}
