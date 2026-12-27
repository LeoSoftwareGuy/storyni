import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_cover_image.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_photos.dart';

const _dir = 'test/features/wrap_up/presentation/film/field_notes/fixtures';

/// Decodes [file] the way the film does: just covering a [side] px square.
Future<ui.Image> _decode(String file, int side) {
  final bytes = File('$_dir/$file').readAsBytesSync();
  final provider = FnImages.sized(
    (_) => MemoryImage(bytes),
    'p',
    FilmCoverBox(Size.square(side.toDouble())),
    1,
  )!;
  final done = Completer<ui.Image>();
  final stream = provider.resolve(ImageConfiguration.empty);
  stream.addListener(
    ImageStreamListener(
      (info, _) => done.complete(info.image),
      onError: (e, s) => done.completeError(e, s),
    ),
  );
  return done.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a portrait stored sideways (EXIF orientation 6) counts as portrait',
    () async {
      // The file's pixels are 60 × 40 (landscape); its EXIF says "turn 90°
      // to show it", so it is shown — and printed — as a 40 × 60 portrait.
      final image = await _decode('sideways_portrait.jpg', 1080);
      expect(image.width < image.height, isTrue);
      expect(fnOrientationOf(image), FnOrientation.portrait);
      // Also when it is decoded smaller than its own size.
      // Covering a 20 px square: 20 wide, 30 tall.
      final small = await _decode('sideways_portrait.jpg', 20);
      expect(small.width, 20);
      expect(small.height, 30);
      expect(fnOrientationOf(small), FnOrientation.portrait);
    },
  );

  test('a plain landscape stays landscape', () async {
    final image = await _decode('landscape.jpg', 1080);
    expect(fnOrientationOf(image), FnOrientation.landscape);
  });

  test('the shape rule: > 1.15 landscape, < 0.87 portrait, else square', () {
    ui.Image sized(int w, int h) {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder);
      return recorder.endRecording().toImageSync(w, h);
    }

    expect(fnOrientationOf(sized(120, 100)), FnOrientation.landscape);
    expect(fnOrientationOf(sized(100, 100)), FnOrientation.square);
    expect(fnOrientationOf(sized(110, 100)), FnOrientation.square);
    expect(fnOrientationOf(sized(80, 100)), FnOrientation.portrait);
    expect(fnOrientationOf(null), FnOrientation.portrait);
  });
}
