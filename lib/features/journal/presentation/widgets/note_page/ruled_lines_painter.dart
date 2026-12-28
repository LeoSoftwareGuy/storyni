import 'package:flutter/rendering.dart';

/// Notebook rules: a 1px line at the bottom of every [lineHeight] band.
/// Painted *inside* a scroll view, under the text, so the rules scroll
/// with the content and stay on the text's line grid.
class RuledLinesPainter extends CustomPainter {
  const RuledLinesPainter({
    required this.lineHeight,
    required this.color,
    this.lift = 0,
    this.bleed = 0,
  });

  final double lineHeight;
  final Color color;

  /// How much higher than a band's bottom its rule is, up to the text's
  /// baseline. With a lift there's a rule above the first band too.
  final double lift;

  /// How far the rules run past the canvas on both sides.
  final double bleed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final first = lift > 0 ? 0.0 : lineHeight;
    for (var y = first; y <= size.height + .5; y += lineHeight) {
      canvas.drawLine(
        Offset(-bleed, y - lift - .5),
        Offset(size.width + bleed, y - lift - .5),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(RuledLinesPainter oldDelegate) =>
      oldDelegate.lineHeight != lineHeight ||
      oldDelegate.color != color ||
      oldDelegate.lift != lift ||
      oldDelegate.bleed != bleed;
}
