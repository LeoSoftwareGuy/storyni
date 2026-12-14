import 'dart:math' as math;
import 'dart:ui' as ui;

import 'sk_math.dart';
import 'sk_story.dart';
import 'sk_tokens.dart';

const _w = SkFrame.width;
const _h = SkFrame.height;

/// The four transitions (#551, spec §3; the engine's `composite`): scene
/// [a] leaving and scene [b] arriving, [p] 0→1 across the 1.0 s window.
abstract final class SkTransitions {
  static void composite(
    ui.Canvas canvas,
    ui.Picture a,
    ui.Picture b,
    double p,
    SkTransitionKind kind, {
    bool lowTier = false,
  }) {
    switch (kind) {
      case SkTransitionKind.leak:
        _leak(canvas, a, b, p);
      case SkTransitionKind.flare:
        _flare(canvas, a, b, p);
      case SkTransitionKind.flash:
        _flash(canvas, a, b, p);
      case SkTransitionKind.splash:
        _splash(canvas, a, b, p, lowTier ? 1 : 2);
    }
  }

  /// Reduce Motion: a plain crossfade, [a] under [b] fading in as [p] 0→1.
  static void crossfade(
    ui.Canvas canvas,
    ui.Picture a,
    ui.Picture b,
    double p,
  ) {
    canvas.drawPicture(a);
    if (p <= 0) return;
    canvas.saveLayer(
      SkFrame.rect,
      ui.Paint()..color = ui.Color.fromRGBO(0, 0, 0, skSat(p)),
    );
    canvas.drawPicture(b);
    canvas.restore();
  }

  static void _leak(ui.Canvas canvas, ui.Picture a, ui.Picture b, double p) {
    canvas.drawPicture(a);
    final fade = SkEase.sine(skSeg(p, 0.3, 0.7));
    if (fade > 0) {
      canvas.saveLayer(
        SkFrame.rect,
        ui.Paint()..color = ui.Color.fromRGBO(0, 0, 0, fade),
      );
      canvas.drawPicture(b);
      canvas.restore();
    }
    final intensity = math.sin(math.pi * p);
    const burns = [
      (255, 120, 40),
      (255, 190, 80),
      (255, 90, 60),
    ];
    final xs = [
      skLerp(-0.3, 1.2, p),
      skLerp(-0.1, 1.4, p),
      skLerp(1.2, -0.2, p),
    ];
    const ys = [0.3, 0.7, 0.5];
    for (var i = 0; i < 3; i++) {
      final r = _w * (0.7 + i * 0.2);
      final col = burns[i];
      canvas.drawRect(
        SkFrame.rect,
        ui.Paint()
          ..blendMode = ui.BlendMode.screen
          ..shader = ui.Gradient.radial(
            ui.Offset(xs[i] * _w, ys[i] * _h),
            r,
            [
              ui.Color.fromRGBO(
                col.$1,
                col.$2,
                col.$3,
                skSat(0.95 * intensity),
              ),
              ui.Color.fromRGBO(col.$1, col.$2, col.$3, 0),
            ],
          ),
      );
    }
  }

  static void _flare(ui.Canvas canvas, ui.Picture a, ui.Picture b, double p) {
    canvas.drawPicture(a);
    final d = skLerp(-0.25, 1.25, SkEase.io(p));
    canvas.save();
    canvas.clipPath(
      ui.Path()
        ..moveTo(0, 0)
        ..lineTo(d * 2 * _w, 0)
        ..lineTo(0, d * 2 * _h * 0.75)
        ..close(),
    );
    canvas.drawPicture(b);
    canvas.restore();
    final intensity = math.sin(math.pi * p);
    final cx = d * _w;
    final cy = d * _h * 0.75;
    // The streak along the wipe edge.
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(math.atan2(-_h * 0.75, _w));
    canvas.drawRect(
      const ui.Rect.fromLTWH(-_w * 1.5, -60, _w * 3, 120),
      ui.Paint()
        ..blendMode = ui.BlendMode.screen
        ..shader = ui.Gradient.linear(
          const ui.Offset(0, -60),
          const ui.Offset(0, 60),
          [
            const ui.Color.fromRGBO(255, 230, 180, 0),
            ui.Color.fromRGBO(255, 245, 220, skSat(intensity)),
            const ui.Color.fromRGBO(255, 230, 180, 0),
          ],
          const [0, 0.5, 1],
        ),
    );
    canvas.restore();
    // The hot core and three coloured ghosts mirrored through the centre.
    const r = _w * 0.5;
    canvas.drawRect(
      ui.Rect.fromLTWH(cx - r, cy - r, r * 2, r * 2),
      ui.Paint()
        ..blendMode = ui.BlendMode.screen
        ..shader = ui.Gradient.radial(ui.Offset(cx, cy), r, [
          ui.Color.fromRGBO(255, 255, 240, skSat(intensity)),
          const ui.Color.fromRGBO(255, 200, 120, 0),
        ]),
    );
    const ghosts = [
      ui.Color(0xFFFFD48A),
      ui.Color(0xFF9FE0D8),
      ui.Color(0xFFFFB08A),
    ];
    for (var i = 1; i < 4; i++) {
      canvas.drawCircle(
        ui.Offset(skLerp(cx, _w - cx, i / 4), skLerp(cy, _h - cy, i / 4)),
        14.0 + i * 10,
        ui.Paint()
          ..blendMode = ui.BlendMode.screen
          ..color = ghosts[i - 1].withValues(alpha: skSat(0.35 * intensity)),
      );
    }
  }

