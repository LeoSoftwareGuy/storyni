import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'first_snow_story.dart';
import 'fs_random.dart';

/// A stand-in winter photo for the debug preview and the tests (#508): a
/// seeded sky in the photo's time of day's light over snowy ridges and
/// firs, landscape or portrait by its seed. Never shown for a real memory.
@immutable
class FsPlaceholderPhoto extends ImageProvider<FsPlaceholderPhoto> {
  const FsPlaceholderPhoto({required this.id, required this.hour});

  final String id;
  final double hour;

  /// [photos] → their placeholders.
  static ImageProvider? Function(String id) forPhotos(List<FsPhoto> photos) {
    final byId = {
      for (final p in photos)
        p.id: FsPlaceholderPhoto(
          id: p.id,
          hour: (p.takenAt?.hour ?? 12) + (p.takenAt?.minute ?? 0) / 60,
        ),
    };
    return (id) => byId[id];
  }

  bool get portrait => fsRnd([id, 'shape']) < 0.4;

  (int, int) get dims => portrait ? (540, 720) : (720, 540);

  @override
  Future<FsPlaceholderPhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    FsPlaceholderPhoto key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_render(key));

  static Future<ImageInfo> _render(FsPlaceholderPhoto key) async {
    final (w, h) = key.dims;
    final recorder = ui.PictureRecorder();
    key.paintInto(Canvas(recorder), w.toDouble(), h.toDouble());
    final picture = recorder.endRecording();
    final image = await picture.toImage(w, h);
    picture.dispose();
    return ImageInfo(image: image);
  }

  /// The placeholder, drawn into [canvas] at [w] × [h].
  void paintInto(Canvas canvas, double w, double h) {
    final night = hour < 7 || hour >= 18;
    final dusk = !night && hour >= 15;
    final sky = night
        ? const [Color(0xFF0B1630), Color(0xFF2A3F6E)]
        : dusk
        ? const [Color(0xFF3C4F7E), Color(0xFFE6B08E)]
        : const [Color(0xFF8FB2D8), Color(0xFFE4EEF7)];
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h * 0.7), sky),
    );
    final g = fsRng('ph$id');
    for (var k = 0; k < 3; k++) {
      final base = h * (0.48 + k * 0.14);
      final amp = h * (0.12 - k * 0.03);
      final ph = g.next() * 6;
      final f = 1 + g.next() * 2;
      final path = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w + 8; x += 8) {
        path.lineTo(x, base - amp * math.sin(x / w * f * math.pi + ph).abs());
      }
      path
        ..lineTo(w, h)
        ..close();
      final shade = 0.9 - k * 0.12;
      canvas.drawPath(
        path,
        Paint()
          ..color = night
              ? Color.fromRGBO(
                  (110 * shade).round(),
                  (130 * shade).round(),
                  (170 * shade).round(),
                  1,
                )
              : Color.fromRGBO(
                  (235 * shade).round(),
                  (242 * shade).round(),
                  (250 * shade).round(),
                  1,
                ),
      );
    }
    for (var i = 0; i < 9; i++) {
      final x = g.next() * w;
      final th = h * (0.1 + g.next() * 0.14);
      final y = h * (0.82 + g.next() * 0.12);
      canvas.drawPath(
        Path()
          ..moveTo(x, y - th)
          ..lineTo(x + th * 0.22, y)
          ..lineTo(x - th * 0.22, y)
          ..close(),
        Paint()..color = const Color(0xFF2E4A3E),
      );
    }
    if (night || dusk) {
      for (var i = 0; i < 6; i++) {
        canvas.drawCircle(
          Offset(g.next() * w, h * (0.55 + g.next() * 0.3)),
          4 + g.next() * 6,
          Paint()..color = const Color(0xFFFFC27A),
        );
      }
    }
  }

  @override
  bool operator ==(Object other) =>
      other is FsPlaceholderPhoto && other.id == id && other.hour == hour;

  @override
  int get hashCode => Object.hash(id, hour);
}
