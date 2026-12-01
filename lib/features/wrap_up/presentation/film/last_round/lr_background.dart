import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import 'lr_tokens.dart';

/// Last Round's base layer (#476, LAST_ROUND_PHOTO_BG_SPEC.md §2): the
/// bundled bar photo, graded, under a readability overlay. It is static
/// (no Ken Burns): movement comes only from the hand-held drift.
///
/// The photo is anchored to the full frame, so it sits in the same place
/// in every scene; a scene that draws its own band on top clips the
/// background to `0, top, 1080, 1920 − top`. Each `top` is rendered once
/// to an image and cached for the app run.
abstract final class LrBackground {
  static const asset = 'assets/film/last_round/pub_bg.jpg';

  static const double width = 1080;
  static const double height = 1920;

  /// The photo is scaled up about the frame's centre so the hand-held
  /// drift never shows its edge.
  static const double photoScale = 1.04;

  static ui.Image? _photo;
  static Future<ui.Image>? _loadingPhoto;
  static final _cache = <double, ui.Image>{};
  static final _rendering = <double, Future<ui.Image>>{};

  /// The background for [top], once [load] has made it.
  static ui.Image? cached([double top = 0]) => _cache[top];

  /// Decodes the photo (once) and renders the background for [top].
  static Future<ui.Image> load([double top = 0]) =>
      _rendering[top] ??= _photoImage().then((photo) {
        final image = render(photo, top);
        _cache[top] = image;
        return image;
      });

  static Future<ui.Image> _photoImage() =>
      _loadingPhoto ??= rootBundle.load(asset).then((data) async {
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(),
        );
        final frame = await codec.getNextFrame();
        codec.dispose();
        return _photo = frame.image;
      });

  /// The background for [top] as one image: fill, graded photo, overlay.
  static ui.Image render(ui.Image photo, double top) {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder), photo, top);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width.toInt(), height.toInt());
    picture.dispose();
    return image;
  }

  /// Draws the background into a 1080 × 1920 canvas (§2 steps 1–3).
  static void paint(Canvas canvas, ui.Image? photo, double top) {
    final clip = Rect.fromLTWH(0, top, width, height - top);
    canvas
      ..save()
      ..clipRect(clip)
      ..drawRect(clip, Paint()..color = LrColors.base);
    if (photo != null) {
      canvas
        ..save()
        ..translate(width / 2, height / 2 - top)
        ..scale(photoScale)
        ..translate(-width / 2, -height / 2);
      final src = _coverSource(photo);
      canvas
        ..drawImageRect(
          photo,
          src,
          const Rect.fromLTWH(0, 0, width, height),
          Paint()
            ..filterQuality = FilterQuality.medium
            ..colorFilter = ColorFilter.matrix(grade),
        )
        ..restore();
    }
    canvas.translate(0, -top);
    paintOverlay(canvas);
    canvas.restore();
  }

  /// The readability overlay, full frame (§2 step 3), bottom to top: a
  /// vertical darkening, a warm lamp, a vignette.
  static void paintOverlay(Canvas canvas) {
    const frame = Rect.fromLTWH(0, 0, width, height);
    canvas.drawRect(
      frame,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(0, height),
          const [
            Color.fromRGBO(14, 6, 4, .35),
            Color.fromRGBO(14, 6, 4, .15),
            Color.fromRGBO(14, 6, 4, .45),
            Color.fromRGBO(14, 6, 4, .75),
          ],
          const [0, .35, .75, 1],
        ),
    );
    _ellipse(
      canvas,
      centre: const Offset(width * .3, height * .18),
      radii: const Size(width * .7, height * .4),
      colours: const [Color.fromRGBO(255, 160, 70, .22), Color(0x00FFA046)],
      stops: const [0, 1],
    );
    _ellipse(
      canvas,
      centre: const Offset(width / 2, height / 2),
      radii: const Size(width * .9, height * .7),
      colours: const [Color(0x00000000), Color(0x00000000), Color(0x99000000)],
      stops: const [0, .55, 1],
    );
  }

  /// A radial gradient stretched to an ellipse with [radii], over the
  /// whole frame (CSS `radial-gradient(ellipse rx ry at …)`).
  static void _ellipse(
    Canvas canvas, {
    required Offset centre,
    required Size radii,
    required List<Color> colours,
    required List<double> stops,
  }) {
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..scale(1, radii.height / radii.width);
    final r = radii.width;
    canvas
      ..drawRect(
        Rect.fromLTRB(
          -centre.dx,
          -centre.dy * radii.width / radii.height,
          width - centre.dx,
          (height - centre.dy) * radii.width / radii.height,
        ),
        Paint()..shader = ui.Gradient.radial(Offset.zero, r, colours, stops),
      )
      ..restore();
  }

  /// BoxFit.cover, centred.
  static Rect _coverSource(ui.Image photo) {
    final iw = photo.width.toDouble();
    final ih = photo.height.toDouble();
    const aspect = width / height;
    if (iw / ih > aspect) {
      final w = ih * aspect;
      return Rect.fromLTWH((iw - w) / 2, 0, w, ih);
    }
    final h = iw / aspect;
    return Rect.fromLTWH(0, (ih - h) / 2, iw, h);
  }

  /// `saturate(1.05) contrast(1.05) brightness(0.85)` as one colour
  /// matrix (applied in that order).
  static final List<double> grade = _times(
    _brightness(0.85),
    _times(_contrast(1.05), _saturate(1.05)),
  );

  static List<double> _saturate(double s) {
    // The CSS / SVG feColorMatrix saturate.
    final a = [
      0.213 + 0.787 * s, 0.715 - 0.715 * s, 0.072 - 0.072 * s, //
      0.213 - 0.213 * s, 0.715 + 0.285 * s, 0.072 - 0.072 * s,
      0.213 - 0.213 * s, 0.715 - 0.715 * s, 0.072 + 0.928 * s,
    ];
    return [
      a[0], a[1], a[2], 0, 0, //
      a[3], a[4], a[5], 0, 0,
      a[6], a[7], a[8], 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  static List<double> _contrast(double c) {
    final o = 255 * (0.5 - 0.5 * c);
    return [
      c, 0, 0, 0, o, //
      0, c, 0, 0, o,
      0, 0, c, 0, o,
      0, 0, 0, 1, 0,
    ];
  }

  static List<double> _brightness(double b) => [
    b, 0, 0, 0, 0, //
    0, b, 0, 0, 0,
    0, 0, b, 0, 0,
    0, 0, 0, 1, 0,
  ];

  /// [a] after [b], both 4 × 5 colour matrices.
  static List<double> _times(List<double> a, List<double> b) {
    final out = Float64List(20);
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 5; c++) {
        var v = c == 4 ? a[r * 5 + 4] : 0.0;
        for (var k = 0; k < 4; k++) {
          v += a[r * 5 + k] * b[k * 5 + c];
        }
        out[r * 5 + c] = v;
      }
    }
    return out.toList();
  }

  /// The photo, once decoded (tests).
  static ui.Image? get photo => _photo;
}