  static void _flash(ui.Canvas canvas, ui.Picture a, ui.Picture b, double p) {
    if (p < 0.5) {
      canvas.drawPicture(a);
      canvas.drawRect(
        SkFrame.rect,
        ui.Paint()
          ..color = ui.Color.fromRGBO(
            255,
            255,
            255,
            skSat(SkEase.inn(skSeg(p, 0.1, 0.5))),
          ),
      );
    } else {
      canvas.drawPicture(b);
      canvas.drawRect(
        SkFrame.rect,
        ui.Paint()
          ..color = ui.Color.fromRGBO(
            255,
            253,
            245,
            skSat(math.pow(1 - skSeg(p, 0.5, 0.95), 2).toDouble()),
          ),
      );
    }
  }

  /// A scene as an image at [scale]× (the slices read it row by row): 2×
  /// on the full particle tier and in an MP4, 1× on the light tier.
  static ui.Image _image(ui.Picture pic, int scale) {
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.scale(scale.toDouble(), scale.toDouble());
    c.drawPicture(pic);
    final p2 = rec.endRecording();
    final img = p2.toImageSync((_w * scale).round(), (_h * scale).round());
    p2.dispose();
    return img;
  }

  static void _splash(
    ui.Canvas canvas,
    ui.Picture a,
    ui.Picture b,
    double p,
    int scale,
  ) {
    final amp = 16 * math.sin(math.pi * p);
    final srcPic = p < 0.5 ? a : b;
    final otherPic = p < 0.5 ? b : a;
    final mix = p < 0.5
        ? SkEase.sine(skSeg(p, 0.3, 0.5)) * 0.5
        : 0.5 * (1 - SkEase.sine(skSeg(p, 0.5, 0.7)));
    final src = _image(srcPic, scale);
    final other = mix > 0 ? _image(otherPic, scale) : null;
    // The displaced slices uncover a sliver at each edge: paper under them.
    canvas.drawRect(
      SkFrame.rect,
      ui.Paint()..color = const ui.Color(0xFFF3DFC0),
    );
    final slicePaint = ui.Paint()..filterQuality = ui.FilterQuality.low;
    final otherPaint = ui.Paint()
      ..filterQuality = ui.FilterQuality.low
      ..color = ui.Color.fromRGBO(0, 0, 0, skSat(mix));
    for (var y = 0.0; y < _h; y += 6) {
      final dy = y - _h / 2;
      final o =
          amp *
          math.sin(y * 0.045 - p * 18) *
          (0.6 + 0.4 * math.cos(dy * 0.004));
      final from = ui.Rect.fromLTWH(0, y * scale, _w * scale, 6.0 * scale);
      canvas.drawImageRect(
        src,
        from,
        ui.Rect.fromLTWH(o, y, _w, 6),
        slicePaint,
      );
      if (other != null) {
        canvas.drawImageRect(
          other,
          from,
          ui.Rect.fromLTWH(-o, y, _w, 6),
          otherPaint,
        );
      }
    }
    src.dispose();
    other?.dispose();
    final ring = ui.Paint()..style = ui.PaintingStyle.stroke;
    for (var r = 0; r < 4; r++) {
      final rp = skSat(p * 1.4 - r * 0.12);
      if (rp <= 0 || rp >= 1) continue;
      ring
        ..color = ui.Color.fromRGBO(255, 255, 255, skSat(0.7 * (1 - rp) * 0.8))
        ..strokeWidth = 3 * (1 - rp) + 0.5;
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: const ui.Offset(_w / 2, _h * 0.55),
          width: rp * _w * 0.9 * 2,
          height: rp * _w * 0.65 * 2,
        ),
        ring,
      );
    }
  }
}
