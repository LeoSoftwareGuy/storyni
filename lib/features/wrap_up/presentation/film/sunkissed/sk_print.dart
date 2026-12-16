import 'dart:math' as math;
import 'dart:ui' as ui;

import 'sk_draw.dart';
import 'sk_math.dart';
import 'sk_photo_mask.dart';
import 'sk_text.dart';
import 'sk_tokens.dart';

/// A photo's shape (the engine's `ph.aspect`): portrait, landscape or
/// square. It decides an instant print's window and a postcard's
/// orientation.
enum SkOrientation {
  portrait,
  landscape,
  square;

  /// From the photo's width ÷ height (after EXIF rotation).
  static SkOrientation of(double aspect) => aspect < 0.9
      ? portrait
      : aspect > 1.1
      ? landscape
      : square;
}

/// A photo as a print draws it: the decoded image (null while it loads —
/// the window shows warm paper), its orientation and its caption (the
/// place or the user's own words; never a time).
class SkPrintPhoto {
  const SkPrintPhoto({
    required this.image,
    required this.orientation,
    this.caption,
  });

  /// [image]'s own shape decides the orientation.
  factory SkPrintPhoto.from(ui.Image image, {String? caption}) => SkPrintPhoto(
    image: image,
    orientation: SkOrientation.of(image.width / image.height),
    caption: caption,
  );

  final ui.Image? image;
  final SkOrientation orientation;
  final String? caption;
}

/// What a print is made of (spec §0, "The print").
enum SkPrintKind { print, postcard, stamp }

/// A print's geometry: its outer size and its photo window, in the print's
/// own pixels (the engine's `printDims`).
class SkPrintDims {
  const SkPrintDims({
    required this.w,
    required this.h,
    required this.wx,
    required this.wy,
    required this.ww,
    required this.wh,
  });

  /// The print for [photo] drawn [w] wide.
  ///
  /// - **Instant print:** the window is 0.88 w wide, its aspect following
  ///   the photo (portrait 0.82, square 1, landscape 1.22); borders are
  ///   0.06 w on the sides and top and 0.25 w at the bottom.
  /// - **Postcard:** a 0.045 w cream border; aspect 0.70 portrait, 1.42
  ///   otherwise.
  /// - **Postage stamp:** aspect 1.2 (w × 1.2), the photo inset 0.1 w.
  factory SkPrintDims.of(SkOrientation o, double w, SkPrintKind kind) {
    switch (kind) {
      case SkPrintKind.postcard:
        final ar = o == SkOrientation.portrait ? 0.7 : 1.42;
        final h = w / ar;
        return SkPrintDims(
          w: w,
          h: h,
          wx: w * 0.045,
          wy: w * 0.045,
          ww: w * 0.91,
          wh: h - w * 0.09,
        );
      case SkPrintKind.stamp:
        return SkPrintDims(
          w: w,
          h: w * 1.2,
          wx: w * 0.1,
          wy: w * 0.1,
          ww: w * 0.8,
          wh: w,
        );
      case SkPrintKind.print:
        final a = switch (o) {
          SkOrientation.portrait => 0.82,
          SkOrientation.landscape => 1.22,
          SkOrientation.square => 1.0,
        };
        final ww = w * 0.88;
        final wh = ww / a;
        return SkPrintDims(
          w: w,
          h: w * 0.06 + wh + w * 0.25,
          wx: w * 0.06,
          wy: w * 0.06,
          ww: ww,
          wh: wh,
        );
    }
  }

  final double w;
  final double h;
  final double wx;
  final double wy;
  final double ww;
  final double wh;
}

/// How a print is drawn this frame (the engine's `drawPrint` options).
class SkPrintStyle {
  const SkPrintStyle({
    this.kind = SkPrintKind.print,
    this.scale = 1,
    this.squash = 1,
    this.alpha = 1,
    this.lift = 0,
    this.shadow = 14,
    this.fall = 0,
    this.develop,
    this.sweep,
    this.light = 0,
    this.capP = 0,
    this.peg = false,
    this.caption,
  });

  final SkPrintKind kind;

  /// Uniform scale around the print's centre, and a horizontal squash
  /// (the rack's turning cards).
  final double scale;
  final double squash;
  final double alpha;

  /// 0…1: the print lifting off its surface — the shadow deepens (+0.2
  /// alpha, +16 blur, +4/+10 offset) and the lower edge catches light.
  final double lift;