/// What lies on the table in every scene (the spec's TableDeco, minus the
/// bottle caps and napkins): ring stains, wet spots and a bottle lying at
/// the bottom left, outside the safe zone.
abstract final class LrTableDeco {
  static void paint(Canvas canvas) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = const Color(0x14FFB070);
    for (final (c, r) in const [
      (Offset(150, 1290), 95.0),
      (Offset(860, 1520), 80.0),
      (Offset(420, 1720), 70.0),
      (Offset(960, 1880), 110.0),
    ]) {
      canvas
        ..drawCircle(c, r, ring)
        ..drawCircle(c, r - 9, ring..color = const Color(0x0AFFB070));
      ring.color = const Color(0x14FFB070);
    }
    final wet = Paint()..color = const Color(0x10FFD8A0);
    for (final (c, s) in const [
      (Offset(640, 1380), Size(90, 40)),
      (Offset(260, 1580), Size(60, 26)),
      (Offset(700, 1800), Size(70, 30)),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: c, width: s.width, height: s.height),
        wet,
      );
    }
    _bottle(canvas);
  }

  /// A brown bottle lying across the bottom-left corner, neck in frame.
  static void _bottle(Canvas canvas) {
    canvas
      ..save()
      ..translate(70, 1735)
      ..rotate(-0.55);
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-260, -42, 230, 84),
      const Radius.circular(30),
    );
    final glass = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(0, -42),
        const Offset(0, 42),
        const [Color(0xFF6B3A12), Color(0xFF3A1D08), Color(0xFF1E0E04)],
        const [0, .5, 1],
      );
    canvas
      ..drawRRect(body, glass)
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-40, -20, 130, 40),
          const Radius.circular(14),
        ),
        glass,
      )
      ..drawRect(
        const Rect.fromLTWH(-200, -40, 120, 80),
        Paint()..color = const Color(0xFFB9854A),
      )
      ..drawLine(
        const Offset(-240, -26),
        const Offset(70, -12),
        Paint()
          ..color = const Color(0x55FFE0B0)
          ..strokeWidth = 5,
      )
      ..restore();
  }
}
