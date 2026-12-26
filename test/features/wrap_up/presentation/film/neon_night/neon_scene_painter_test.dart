import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_scene_painter.dart';

import 'neon_blur_cache_helpers.dart';

void main() {
  /// A photo with detail for the blur to soften: stripes and blocks.
  ui.Image photo() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (var i = 0; i < 40; i++) {
      canvas.drawRect(
        Rect.fromLTWH(i * 30.0, 0, 15, 1600),
        Paint()..color = Color(0xFF000000 | (0x3355AA * (i + 1)) & 0xFFFFFF),
      );
    }
    canvas.drawCircle(
      const Offset(600, 800),
      300,
      Paint()..color = const Color(0xFFFFE070),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(1200, 1600);
    picture.dispose();
    return image;
  }

  test('the Note blurs its photo once', () {
    final image = photo();
    final blurred = NnNoteBackdrop.of(image);
    expect(identical(NnNoteBackdrop.of(image), blurred), isTrue);
    // The frame, bled 60 px, with room for the blur on every side.
    expect(blurred.width, greaterThan(1080 + 120));
    expect(blurred.height, greaterThan(1920 + 120));
    expect(blurred.width - 1200, blurred.height - 2040);
  });

  testWidgets('the blurred backdrop looks as the blurred layer did', (
    tester,
  ) async {
    const frame = Rect.fromLTWH(0, 0, 1080, 1920);
    await tester.runAsync(() async {
      final image = photo();
      for (final scale in const [1.15, 1.11, 1.07]) {
        // The layer before #634.
        final before = await renderNeonFrame((canvas) {
          canvas
            ..saveLayer(
              frame,
              Paint()
                ..color = const Color.fromRGBO(0, 0, 0, 0.9)
                ..imageFilter = ui.ImageFilter.blur(
                  sigmaX: 14,
                  sigmaY: 14,
                  tileMode: TileMode.decal,
                ),
            )
            ..translate(frame.center.dx, frame.center.dy)
            ..scale(scale)
            ..translate(-frame.center.dx, -frame.center.dy);
          neonPaintPhoto(
            canvas,
            image,
            RRect.fromRectAndRadius(frame.inflate(60), Radius.zero),
            brightness: 0.5,
          );
          canvas.restore();
        });
        final blurred = NnNoteBackdrop.of(image);
        final after = await renderNeonFrame((canvas) {
          canvas
            ..save()
            ..clipRect(frame)
            ..translate(frame.center.dx, frame.center.dy)
            ..scale(scale)
            ..drawImage(
              blurred,
              Offset(-blurred.width / 2, -blurred.height / 2),
              Paint()
                ..color = const Color.fromRGBO(0, 0, 0, 0.9)
                ..filterQuality = FilterQuality.medium,
            )
            ..restore();
        });
        // In a 3σ band along the frame's edges, Skia (flutter test) blurred
        // the layer's transparent outside in and darkened them; Impeller,
        // on the phone, drew the bled photo there as the image does.
        final inner = neonFrameDiff(before, after, inset: 45);
        expect(inner.mean, lessThan(1), reason: 'scale $scale');
        expect(inner.over, 0, reason: 'scale $scale');
        expect(
          neonFrameDiff(before, after).mean,
          lessThan(1),
          reason: 'scale $scale',
        );
      }
    });
  });
}
