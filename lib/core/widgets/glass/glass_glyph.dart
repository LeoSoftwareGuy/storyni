import 'package:flutter/widgets.dart';

/// The glass controls' own icons, drawn from the design's 24 × 24 paths.
enum GlassGlyphShape { back, more, close, camera, note, play, replay }

/// One [GlassGlyphShape] in the ambient [IconTheme]'s colour and size, so
/// it dims and recolours like an [Icon].
class GlassGlyph extends StatelessWidget {
  const GlassGlyph(this.shape, {super.key});

  final GlassGlyphShape shape;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return CustomPaint(
      size: Size.square(theme.size!),
      painter: _GlyphPainter(shape, theme.color!),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.shape, this.color);

  final GlassGlyphShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = switch (shape) {
        GlassGlyphShape.camera || GlassGlyphShape.note => 1.9,
        GlassGlyphShape.replay => 2.4,
        _ => 2,
      }
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (shape) {
      case GlassGlyphShape.back:
        // One path, so the strokes don't add up where they meet.
        canvas.drawPath(
          Path()
            ..moveTo(19, 12)
            ..lineTo(5.5, 12)
            ..moveTo(11, 6)
            ..lineTo(5, 12)
            ..lineTo(11, 18),
          stroke,
        );
      case GlassGlyphShape.more:
        final dot = Paint()..color = color;
        for (final x in const [5.5, 12.0, 18.5]) {
          canvas.drawCircle(Offset(x, 12), 1.7, dot);
        }
      case GlassGlyphShape.close:
        canvas.drawPath(
          Path()
            ..moveTo(6.5, 6.5)
            ..lineTo(17.5, 17.5)
            ..moveTo(17.5, 6.5)
            ..lineTo(6.5, 17.5),
          stroke,
        );
      case GlassGlyphShape.camera:
        canvas.drawPath(
          Path()
            ..addPolygon(const [
              Offset(4, 8),
              Offset(7, 8),
              Offset(9, 5),
              Offset(15, 5),
              Offset(17, 8),
              Offset(20, 8),
              Offset(20, 19),
              Offset(4, 19),
            ], true)
            ..addOval(
              Rect.fromCircle(center: const Offset(12, 13), radius: 3.6),
            ),
          stroke,
        );
      case GlassGlyphShape.note:
        canvas.drawPath(
          Path()
            ..moveTo(4, 6)
            ..lineTo(15, 6)
            ..moveTo(4, 11)
            ..lineTo(13, 11)
            ..moveTo(4, 16)
            ..lineTo(9, 16)
            ..addPolygon(const [
              Offset(14, 19),
              Offset(15, 16),
              Offset(20, 11),
              Offset(22, 13),
              Offset(17, 18),
            ], true),
          stroke,
        );
      case GlassGlyphShape.play:
        canvas.drawPath(
          Path()..addPolygon(const [
            Offset(7, 4.5),
            Offset(20, 12),
            Offset(7, 19.5),
          ], true),
          Paint()..color = color,
        );
      case GlassGlyphShape.replay:
        canvas.drawPath(
          Path()
            ..moveTo(4, 12)
            ..arcToPoint(
              const Offset(6.4, 6.3),
              radius: const Radius.circular(8),
              largeArc: true,
              clockwise: false,
            )
            ..lineTo(4, 8.6)
            ..moveTo(4, 3.8)
            ..lineTo(4, 8.6)
            ..lineTo(8.8, 8.6),
          stroke,
        );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.shape != shape || old.color != color;
}
