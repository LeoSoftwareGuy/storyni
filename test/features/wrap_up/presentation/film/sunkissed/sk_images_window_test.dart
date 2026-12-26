import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/debug/film_memory_probe.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_film.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import 'sk_examples.dart';

/// Records what a frame asks for; has nothing to give.
class _Asked implements SkImageSource {
  final photos = <String>{};
  final plates = <SkPlate>{};

  @override
  ui.Image? photo(String id) {
    photos.add(id);
    return null;
  }

  @override
  ui.Image? plate(SkPlate plate) {
    plates.add(plate);
    return null;
  }

  @override
  ui.Image? sprite(SkSprite sprite) => null;
}

/// The photos and plates [SkImages] keeps decoded around scene [i].
({Set<String> photos, Set<SkPlate> plates}) _window(SkPlan plan, int i) {
  final n = plan.scenes.length;
  final scenes = [
    for (final k in SkImages.windowScenes) plan.scenes[(i + k) % n],
  ];
  return (
    photos: {
      for (final s in scenes)
        for (final p in s.photos) p.id,
    },
    plates: {for (final s in scenes) ?SkImages.plateOf(s.type)},
  );
}

void main() {
  group('Sunkissed decodes only the scenes around the one playing (#634)', () {
    for (final example in SkExample.all()) {
      test('${example.name}: every frame draws only what is decoded', () {
        final plan = example.plan;
        for (var t = 0.0; t < plan.total; t += 0.25) {
          final asked = _Asked();
          final rec = ui.PictureRecorder();
          SkFilm.paint(ui.Canvas(rec), plan, t, asked);
          rec.endRecording().dispose();
          final window = _window(plan, SkImages.sceneAt(plan, t));
          expect(
            window.plates.containsAll(asked.plates),
            isTrue,
            reason:
                'at ${t.toStringAsFixed(2)} s it drew ${asked.plates} '
                'with ${window.plates} decoded',
          );
          expect(
            window.photos.containsAll(asked.photos),
            isTrue,
            reason:
                'at ${t.toStringAsFixed(2)} s it drew '
                '${asked.photos.difference(window.photos)}, not decoded',
          );
        }
      });
    }
  });

  testWidgets('photos and plates outside the window are let go', (
    tester,
  ) async {
    final plan = SkExample.named('n30').plan;
    final png = await tester.runAsync(() async {
      final rec = ui.PictureRecorder();
      ui.Canvas(rec).drawColor(const ui.Color(0xFF336699), ui.BlendMode.src);
      final image = await rec.endRecording().toImage(40, 30);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return bytes!.buffer.asUint8List();
    });
    // A provider of its own for each photo (a MemoryImage is keyed by its
    // bytes).
    final providers = <String, ImageProvider>{};
    ImageProvider photo(String id) =>
        providers[id] ??= MemoryImage(Uint8List.fromList(png!));

    // Real time throughout: decodes started from an image's callback don't
    // run under the test's fake clock.
    await tester.runAsync(() async {
      FilmImageBytes.reset();
      final images = SkImages(
        photo,
        plan: plan,
        photoSide: 64,
        asset: (key) =>
            providers[key] ??= MemoryImage(Uint8List.fromList(png!)),
      );

      await images.prepare(0).timeout(const Duration(seconds: 20));
      final first = _window(plan, 0);
      for (final s in plan.scenes) {
        for (final p in s.photos) {
          expect(
            images.photo(p.id) != null,
            first.photos.contains(p.id),
            reason: p.id,
          );
        }
      }
      for (final plate in SkPlate.values) {
        expect(images.plate(plate) != null, first.plates.contains(plate));
      }
      final bytesAtStart = FilmImageBytes.total;

      // Into the middle of the film: the opening's images are let go.
      final mid = plan.scenes.length ~/ 2;
      await images
          .prepare(plan.scenes[mid].start + 0.1)
          .timeout(const Duration(seconds: 20));
      final later = _window(plan, mid);
      for (final s in plan.scenes) {
        for (final p in s.photos) {
          expect(
            images.photo(p.id) != null,
            later.photos.contains(p.id),
            reason: p.id,
          );
        }
      }
      for (final plate in SkPlate.values) {
        expect(images.plate(plate) != null, later.plates.contains(plate));
      }
      // At most four scenes' plates are ever decoded.
      expect(later.plates.length, lessThanOrEqualTo(4));
      expect(FilmImageBytes.total, greaterThan(0));
      expect(bytesAtStart, greaterThan(0));

      // Save video renders the end while the film waits paused in the
      // middle: the middle stays decoded, so the film plays on at once.
      final last = plan.scenes.length - 1;
      await images
          .prepare(plan.scenes[last].start + 0.1, export: true)
          .timeout(const Duration(seconds: 20));
      final end = _window(plan, last);
      for (final id in {...later.photos, ...end.photos}) {
        expect(images.photo(id), isNotNull, reason: id);
      }
      for (final plate in {...later.plates, ...end.plates}) {
        expect(images.plate(plate), isNotNull, reason: plate.name);
      }
      // The player moves on: what only the export wanted goes.
      await images
          .prepare(plan.scenes[mid].start + 0.2)
          .timeout(const Duration(seconds: 20));
      for (final s in plan.scenes) {
        for (final p in s.photos) {
          expect(
            images.photo(p.id) != null,
            later.photos.contains(p.id),
            reason: p.id,
          );
        }
      }
      images.dispose();
    });
  });
}
