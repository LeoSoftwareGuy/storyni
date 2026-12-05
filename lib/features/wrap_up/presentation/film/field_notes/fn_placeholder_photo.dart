import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../../domain/entities/wrap_up_field_notes.dart';
import 'field_notes_story.dart';
import 'fn_ctx.dart';
import 'fn_motion.dart';
import 'fn_random.dart';
import 'fn_text.dart';
import 'fn_tokens.dart';

/// A stand-in photo for the debug preview and the tests (#494): the
/// engine's `makePhoto` — a seeded landscape of the photo's kind (lake,
/// mountain, road, city, camp…) in its time of day's light, with film
/// vignette and grain. Never shown for a real memory.
@immutable
class FnPlaceholderPhoto extends ImageProvider<FnPlaceholderPhoto> {
  const FnPlaceholderPhoto({
    required this.id,
    required this.index,
    required this.hour,
    this.kind = 'mountain',
    this.orientation = 'landscape',
  });

  final String id;

  /// Its place among the film's photos, by time (the corner label).
  final int index;
  final double hour;
  final String kind;

  /// `landscape`, `portrait` or `square`: the image's own shape.
  final String orientation;

  /// [photos] in time order → their placeholders, shaped by
  /// [orientationOf].
  static ImageProvider? Function(String id) forPhotos(
    List<FnPhoto> photos, {
    required String? Function(String id) orientationOf,
  }) {
    final byId = {
      for (final (i, p) in photos.indexed)
        p.id: FnPlaceholderPhoto(
          id: p.id,
          index: i,
          hour: (p.takenAt?.hour ?? 12) + (p.takenAt?.minute ?? 0) / 60,
          kind: p.kind ?? 'mountain',
          orientation: orientationOf(p.id) ?? 'landscape',
        ),
    };
    return (id) => byId[id];
  }

  (int, int) get dims => switch (orientation) {
    'landscape' => (720, 540),
    'square' => (600, 600),
    _ => (540, 720),
  };

