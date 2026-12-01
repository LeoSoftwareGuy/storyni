import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'lr_random.dart';

/// A stand-in photo for the debug preview and the tests (#476), like the
/// reference render's: a warm, dark, out-of-focus bar shot with two or
/// three bokeh lights. Never shown for a real memory.
@immutable
class LrPlaceholderPhoto extends ImageProvider<LrPlaceholderPhoto> {
  const LrPlaceholderPhoto(this.index, {this.size = 512});

  final int index;
  final int size;

  static const _lights = [
    Color(0xFFFFB45A),
    Color(0xFFFF7A3A),
    Color(0xFFE0453A),
    Color(0xFFFFD9A0),
    Color(0xFFC86A2A),
  ];

  /// Every photo id in order → its placeholder.
  static ImageProvider? Function(String id) forIds(Iterable<String> ids) {
    final index = {for (final (i, id) in ids.indexed) id: i};
    return (id) {
      final i = index[id];
      return i == null ? null : LrPlaceholderPhoto(i);
    };
  }

  static void paintInto(Canvas canvas, int index, double size) {
    final r = LrRandom(LrSeeds.placeholder(index));
    final rect = Rect.fromLTWH(0, 0, size, size);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size),
          const [Color(0xFF3A1C10), Color(0xFF140805)],
        ),
    );
    final blobs = 2 + (r.next() * 2).floor();
    for (var b = 0; b < blobs; b++) {
      final colour = _lights[(r.next() * _lights.length).floor()];
      final centre = Offset(
        size * (0.2 + 0.6 * r.next()),
        size * (0.2 + 0.6 * r.next()),
      );
      final radius = size * (0.2 + 0.3 * r.next());
      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(
            centre,
            radius,
            [
              colour.withValues(alpha: 0.85),
              colour.withValues(alpha: 0.3),
              colour.withValues(alpha: 0),
            ],
            const [0, 0.45, 1],
          ),
      );
    }
    final spot = Offset(
      size * (.3 + .4 * r.next()),
      size * (.3 + .4 * r.next()),
    );
    canvas.drawCircle(
      spot,
      size * .09,
      Paint()
        ..shader = ui.Gradient.radial(spot, size * .09, const [
          Color(0xCCFFF4E0),
          Color(0x00FFF4E0),
        ]),
    );
  }

  @override
  Future<LrPlaceholderPhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    LrPlaceholderPhoto key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_render(key));

  static Future<ImageInfo> _render(LrPlaceholderPhoto key) async {
    final recorder = ui.PictureRecorder();
    paintInto(Canvas(recorder), key.index, key.size.toDouble());
    final picture = recorder.endRecording();
    final image = await picture.toImage(key.size, key.size);
    picture.dispose();
    return ImageInfo(image: image);
  }

  @override
  bool operator ==(Object other) =>
      other is LrPlaceholderPhoto && other.index == index && other.size == size;

  @override
  int get hashCode => Object.hash(index, size);
}
