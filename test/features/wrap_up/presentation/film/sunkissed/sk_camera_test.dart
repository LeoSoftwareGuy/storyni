import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_camera.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

void main() {
  test('a camera at rest maps the frame to itself', () {
    const c = SkCamera.rest;
    expect(c.toScreen(0, 0), Offset.zero);
    expect(
      c.toScreen(SkFrame.width, SkFrame.height),
      const Offset(SkFrame.width, SkFrame.height),
    );
  });

  test('the world point at the centre stays in the middle of the frame', () {
    const c = SkCamera(s: 1.6, cx: 0.82, cy: 0.79);
    final p = c.toScreen(0.82 * SkFrame.width, 0.79 * SkFrame.height);
    expect(p.dx, closeTo(SkFrame.width / 2, 1e-9));
    expect(p.dy, closeTo(SkFrame.height / 2, 1e-9));
  });

  test('clamped keeps the plate covering the frame', () {
    // The opening starts on the lemon at (0.82, 0.79), s 1.60.
    final c = const SkCamera(s: 1.6, cx: 0.82, cy: 0.79).clamped;
    expect(c.cx, closeTo(1 - 0.5 / 1.6, 1e-12));
    expect(c.cy, closeTo(1 - 0.5 / 1.6, 1e-12));
    // The plate's corners stay outside (or on) the frame's edges.
    final tl = c.toScreen(0, 0);
    final br = c.toScreen(SkFrame.width, SkFrame.height);
    expect(tl.dx, lessThanOrEqualTo(1e-9));
    expect(tl.dy, lessThanOrEqualTo(1e-9));
    expect(br.dx, greaterThanOrEqualTo(SkFrame.width - 1e-9));
    expect(br.dy, greaterThanOrEqualTo(SkFrame.height - 1e-9));
  });

  test('a camera at rest is unchanged by clamping', () {
    final c = SkCamera.rest.clamped;
    expect((c.s, c.cx, c.cy), (1.0, 0.5, 0.5));
  });

  test('parallax: depth 1 is the plate; a deeper layer moves more', () {
    const c = SkCamera(s: 1.4, cx: 0.4, cy: 0.6);
    expect(c.atDepth(1).s, c.s);
    expect(c.atDepth(1).cx, c.cx);
    final deep = c.atDepth(1.1);
    expect(deep.s, closeTo(1 + 0.4 * 1.1, 1e-12));
    expect(deep.cx, closeTo(0.5 + (0.4 - 0.5) * 1.1, 1e-12));
  });

  test('at rest every cut-out lines up with the plate exactly', () {
    const rest = SkCamera.rest;
    for (final cut in SkCutout.values) {
      final d = rest.atDepth(cut.depth);
      expect(d.s, 1);
      expect(d.cx, closeTo(0.5, 1e-12));
      expect(d.cy, closeTo(0.5, 1e-12));
    }
  });

  test('the matrix agrees with toScreen', () {
    const c = SkCamera(s: 1.3, cx: 0.45, cy: 0.55, dx: 3, dy: -2);
    final m = c.matrix();
    const x = 120.0;
    const y = 400.0;
    expect(m[0] * x + m[12], closeTo(c.toScreen(x, y).dx, 1e-9));
    expect(m[5] * y + m[13], closeTo(c.toScreen(x, y).dy, 1e-9));
  });

  test('every cut-out sits inside its plate', () {
    for (final cut in SkCutout.values) {
      expect(cut.rect.left, greaterThanOrEqualTo(0));
      expect(cut.rect.top, greaterThanOrEqualTo(0));
      expect(cut.rect.right, lessThanOrEqualTo(1.0001));
      expect(cut.rect.bottom, lessThanOrEqualTo(1.0001));
    }
  });
}