  /// The shadow's blur (spec: 14) and an extra fall, in px.
  final double shadow;
  final double fall;

  /// The develop progress 0→1 (`null` = developed), the light sweep's
  /// progress (`null` = none) and a warm screen over the whole print.
  final double? develop;
  final double? sweep;
  final double light;

  /// The caption's write progress 0…1 and its text (a print writes it in
  /// its bottom border, a postcard on a small label).
  final double capP;
  final String? caption;

  /// A wooden peg on its top edge (the summer night's string).
  final bool peg;
}

/// The shared print (#551, spec §0): an instant print, a postcard or a
/// postage stamp, with develop, caption, light and breathing.
///
/// Breathing (Rule 2) is the caller's: any print at rest has at least one
/// of scale 1.00→1.03, a 1–4 px bob, a ±1° sway or a light sweep, which
/// the scene passes as [x], [y], [rot] and [SkPrintStyle.scale].
abstract final class SkPrint {
  /// The shadow of spec §0: `rgba(80,45,20,0.32)`, blur 14, offset (3, 7).
  static const shadowColor = ui.Color.fromRGBO(80, 45, 20, 1);

  static const _paperFallback = ui.Color(0xFFE9C79A);

  /// Draws [photo] centred at ([x], [y]), [w] wide, tilted [rot] rad.
  /// Returns the print's dimensions. [windowOut] gets the photo window as a
  /// polygon, in the caller's coordinates.
  static SkPrintDims draw(
    ui.Canvas canvas,
    SkPrintPhoto photo,
    double x,
    double y,
    double w,
    double rot, {
    SkPrintStyle style = const SkPrintStyle(),
    ui.Path? windowOut,
  }) {
    final d = SkPrintDims.of(photo.orientation, w, style.kind);
    final left = -d.w / 2;
    final top = -d.h / 2;
    final body = ui.Rect.fromLTWH(left, top, d.w, d.h);
    final window = ui.Rect.fromLTWH(left + d.wx, top + d.wy, d.ww, d.wh);
    final lift = style.lift;
    if (windowOut != null) {
      // The photo window as the caller's canvas sees it.
      final k = style.scale;
      final sx = k * style.squash;
      final cr = math.cos(rot);
      final sr = math.sin(rot);
      ui.Offset at(double px, double py) => ui.Offset(
        x + cr * px * sx - sr * py * k,
        y + sr * px * sx + cr * py * k,
      );
      windowOut.addPolygon([
        at(window.left, window.top),
        at(window.right, window.top),
        at(window.right, window.bottom),
        at(window.left, window.bottom),
      ], true);
    }

    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(rot);
    if (style.scale != 1) canvas.scale(style.scale, style.scale);
    if (style.squash != 1) canvas.scale(style.squash, 1);
    final layer = style.alpha < 1;
    if (layer) {
      canvas.saveLayer(
        body.inflate(60),
        ui.Paint()..color = ui.Color.fromRGBO(0, 0, 0, skSat(style.alpha)),
      );
    }

    // Shadow: deeper while the print is in the air.
    final blur = style.shadow + lift * 16;
    canvas.drawRect(
      body.shift(
        ui.Offset(3 + lift * 4, 7 + lift * 10 + style.fall),
      ),
      ui.Paint()
        ..color = shadowColor.withValues(alpha: 0.32 + lift * 0.2)
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blur / 2),
    );

    if (style.kind == SkPrintKind.stamp) {
      // Perforation: punched semicircles, cut out of the stamp's own
      // layer only (not the scene behind it).
      canvas.saveLayer(body.inflate(4), ui.Paint());
      canvas.drawRect(body, ui.Paint()..color = const ui.Color(0xFFFFFAF2));
      final r = d.w * 0.045;
      const n = 8;
      const m = 10;
      final hole = ui.Paint()..blendMode = ui.BlendMode.dstOut;
      for (var i = 0; i <= n; i++) {
        canvas.drawCircle(ui.Offset(left + i * d.w / n, top), r, hole);
        canvas.drawCircle(ui.Offset(left + i * d.w / n, top + d.h), r, hole);
      }
      for (var i = 0; i <= m; i++) {
        canvas.drawCircle(ui.Offset(left, top + i * d.h / m), r, hole);
        canvas.drawCircle(ui.Offset(left + d.w, top + i * d.h / m), r, hole);
      }
      canvas.restore();
    } else {
      final postcard = style.kind == SkPrintKind.postcard;
      canvas.drawRect(
        body,
        ui.Paint()
          ..shader = ui.Gradient.linear(
            ui.Offset(0, top),
            ui.Offset(0, top + d.h),
            [
              ui.Color(postcard ? 0xFFFBF3E3 : 0xFFFDFBF6),
              ui.Color(postcard ? 0xFFF1E4CB : 0xFFF4EFE6),
            ],
          ),
      );
    }

