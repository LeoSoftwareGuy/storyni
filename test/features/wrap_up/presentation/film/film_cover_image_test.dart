import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_cover_image.dart';

void main() {
  group('the size a photo decodes at', () {
    ({int? w, int? h}) size(int pw, int ph, int bw, int bh) {
      final s = FilmCoverImage.sizeFor(pw, ph, width: bw, height: bh);
      return (w: s.width, h: s.height);
    }

    test('a portrait covers the box by its width', () {
      // 2048 × 2730 into the hero's 958 × 951 (a 1320 px screen).
      expect(size(2048, 2730, 958, 951), (w: 958, h: 1278));
    });

    test('a 16:9 photo covers the box by its height', () {
      // Fitted to 1200 px it was 675 tall, short of 951.
      expect(size(4032, 2268, 958, 951), (w: 1691, h: 951));
    });

    test('a photo smaller than the box is never enlarged', () {
      expect(size(800, 600, 958, 951), (w: null, h: null));
      expect(size(958, 2000, 958, 951), (w: null, h: null));
    });

    test('the decode always covers the box', () {
      for (final (pw, ph) in const [
        (3024, 4032),
        (4032, 3024),
        (1170, 2532),
        (6000, 1500),
        (2000, 2000),
      ]) {
        for (final (bw, bh) in const [(815, 810), (997, 990), (66, 66)]) {
          final s = FilmCoverImage.sizeFor(pw, ph, width: bw, height: bh);
          expect(s.width, greaterThanOrEqualTo(bw), reason: '$pw×$ph');
          expect(s.height, greaterThanOrEqualTo(bh), reason: '$pw×$ph');
          expect(s.width! / s.height!, closeTo(pw / ph, 0.01));
        }
      }
    });
  });

  group('decoding', () {
    Future<ui.Image> png(int w, int h) async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawRect(
        Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        Paint()..color = const Color(0xFF3366AA),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(w, h);
      picture.dispose();
      return image;
    }

    Future<ui.Image> resolve(ImageProvider provider) {
      final done = Completer<ui.Image>();
      final stream = provider.resolve(ImageConfiguration.empty);
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (info, _) {
          stream.removeListener(listener);
          done.complete(info.image);
        },
        onError: (Object e, StackTrace? s) {
          stream.removeListener(listener);
          done.completeError(e, s);
        },
      );
      stream.addListener(listener);
      return done.future;
    }

    testWidgets('a photo decodes just large enough to cover its box', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final source = await png(1600, 900);
        final bytes = await source.toByteData(format: ui.ImageByteFormat.png);
        source.dispose();
        final memory = MemoryImage(bytes!.buffer.asUint8List());
        final image = await resolve(
          FilmCoverImage(memory, width: 400, height: 400),
        );
        expect((image.width, image.height), (712, 400));
        image.dispose();
      });
    });
  });

  test('one cache key per photo and box', () async {
    final a = MemoryImage(Uint8List.fromList(const [1, 2, 3]));
    final b = MemoryImage(Uint8List.fromList(const [4, 5, 6]));
    Future<FilmCoverKey> key(ImageProvider p, int w, int h) =>
        FilmCoverImage(p, width: w, height: h).obtainKey(
          ImageConfiguration.empty,
        );
    expect(await key(a, 10, 20), await key(a, 10, 20));
    expect(await key(a, 10, 20), isNot(await key(a, 10, 21)));
    expect(await key(a, 10, 20), isNot(await key(b, 10, 20)));
  });
}
