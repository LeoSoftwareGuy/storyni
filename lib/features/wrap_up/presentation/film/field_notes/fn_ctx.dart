import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui';

/// The engine's 2D context on a Flutter [Canvas] (#494): the transform
/// stack is the canvas's, and `globalAlpha` is kept here and multiplied
/// into every draw — per draw, as Canvas 2D does, not per group — so
/// overlapping draws blend exactly as the reference.
class FnCtx {
  FnCtx(this.canvas);

  final Canvas canvas;
  final _alphas = <double>[1];

  /// The engine's `ctx.globalAlpha`.
  double get alpha => _alphas.last;
  set alpha(double a) => _alphas[_alphas.length - 1] = a.clamp(0, 1);

  /// `ctx.globalAlpha *= a`.
  void fade(double a) => alpha = alpha * a;

  void save() {
    canvas.save();
    _alphas.add(alpha);
  }

  void restore() {
    canvas.restore();
    if (_alphas.length > 1) _alphas.removeLast();
  }

  /// save(); [draw](); restore().
  void scoped(void Function() draw) {
    save();
    try {
      draw();
    } finally {
      restore();
    }
  }

  void translate(double x, double y) => canvas.translate(x, y);
  void rotate(double a) => canvas.rotate(a);
  void scale(double sx, [double? sy]) => canvas.scale(sx, sy ?? sx);

  /// [color] with the global alpha applied.
  Color tint(Color color) =>
      color.withValues(alpha: (color.a * alpha).clamp(0, 1));

  Paint fillPaint(Color color, {BlendMode blend = BlendMode.srcOver}) => Paint()
    ..color = tint(color)
    ..blendMode = blend
    ..isAntiAlias = true;

  Paint strokePaint(
    Color color,
    double width, {
    StrokeCap cap = StrokeCap.butt,
    StrokeJoin join = StrokeJoin.miter,
  }) => Paint()
    ..color = tint(color)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = cap
    ..strokeJoin = join
    ..isAntiAlias = true;

  void fillRect(
    Rect r,
    Color color, {
    BlendMode blend = BlendMode.srcOver,
    FnShadow? shadow,
  }) {
    if (alpha <= 0) return;
    shadow?.paintRect(this, r);
    canvas.drawRect(r, fillPaint(color, blend: blend));
  }

  void fillPath(Path path, Color color, {FnShadow? shadow}) {
    if (alpha <= 0) return;
    shadow?.paintPath(this, path);
    canvas.drawPath(path, fillPaint(color));
  }

  void fillCircle(Offset c, double r, Color color, {FnShadow? shadow}) =>
      fillPath(
        Path()..addOval(Rect.fromCircle(center: c, radius: r)),
        color,
        shadow: shadow,
      );

  void strokePath(
    Path path,
    Color color,
    double width, {
    StrokeCap cap = StrokeCap.butt,
    StrokeJoin join = StrokeJoin.miter,
    List<double>? dash,
  }) {
    if (alpha <= 0) return;
    canvas.drawPath(
      dash == null ? path : dashed(path, dash),
      strokePaint(color, width, cap: cap, join: join),
    );
  }

  /// `drawImage(img, sx, sy, sw, sh, dx, dy, dw, dh)`.
  void drawImageRect(
    ui.Image image,
    Rect src,
    Rect dst, {
    BlendMode blend = BlendMode.srcOver,
  }) {
    if (alpha <= 0) return;
    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, alpha)
        ..blendMode = blend
        ..filterQuality = FilterQuality.medium,
    );
  }

  /// Draws [draw] into its own layer, composited at the global alpha —
  /// the engine's offscreen `film.layer` (stamps erase only their own
  /// ink). Inside, the alpha starts at 1.
  void layer(Rect bounds, void Function() draw) {
    if (alpha <= 0) return;
    canvas.saveLayer(bounds, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    _alphas.add(1);
    try {
      draw();
    } finally {
      _alphas.removeLast();
      canvas.restore();
    }
  }

  /// [path] cut into Canvas 2D's `setLineDash` pattern.
  static Path dashed(Path path, List<double> pattern) {
    final out = Path();
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      var k = 0;
      while (d < metric.length) {
        final len = pattern[k % pattern.length];
        if (k.isEven) {
          out.addPath(
            metric.extractPath(d, math.min(d + len, metric.length)),
            Offset.zero,
          );
        }
        d += len;
        k++;
      }
    }
    return out;
  }
}

/// Canvas 2D's `shadowColor` / `shadowBlur` / `shadowOffsetY` for one
/// fill: the shape again, blurred and offset, underneath.
class FnShadow {
  const FnShadow(this.color, this.blur, {this.dx = 0, this.dy = 0});

  /// The engine's `shadowed`: warm black.
  factory FnShadow.warm({double blur = 22, double dy = 10, double a = 0.32}) =>
      FnShadow(Color.fromRGBO(20, 14, 6, a), blur, dy: dy);

  final Color color;

  /// Canvas 2D's blur: twice the Gaussian sigma.
  final double blur;
  final double dx;
  final double dy;

  Paint _paint(FnCtx ctx) => Paint()
    ..color = ctx.tint(color)
    ..maskFilter = blur > 0
        ? MaskFilter.blur(BlurStyle.normal, blur / 2)
        : null;

  void paintRect(FnCtx ctx, Rect r) =>
      ctx.canvas.drawRect(r.shift(Offset(dx, dy)), _paint(ctx));

  void paintPath(FnCtx ctx, Path p) =>
      ctx.canvas.drawPath(p.shift(Offset(dx, dy)), _paint(ctx));
}
