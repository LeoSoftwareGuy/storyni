import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import 'lr_props.dart';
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

  /// The background for [top] as one image: fill, graded photo, overlay,
  /// the table's deco.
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
    LrTableDeco.paint(canvas);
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

/// What lies on the table in every scene (`TableDeco`, LAST_ROUND_PHOTO_BG
/// _SPEC §2 step 4: ring stains, wet spots and the lying bottle; no bottle
/// caps or napkins), at the prototype's places. Baked into the cached
/// background.
abstract final class LrTableDeco {
  static const _rings = [
    (190.0, 260.0, 300.0, .5),
    (230.0, 300.0, 210.0, .35),
    (580.0, 190.0, 250.0, .4),
    (70.0, 1090.0, 280.0, .45),
    (120.0, 1720.0, 320.0, .42),
    (600.0, 1740.0, 290.0, .4),
    (990.0, 1320.0, 230.0, .35),
  ];

  static const _wet = [
    (10.0, 1300.0, 180.0, 110.0, -20.0),
    (60.0, 560.0, 120.0, 70.0, 30.0),
    (880.0, 560.0, 160.0, 90.0, 12.0),
    (420.0, 1460.0, 140.0, 80.0, -8.0),
  ];

  static void paint(Canvas canvas) {
    for (final (x, y, d, o) in _rings) {
      LrProps.ring(canvas, Offset(x, y), d, o: o);
    }
    for (final (x, y, w, h, rot) in _wet) {
      _wetSpot(canvas, Rect.fromLTWH(x, y, w, h), rot);
    }
    _bottle(canvas);
  }

  static void _wetSpot(Canvas canvas, Rect r, double rot) {
    canvas
      ..save()
      ..translate(r.center.dx, r.center.dy)
      ..rotate(LrProps.rad(rot));
    final box = Rect.fromCenter(
      center: Offset.zero,
      width: r.width,
      height: r.height,
    );
    final c = Offset(box.left + box.width * .35, box.top + box.height * .3);
    final rx = box.width * .65 * 1.414;
    canvas
      ..save()
      ..clipPath(Path()..addOval(box))
      ..translate(c.dx, c.dy)
      ..scale(1, box.height / box.width)
      ..drawRect(
        Rect.fromCenter(center: Offset.zero, width: 4 * rx, height: 4 * rx),
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            rx,
            const [
              Color.fromRGBO(255, 214, 150, .30),
              Color.fromRGBO(60, 24, 6, .22),
              Color.fromRGBO(20, 8, 2, .28),
            ],
            const [0, .45, 1],
          ),
      )
      ..restore()
      ..drawOval(
        box.deflate(1.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color.fromRGBO(255, 200, 130, .25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      )
      ..restore();
  }

  /// The brown bottle lying across the bottom-left corner (`Bottle` at
  /// (−260, 1720), 520 × 170, turned −28°).
  static void _bottle(Canvas canvas) {
    canvas
      ..save()
      ..translate(-260 + 260, 1720 + 85)
      ..rotate(LrProps.rad(-28))
      ..translate(-260, -85);
    final body = RRect.fromRectAndCorners(
      const Rect.fromLTWH(0, 0, 330, 170),
      topLeft: const Radius.circular(30),
      bottomLeft: const Radius.circular(30),
      topRight: const Radius.circular(60),
      bottomRight: const Radius.circular(60),
    );
    final neck = RRect.fromRectAndCorners(
      const Rect.fromLTWH(310, 50, 190, 70),
      topLeft: const Radius.circular(10),
      bottomLeft: const Radius.circular(10),
      topRight: const Radius.circular(26),
      bottomRight: const Radius.circular(26),
    );
    final shadow = Paint()
      ..color = const Color.fromRGBO(0, 0, 0, .6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
    canvas
      ..drawRRect(body.shift(const Offset(0, 14)), shadow)
      ..drawRRect(neck.shift(const Offset(0, 14)), shadow)
      ..drawRRect(
        body,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            const Offset(0, 170),
            const [
              Color(0xFF3A1E0C),
              Color(0xFF8A4E1E),
              Color(0xFF2A1406),
              Color(0xFF120802),
            ],
            const [0, .3, .6, 1],
          ),
      )
      ..drawRect(
        const Rect.fromLTWH(120, 20, 170, 130),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, 20),
            const Offset(0, 150),
            const [Color(0xD9C9B48A), Color(0xD99C8660)],
          ),
      )
      ..drawRRect(
        neck,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, 50),
            const Offset(0, 120),
            const [Color(0xFF3A1E0C), Color(0xFF9A5A26), Color(0xFF1E0E04)],
            const [0, .35, 1],
          ),
      )
      ..drawRRect(
        RRect.fromLTRBR(30, 30, 490, 40, const Radius.circular(5)),
        Paint()..color = const Color.fromRGBO(255, 220, 170, .35),
      )
      ..restore();
  }
}
