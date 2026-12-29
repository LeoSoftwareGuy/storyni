import 'package:flutter/widgets.dart';

/// The Director's line icons, from the design's 24 × 24 paths (#672).
enum DirectorIconShape { photos, shield, clapperboard, sent, notSent, chevron }

class DirectorIcon extends StatelessWidget {
  const DirectorIcon(
    this.shape, {
    required this.size,
    required this.color,
    super.key,
  });

  final DirectorIconShape shape;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _IconPainter(shape, color),
  );
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.shape, this.color);

  final DirectorIconShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    Paint stroke(double width, {bool round = false}) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = round ? StrokeCap.round : StrokeCap.butt;
    switch (shape) {
      case DirectorIconShape.photos:
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(3, 6, 13, 12),
              const Radius.circular(2.5),
            ),
            stroke(1.8),
          )
          ..drawPath(
            Path()
              ..moveTo(8, 3)
              ..lineTo(18.5, 3)
              ..arcToPoint(
                const Offset(21, 5.5),
                radius: const Radius.circular(2.5),
              )
              ..lineTo(21, 14)
              ..moveTo(3, 15)
              ..lineTo(6.5, 11.5)
              ..lineTo(10, 15)
              ..lineTo(12, 13)
              ..lineTo(16, 17),
            stroke(1.8),
          );
      case DirectorIconShape.shield:
        canvas
          ..drawPath(
            Path()
              ..moveTo(12, 3)
              ..lineTo(19.5, 6)
              ..lineTo(19.5, 11.5)
              ..cubicTo(19.5, 16.1, 16.3, 19.7, 12, 21)
              ..cubicTo(7.7, 19.7, 4.5, 16.1, 4.5, 11.5)
              ..lineTo(4.5, 6)
              ..close(),
            stroke(1.8),
          )
          ..drawPath(
            Path()
              ..moveTo(8.8, 12.2)
              ..lineTo(11, 14.4)
              ..lineTo(15.3, 9.8),
            stroke(1.8, round: true),
          );
      case DirectorIconShape.clapperboard:
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(3.5, 9.5, 17, 10.5),
              const Radius.circular(1.8),
            ),
            stroke(1.8),
          )
          ..drawPath(
            Path()..addPolygon(const [
              Offset(3.8, 9.3),
              Offset(19.4, 4.7),
              Offset(20.3, 7.8),
              Offset(4.7, 12.4),
            ], true),
            stroke(1.8),
          )
          ..drawPath(
            Path()
              ..moveTo(8.2, 7.9)
              ..relativeLineTo(1.9, 3)
              ..moveTo(12.6, 6.6)
              ..relativeLineTo(1.9, 3)
              ..moveTo(17, 5.3)
              ..relativeLineTo(1.6, 2.6),
            stroke(1.8, round: true),
          );
      case DirectorIconShape.sent:
        canvas
          ..drawCircle(const Offset(12, 12), 9, stroke(1.6))
          ..drawPath(
            Path()
              ..moveTo(8, 12.3)
              ..lineTo(10.7, 15)
              ..lineTo(16.2, 9.5),
            stroke(2.2, round: true),
          );
      case DirectorIconShape.notSent:
        canvas
          ..drawCircle(const Offset(12, 12), 9, stroke(1.6))
          ..drawLine(
            const Offset(8, 12),
            const Offset(16, 12),
            stroke(2, round: true),
          );
      case DirectorIconShape.chevron:
        canvas.drawPath(
          Path()
            ..moveTo(9, 6)
            ..lineTo(15, 12)
            ..lineTo(9, 18),
          stroke(2.2, round: true),
        );
    }
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.shape != shape || old.color != color;
}
