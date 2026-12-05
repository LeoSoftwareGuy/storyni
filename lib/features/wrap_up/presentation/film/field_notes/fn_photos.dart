import 'dart:ui' as ui;
import 'dart:ui';

import 'field_notes_story.dart';
import 'fn_ctx.dart';
import 'fn_text.dart';
import 'fn_tokens.dart';

/// A photo's shape, as it is shown.
enum FnOrientation { landscape, portrait, square }

/// The decoded photos the film draws (#494).
abstract interface class FnPhotoSource {
  /// [id]'s image as it is displayed, or null (a warm empty print).
  ui.Image? image(String id);
}

/// The shape of [image] as it is displayed (#494): the decoder has
/// already applied the photo's EXIF rotation, so a portrait stored
/// sideways measures — and counts — as portrait. Wider than 1.15 is
/// landscape, narrower than 0.87 portrait, else square. Without an image:
/// portrait, the engine's default.
FnOrientation fnOrientationOf(ui.Image? image) {
  if (image == null || image.height == 0) return FnOrientation.portrait;
  final ratio = image.width / image.height;
  if (ratio > 1.15) return FnOrientation.landscape;
  if (ratio < 0.87) return FnOrientation.portrait;
  return FnOrientation.square;
}

/// Height over width of a print's photo for [o] (the engine's `ar`).
double fnAspect(FnOrientation o) => switch (o) {
  FnOrientation.landscape => 0.75,
  FnOrientation.square => 1,
  FnOrientation.portrait => 1.25,
};

/// The engine's `photo` and `print`.
class FnPhotoPainter {
  FnPhotoPainter(this.source, this.text);

  final FnPhotoSource source;
  final FnText text;

  FnOrientation orientation(FnPhoto ph) => fnOrientationOf(source.image(ph.id));

  /// [ph] cover-fitted into [dst], zoomed about its centre by [zoom].
  void photo(FnCtx ctx, FnPhoto ph, Rect dst, {double zoom = 1}) {
    final img = source.image(ph.id);
    if (img == null) {
      ctx.fillRect(dst, FnColors.paperShade);
      return;
    }
    ctx.drawImageRect(img, coverSrc(img, dst.width / dst.height, zoom), dst);
  }

  /// The part of [img] that cover-fits a box of aspect [da] (w / h).
  static Rect coverSrc(ui.Image img, double da, [double zoom = 1]) {
    final pw = img.width.toDouble();
    final ph = img.height.toDouble();
    final sa = pw / ph;
    var sw = pw;
    var sh = ph;
    var sx = 0.0;
    var sy = 0.0;
    if (sa > da) {
      sw = ph * da;
      sx = (pw - sw) / 2;
    } else {
      sh = pw / da;
      sy = (ph - sh) / 2;
    }
    if (zoom != 1) {
      final nw = sw / zoom;
      final nh = sh / zoom;
      sx += (sw - nw) / 2;
      sy += (sh - nh) / 2;
      sw = nw;
      sh = nh;
    }
    return Rect.fromLTWH(sx, sy, sw, sh);
  }

  /// A print — white border card, the photo, an optional label written on
  /// the bottom border — centred on ([cx], [cy]). Returns its card size.
  Size print(
    FnCtx ctx,
    FnPhoto ph,
    double cx,
    double cy,
    double pw,
    double rot, {
    String? label,
    FnFont labelFont = FnFont.hand,
    double labelP = 1,
    double scale = 1,
    double blur = 24,
    double oy = 10,
    double sa = 0.3,
    double zoom = 1,
  }) {
    final phH = pw * fnAspect(orientation(ph));
    final b = pw * 0.06;
    final bottom = label != null ? pw * 0.24 : b * 1.1;
    final cw = pw + b * 2;
    final ch = phH + b + bottom;
    ctx.save();
    ctx.translate(cx, cy);
    ctx.rotate(rot);
    if (scale != 1) ctx.scale(scale);
    ctx.fillRect(
      Rect.fromLTWH(-cw / 2, -ch / 2, cw, ch),
      FnColors.print,
      shadow: FnShadow.warm(blur: blur, dy: oy, a: sa),
    );
    photo(
      ctx,
      ph,
      Rect.fromLTWH(-cw / 2 + b, -ch / 2 + b, pw, phH),
      zoom: zoom,
    );
    if (label != null) {
      final f = text.fit(label, labelFont, pw * 0.96, 2, pw * 0.105, pw * 0.07);
      final lh = f.lines.length * f.size * 1.02;
      text.written(
        ctx,
        f,
        0,
        -ch / 2 + b + phH + (bottom - lh) / 2 - f.size * 0.1,
        font: labelFont,
        color: FnColors.inkBlue,
        align: FnAlign.center,
        lh: 1,
        p: labelP,
      );
    }
    ctx.restore();
    return Size(cw, ch);
  }
}