    photoInto(canvas, photo, window);
    if (style.develop != null) SkDraw.develop(canvas, window, style.develop!);
    if (style.sweep != null) SkDraw.sweep(canvas, window, style.sweep!);
    if (style.light > 0) {
      canvas.drawRect(
        body,
        ui.Paint()
          ..blendMode = ui.BlendMode.screen
          ..color = ui.Color.fromRGBO(255, 240, 207, skSat(style.light)),
      );
    }
    if (lift > 0) {
      final low = ui.Rect.fromLTWH(left, top + d.h * 0.55, d.w, d.h * 0.45);
      canvas.drawRect(
        low,
        ui.Paint()
          ..shader = ui.Gradient.linear(low.topCenter, low.bottomCenter, [
            const ui.Color.fromRGBO(255, 255, 255, 0),
            ui.Color.fromRGBO(255, 248, 230, 0.35 * lift),
          ]),
      );
    }

    final caption = style.caption;
    if (caption != null && style.capP > 0) {
      if (style.kind == SkPrintKind.print) {
        SkText.hand(
          canvas,
          caption,
          0,
          top + d.wy + d.wh + d.w * 0.16,
          math.max(11, d.w * 0.12),
          style.capP,
          color: SkColors.inkSoft,
          // It travels with its print, inside the print's width.
          safe: false,
          maxWidth: d.w * 0.94,
        );
      } else if (style.kind == SkPrintKind.postcard) {
        final size = math.max(11.0, d.w * 0.1);
        final tw = SkText.widthOf(caption, size);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            left + d.wx + 6,
            top + d.h - d.w * 0.2,
            tw + 14,
            d.w * 0.13,
          ),
          ui.Paint()
            ..color = SkColors.cream.withValues(
              alpha: 0.9 * skSat(style.capP * 3),
            ),
        );
        SkText.hand(
          canvas,
          caption,
          left + d.wx + 13,
          top + d.h - d.w * 0.1,
          size,
          style.capP,
          align: ui.TextAlign.left,
          safe: false,
          maxWidth: d.w - d.wx - 20,
        );
      }
    }

    if (style.peg) {
      canvas.drawRect(
        ui.Rect.fromLTWH(-5, top - 10, 10, 20),
        ui.Paint()..color = const ui.Color(0xFFC9A074),
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(-1, top - 10, 2, 20),
        ui.Paint()..color = const ui.Color.fromRGBO(80, 50, 30, 0.6),
      );
    }
    if (layer) canvas.restore();
    canvas.restore();
    return d;
  }

  /// The source rect of a cover crop of an [iw] × [ih] photo into a
  /// [dw] × [dh] window (the engine's `photoInto`): centred horizontally,
  /// biased 40 % from the top vertically, so a crop never zooms in to a
  /// face. At most one axis is cut.
  static ui.Rect coverCrop(double iw, double ih, double dw, double dh) {
    final target = dw / dh;
    if (iw / ih > target) {
      final sw = ih * target;
      return ui.Rect.fromLTWH((iw - sw) / 2, 0, sw, ih);
    }
    final sh = iw / target;
    return ui.Rect.fromLTWH(0, (ih - sh) * 0.4, iw, sh);
  }

  /// [photo] cover-cropped into [window] (warm paper while it loads): the
  /// engine's `photoInto`.
  static void photoInto(ui.Canvas canvas, SkPrintPhoto photo, ui.Rect window) {
    final img = photo.image;
    if (img == null) {
      canvas.drawRect(window, ui.Paint()..color = _paperFallback);
      return;
    }
    SkPhotoMask.current?.add(canvas.getTransform(), window);
    canvas.drawImageRect(
      img,
      coverCrop(
        img.width.toDouble(),
        img.height.toDouble(),
        window.width,
        window.height,
      ),
      window,
      // High: a photo is almost always drawn smaller than it is decoded.
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
  }
}
