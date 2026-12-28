import 'package:flutter/material.dart';

import '../../theme/app_glass.dart';

/// Paints a [GlassLook] behind [child] as a fully round pill or circle,
/// blurring what's behind it when [blurred]. Inside a [BackdropGroup] the
/// surfaces share one backdrop.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.look,
    required this.blurred,
    required this.child,
    super.key,
  });

  final GlassLook look;
  final bool blurred;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ShadowPainter(look.shadows),
      child: ClipPath(
        clipper: const ShapeBorderClipper(shape: StadiumBorder()),
        child: BackdropFilter.grouped(
          enabled: blurred,
          filter: AppGlass.backdrop,
          child: CustomPaint(painter: _GlassPainter(look), child: child),
        ),
      ),
    );
  }
}

RRect _pill(Rect rect) =>
    RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide / 2));

/// The shadows, cut out where the surface is: seen through the glass they
/// would darken it.
class _ShadowPainter extends CustomPainter {
  const _ShadowPainter(this.shadows);

  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    if (shadows.isEmpty) return;
    final rect = Offset.zero & size;
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(80))
          ..addRRect(_pill(rect)),
      );
    for (final shadow in shadows) {
      canvas.drawRRect(
        _pill(rect.shift(shadow.offset)),
        Paint()
          ..color = shadow.color
          // CSS's blur radius is twice the standard deviation.
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            shadow.blurRadius / 2,
          ),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShadowPainter old) => old.shadows != shadows;
}

class _GlassPainter extends CustomPainter {
  const _GlassPainter(this.look);

  final GlassLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final pill = _pill(rect);
    for (final fill in look.fills) {
      canvas.drawRRect(pill, Paint()..color = fill);
    }
    if (look.sheen case final sheen?) {
      canvas.drawRRect(pill, Paint()..shader = sheen.createShader(rect));
    }
    // The inner lines sit just inside the rim and follow its curve.
    final inner = Path()..addRRect(_pill(rect.deflate(look.rimWidth)));
    void edge(Color color, double dy) => canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        inner,
        inner.shift(Offset(0, dy)),
      ),
      Paint()..color = color,
    );
    edge(look.topHighlight, 1);
    if (look.bottomEdge case final color?) edge(color, -1);
    if (look.rimWidth == 0) return;
    canvas.drawRRect(
      _pill(rect.deflate(look.rimWidth / 2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = look.rimWidth
        ..color = look.rim,
    );
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.look != look;
}
