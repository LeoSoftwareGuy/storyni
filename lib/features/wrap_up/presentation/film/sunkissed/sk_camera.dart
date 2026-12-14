import 'dart:typed_data';
import 'dart:ui';

import 'sk_math.dart';
import 'sk_tokens.dart';

/// A scene's camera (#551, spec §0): zoom [s] (≥ 1) around the world
/// point ([cx], [cy]) — fractions of the frame — plus a pixel shake
/// ([dx], [dy]). A world point maps to the screen as
/// `X = (x − cx)·s·W + W/2`.
class SkCamera {
  const SkCamera({
    this.s = 1,
    this.cx = 0.5,
    this.cy = 0.5,
    this.dx = 0,
    this.dy = 0,
  });

  static const rest = SkCamera();

  final double s;
  final double cx;
  final double cy;
  final double dx;
  final double dy;

  /// The camera kept inside the plate: `cx, cy ∈ [0.5/s, 1 − 0.5/s]`, so
  /// the plate always covers the frame (the engine's `camClamp`).
  SkCamera get clamped {
    final m = 0.5 / s;
    return SkCamera(
      s: s,
      cx: skClamp(cx, m, 1 - m),
      cy: skClamp(cy, m, 1 - m),
      dx: dx,
      dy: dy,
    );
  }

  /// The camera seen by a layer at parallax depth [depth] (Rule 4):
  /// `s' = 1 + (s − 1)·f`, `c' = 0.5 + (c − 0.5)·f`. At rest it lines up
  /// with the plate exactly. The shake is not scaled.
  SkCamera atDepth(double depth) => SkCamera(
    s: 1 + (s - 1) * depth,
    cx: 0.5 + (cx - 0.5) * depth,
    cy: 0.5 + (cy - 0.5) * depth,
    dx: dx,
    dy: dy,
  );

  /// The transform that draws world (frame) coordinates through this
  /// camera (the engine's `cam(ctx, c, depth)`).
  Float64List matrix({double depth = 1}) {
    final c = depth == 1 ? this : atDepth(depth);
    return Float64List.fromList([
      c.s, 0, 0, 0, //
      0, c.s, 0, 0, //
      0, 0, 1, 0, //
      SkFrame.width / 2 - c.cx * SkFrame.width * c.s + c.dx,
      SkFrame.height / 2 - c.cy * SkFrame.height * c.s + c.dy,
      0,
      1,
    ]);
  }

  /// Where the world point ([x], [y]) (frame pixels) lands on the screen
  /// (the engine's `toScreen`).
  Offset toScreen(double x, double y) => Offset(
    (x - cx * SkFrame.width) * s + SkFrame.width / 2 + dx,
    (y - cy * SkFrame.height) * s + SkFrame.height / 2 + dy,
  );

  /// Linear blend of two cameras: [t] 0 = this, 1 = [other].
  SkCamera lerpTo(SkCamera other, double t) => SkCamera(
    s: skLerp(s, other.s, t),
    cx: skLerp(cx, other.cx, t),
    cy: skLerp(cy, other.cy, t),
    dx: skLerp(dx, other.dx, t),
    dy: skLerp(dy, other.dy, t),
  );
}