  @override
  Future<FnPlaceholderPhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    FnPlaceholderPhoto key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_render(key));

  static Future<ImageInfo> _render(FnPlaceholderPhoto key) async {
    final (w, h) = key.dims;
    final recorder = ui.PictureRecorder();
    final text = FnText();
    key.paintInto(FnCtx(Canvas(recorder)), text, w.toDouble(), h.toDouble());
    final picture = recorder.endRecording();
    final image = await picture.toImage(w, h);
    picture.dispose();
    text.dispose();
    return ImageInfo(image: image);
  }

  static Color _mix(Color a, Color b, double t) => Color.fromARGB(
    255,
    FnMotion.lerp(a.r * 255, b.r * 255, t).round(),
    FnMotion.lerp(a.g * 255, b.g * 255, t).round(),
    FnMotion.lerp(a.b * 255, b.b * 255, t).round(),
  );

  static void _ridge(
    FnCtx ctx,
    double w,
    double h,
    double base,
    double amp,
    Object seed,
    Color color,
  ) {
    final g = fnRng(seed);
    final ph = [g.next() * 6, g.next() * 6, g.next() * 6];
    final f = [1 + g.next() * 1.5, 3 + g.next() * 3, 9 + g.next() * 6];
    final path = Path()..moveTo(0, h);
    for (var x = 0.0; x <= w + 6; x += 6) {
      final u = x / w;
      path.lineTo(
        x,
        base -
            amp *
                (0.55 * math.sin(u * f[0] * math.pi + ph[0]) +
                    0.3 * math.sin(u * f[1] * math.pi + ph[1]) +
                    0.12 * math.sin(u * f[2] * math.pi + ph[2])),
      );
    }
    path
      ..lineTo(w, h)
      ..close();
    ctx.fillPath(path, color);
  }

  static void _trees(
    FnCtx ctx,
    double w,
    double base,
    Object seed,
    Color color,
    int n,
    double hMin,
    double hMax,
  ) {
    final g = fnRng(seed);
    for (var i = 0; i < n; i++) {
      final x = g.next() * w;
      final th = FnMotion.lerp(hMin, hMax, g.next());
      final tw = th * (0.28 + g.next() * 0.1);
      final y = base + g.next() * 10;
      ctx.fillPath(
        Path()
          ..moveTo(x, y - th)
          ..lineTo(x + tw / 2, y)
          ..lineTo(x - tw / 2, y)
          ..close(),
        color,
      );
      ctx.fillRect(Rect.fromLTWH(x - 2, y, 4, th * 0.08), color);
    }
  }

  /// The engine's `makePhoto`, into a [w] × [h] canvas.
  void paintInto(FnCtx ctx, FnText text, double w, double h) {
    final g = fnRng('ph$id');
    final tod = FnGrades.todOf(hour);
    final sky = FnGrades.byTod[tod]!.sky;
    final canvas = ctx.canvas;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          sky,
          const [0, 0.6, 1],
        ),
    );
    final night = tod == WrapUpFnTod.night;
    final fire = tod == WrapUpFnTod.fire;
    if (night) {
      for (var i = 0; i < 90; i++) {
        ctx.fillRect(
          Rect.fromLTWH(
            g.next() * w,
            g.next() * h * 0.6,
            1.5 + g.next() * 1.5,
            1.5 + g.next() * 1.5,
          ),
          Color.fromRGBO(255, 250, 235, 0.3 + g.next() * 0.7),
        );
      }
    }
    // Sun or moon.
    final sx = w * (0.2 + g.next() * 0.6);
    final sy = h * (tod == WrapUpFnTod.noon ? 0.15 : 0.3 + g.next() * 0.12);
    ctx.fillCircle(
      Offset(sx, sy),
      w * (night ? 0.04 : 0.07),
      night
          ? const Color.fromRGBO(244, 238, 214, 0.95)
          : _mix(sky[2], const Color(0xFFFFF6DC), 0.6).withValues(alpha: 0.9),
    );
    final far = _mix(
      sky[1],
      night ? const Color(0xFF0A1020) : const Color(0xFF4E5F6E),
      0.45,
    );
    final mid = _mix(
      sky[1],
      night ? const Color(0xFF05080F) : const Color(0xFF2F3F3A),
      0.7,
    );
    final near = night
        ? const Color(0xFF06090F)
        : fire
        ? const Color(0xFF1D1714)
        : const Color(0xFF24332A);
    final horizon = h * (0.5 + g.next() * 0.12);
    if (kind == 'city') {
      for (var x = 0.0; x < w;) {
        final bw = 30 + g.next() * 60;
        final bh = 40 + g.next() * 160;
        ctx.fillRect(Rect.fromLTWH(x, horizon - bh, bw, bh + h), far);
        x += bw + 4;
      }
      for (var x = -20.0; x < w;) {
        final bw = 40 + g.next() * 70;
        final bh = 20 + g.next() * 110;
        ctx.fillRect(Rect.fromLTWH(x, horizon + 40 - bh, bw, bh + h), mid);
        if (!night) {
          for (var k = 0; k < 6; k++) {
            ctx.fillRect(
              Rect.fromLTWH(
                x + 6 + g.next() * (bw - 12),
                horizon + 40 - bh + 8 + g.next() * (bh - 10),
                5,
                7,
              ),
              const Color.fromRGBO(255, 230, 170, 0.5),
            );
          }
        }
        x += bw + 6;
      }
      ctx.fillRect(Rect.fromLTWH(0, horizon + 60, w, h), near);
    } else {
      final mountain = kind == 'mountain';
      _ridge(
        ctx,
        w,
        h,
        horizon - h * 0.06,
        h * (mountain ? 0.22 : 0.1),
        g.next() * 1e9,
        far,
      );
      _ridge(
        ctx,
        w,
        h,
        horizon + h * 0.04,
        h * (mountain ? 0.14 : 0.06),
        g.next() * 1e9,
        mid,
      );
      if (kind == 'lake' || kind == 'sea' || kind == 'fishing') {
        final wy = horizon + h * 0.06;
        canvas.drawRect(
          Rect.fromLTWH(0, wy, w, h - wy),
          Paint()
            ..shader = ui.Gradient.linear(Offset(0, wy), Offset(0, h), [
              _mix(sky[2], sky[1], 0.4),
              _mix(sky[0], const Color(0xFF203040), 0.4),
            ]),
        );
        for (var i = 0; i < 16; i++) {
          final y = wy + 10 + g.next() * (h - wy);
          ctx.strokePath(
            Path()
              ..moveTo(g.next() * w, y)
              ..lineTo(g.next() * w, y),
            const Color.fromRGBO(255, 255, 255, 0.22),
            2,
          );
        }
        if (kind == 'fishing') {
          final by = wy + (h - wy) * 0.45;
          ctx.fillPath(
            Path()..addArc(
              Rect.fromCenter(
                center: Offset(w * 0.62, by),
                width: w * 0.24,
                height: 28,
              ),
              0,
              math.pi,
            ),
            near,
          );
          final tip = Offset(w * 0.45, wy + (h - wy) * 0.1 - 60);
          ctx.strokePath(
            Path()
              ..moveTo(w * 0.6, by)
              ..lineTo(tip.dx, tip.dy),
            near,
            3,
          );
          ctx.strokePath(
            Path()
              ..moveTo(tip.dx, tip.dy)
              ..quadraticBezierTo(w * 0.35, wy, w * 0.32, wy + (h - wy) * 0.6),
            near,
            1,
          );
        }
        _trees(ctx, w, wy - 2, g.next() * 1e9, near, 40, 18, 60);
      } else if (kind == 'road') {
        ctx.fillRect(Rect.fromLTWH(0, horizon + h * 0.04, w, h), near);
        ctx.fillPath(
          Path()
            ..moveTo(w * 0.47, horizon + h * 0.04)
            ..lineTo(w * 0.53, horizon + h * 0.04)
            ..lineTo(w * 0.95, h)
            ..lineTo(w * 0.05, h)
            ..close(),
          const Color(0xFF3C3A38),
        );
        ctx.strokePath(
          Path()
            ..moveTo(w * 0.5, horizon + h * 0.05)
            ..lineTo(w * 0.5, h),
          const Color(0xFFE8D9A8),
          3,
          dash: const [18, 22],
        );
      } else {
        ctx.fillRect(Rect.fromLTWH(0, horizon + h * 0.12, w, h), near);
        final forest = kind == 'forest';
        _trees(
          ctx,
          w,
          horizon + h * 0.14,
          g.next() * 1e9,
          near,
          forest ? 34 : 14,
          40,
          forest ? 260 : 130,
        );
        if (kind == 'camp') {
          ctx.fillPath(
            Path()
              ..moveTo(w * 0.4, h * 0.86)
              ..lineTo(w * 0.52, h * 0.66)
              ..lineTo(w * 0.64, h * 0.86)
              ..close(),
            const Color(0xFFB5652E),
          );
          canvas.drawRect(
            Rect.fromLTWH(0, 0, w, h),
            Paint()
              ..shader = ui.Gradient.radial(
                Offset(w * 0.75, h * 0.86),
                90,
                const [
                  Color.fromRGBO(255, 200, 90, 0.95),
                  Color.fromRGBO(255, 120, 40, 0),
                ],
                null,
                TileMode.clamp,
                null,
                Offset(w * 0.75, h * 0.86),
                2,
              ),
          );
        }
        if (kind == 'wildlife') {
          final cx = w * 0.55;
          ctx.fillPath(
            Path()..addOval(
              Rect.fromCenter(
                center: Offset(cx, h * 0.8),
                width: 92,
                height: 48,
              ),
            ),
            near,
          );
          ctx.fillRect(Rect.fromLTWH(cx - 36, h * 0.8, 6, 44), near);
          ctx.fillRect(Rect.fromLTWH(cx + 30, h * 0.8, 6, 44), near);
          ctx.fillPath(
            Path()
              ..moveTo(cx + 36, h * 0.78)
              ..lineTo(cx + 64, h * 0.7)
              ..lineTo(cx + 70, h * 0.74)
              ..lineTo(cx + 44, h * 0.82)
              ..close(),
            near,
          );
          ctx.strokePath(
            Path()
              ..moveTo(cx + 64, h * 0.7)
              ..lineTo(cx + 58, h * 0.62)
              ..moveTo(cx + 66, h * 0.7)
              ..lineTo(cx + 76, h * 0.62),
            near,
            3,
          );
        }
      }
    }
    // Film look: warm vignette, grain, the frame number.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(w / 2, h / 2),
          math.max(w, h) * 0.75,
          const [Color.fromRGBO(0, 0, 0, 0), Color.fromRGBO(20, 10, 0, 0.35)],
          [math.min(w, h) * 0.3 / (math.max(w, h) * 0.75), 1],
        ),
    );
    for (var i = 0; i < 1400; i++) {
      final light = g.next() < 0.5;
      ctx.fillRect(
        Rect.fromLTWH(g.next() * w, g.next() * h, 2, 2),
        light
            ? const Color.fromRGBO(255, 255, 255, 0.05)
            : const Color.fromRGBO(0, 0, 0, 0.06),
      );
    }
    text.label(
      ctx,
      'photo ${(index + 1).toString().padLeft(2, '0')}',
      w - 16,
      h - 16,
      FnFont.label,
      20,
      const Color.fromRGBO(255, 255, 255, 0.62),
      align: FnAlign.right,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FnPlaceholderPhoto &&
      other.id == id &&
      other.index == index &&
      other.hour == hour &&
      other.kind == kind &&
      other.orientation == orientation;

  @override
  int get hashCode => Object.hash(id, index, hour, kind, orientation);
}
