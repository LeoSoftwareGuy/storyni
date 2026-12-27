import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/painting.dart';

/// A rounded rect's blurred stroke (a tile's glow), drawn from an image
/// baked once per radius, border, blur and colour (#633).
///
/// Drawn straight, each small blurred stroke costs Impeller an offscreen
/// pass: the finale's 137 tile glows took ~25 ms of GPU a frame on an
/// iPhone 17 Pro Max, baked ones about 0.5 ms. The bake is the same
/// stroke, blurred, at [pxPerUnit] pixels a unit, nine-sliced: its corners
/// are drawn as baked and its straight middle stretched to the rect's
/// size, which is exact for a blurred straight edge. So one bake serves a
/// tile at every size as it pops in. Within 1/255 on average of the
/// stroke drawn straight, at the export's scale, the phone's and a laser
/// zoom's (a blur has no fine detail to lose when scaled).
abstract final class NeonGlow {
  /// Pixels per drawing unit in a baked glow.
  static const pxPerUnit = 3.0;

  /// Bakes kept, least recently used going first (each ~100 KB).
  static const _maxBaked = 32;

  static final _baked = <(double, double, double, int), _Glow>{};

  /// How many glows are baked now.
  @visibleForTesting
  static int get bakedCount => _baked.length;

  /// Draws [rrect]'s stroke [border] wide in [color], blurred by
  /// [sigma], as `drawRRect` with a stroke paint and a normal blur mask
  /// would. [rrect]'s corners share one radius.
  static void rrectStroke(
    Canvas canvas,
    RRect rrect, {
    required double border,
    required double sigma,
    required Color color,
  }) {
    if (color.a <= 0) return;
    final radius = rrect.tlRadiusX;
    final opaque = color.withValues(alpha: 1);
    final key = (radius, border, sigma, opaque.toARGB32());
    final glow = _baked.remove(key) ?? _bake(radius, border, sigma, opaque);
    _baked[key] = glow;
    while (_baked.length > _maxBaked) {
      _baked.remove(_baked.keys.first)!.image.dispose();
    }
    // Too small for the corners (a tile's first frames as it pops in):
    // the stroke itself.
    final corners = 2 * (glow.fixed - glow.pad);
    if (rrect.width < corners || rrect.height < corners) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = border
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      );
      return;
    }
    // drawImageNine keeps the corners at one pixel a unit: draw at the
    // bake's scale.
    final dst = rrect.outerRect.inflate(glow.pad);
    canvas
      ..save()
      ..scale(1 / pxPerUnit)
      ..drawImageNine(
        glow.image,
        glow.centre,
        Rect.fromLTRB(
          dst.left * pxPerUnit,
          dst.top * pxPerUnit,
          dst.right * pxPerUnit,
          dst.bottom * pxPerUnit,
        ),
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, color.a)
          ..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  static _Glow _bake(double radius, double border, double sigma, Color color) {
    // Room for the stroke's outer half and the blur's tail (3 σ).
    final pad = border / 2 + 3 * sigma;
    // From the glow's edge inward, what a corner touches: the room, the
    // radius and the blur's reach along the side.
    final fixed = pad + radius + 3 * sigma;
    // A sample rect with a 1-unit straight middle between its corners.
    final side = 2 * (fixed - pad) + 1;
    final sample = RRect.fromRectAndRadius(
      Rect.fromLTWH(pad, pad, side, side),
      Radius.circular(radius),
    );
    final px = ((side + 2 * pad) * pxPerUnit).round();
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..scale(pxPerUnit)
      ..drawRRect(
        sample,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = border
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(px, px);
    picture.dispose();
    final c0 = (fixed * pxPerUnit).floorToDouble();
    return _Glow(image, Rect.fromLTRB(c0, c0, px - c0, px - c0), pad, fixed);
  }
}

class _Glow {
  const _Glow(this.image, this.centre, this.pad, this.fixed);

  final ui.Image image;

  /// The stretched middle, in the image's pixels.
  final Rect centre;

  /// The room around the rect, and a corner's reach from the glow's
  /// edge, in units.
  final double pad;
  final double fixed;
}
