import 'package:flutter/widgets.dart';

/// The glass controls' own icons, drawn from the design's 24 × 24 paths.
enum GlassGlyphShape { back, more, close }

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
      ..strokeWidth = 2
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
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.shape != shape || old.color != color;
}
