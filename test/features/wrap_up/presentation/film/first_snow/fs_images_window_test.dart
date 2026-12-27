import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_first_snow.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_tokens.dart';

import 'fs_render_helper.dart';
import 'fs_test_fonts.dart';

Future<Uint8List> _rgba(ui.Image image) async =>
    (await image.toByteData())!.buffer.asUint8List();

/// Mean and worst channel difference, in 0–255.
Future<(double, int)> _diff(ui.Image a, ui.Image b) async {
  final x = await _rgba(a);
  final y = await _rgba(b);
  var sum = 0;
  var worst = 0;
  for (var i = 0; i < x.length; i++) {
    if (i % 4 == 3) continue;
    final d = (x[i] - y[i]).abs();
    sum += d;
    worst = math.max(worst, d);
  }
  return (sum / (x.length * 3 / 4), worst);
}

const _covers = [
  'a_frame_cabin', 'autumn_woods', 'birthday', 'canoe', 'cime_mountains', //
  'cultural', 'departure', 'foodie', 'forest_waterfall', 'lago_di_braies',
  'maui', 'mountain_town', 'nightlife', 'picnic_on_the_edge', 'romantic',
  'rooftop_gathering', 'summit_lookout', 'sunset_peaks', 'wedding',
  'wellness',
];

/// Real photos (the bundled covers, 1080–2048 px), so a finale tile drawn
/// from a big decode or its own small one can differ.
ImageProvider? Function(String id) _covered() {
  final ids = <String>[];
  return (id) {
    var i = ids.indexOf(id);
    if (i < 0) {
      i = ids.length;
      ids.add(id);
    }
    return AssetImage(
      'assets/images/covers/${_covers[i % _covers.length]}.jpg',
    );
  };
}

/// Before #642: every photo decoded at once, the finale drawing a photo's
/// scene decode (its largest frame) where it had one.
class _Before implements FsImageSource {
  _Before(this.images);

  final FsImages images;

  @override
  ui.Image? photo(String id) => images.photo(id);

  @override
  ui.Image? finalePhoto(String id) =>
      images.photo(id) ?? images.finalePhoto(id);

  @override
  ui.Image? blurred(String id) => images.blurred(id);

  @override
  ui.Image? plate(FsPlate plate) => images.plate(plate);

  @override
  ui.Image? texture(FsTexture texture) => images.texture(texture);
}

/// First Snow's scene window (#642): only the scenes around the one
/// playing are decoded, and the film looks the same.
void main() {
  setUpAll(loadFirstSnowFonts);

  test('the finale decodes small, larger only for a finale under 12', () {
    final base = FsImages.finaleBoxFor(15);
    expect(FsImages.finaleBoxFor(60), base);
    expect(FsImages.finaleBoxFor(12), base);
    final six = FsImages.finaleBoxFor(6);
    final k = six.at(4 / 3).width / base.at(4 / 3).width;
    // The arms' prints grow from 179 to 265 px; the strays stay.
    expect(k, greaterThan(1.2));
  });

  testWidgets('only the scenes around the one playing are decoded', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final film = await FsRenderedFilm.load(FsExamples.ski, windowed: true);
      try {
        final scenes = film.timeline.scenes;
        final n = scenes.length;
        var fewest = 1 << 30;
        for (final (i, s) in scenes.indexed) {
          await film.images.prepare(s.start + s.dur / 2);
          final want = <String>{
            for (final k in FsImages.windowScenes)
              for (final p in scenes[(i + k) % n].scene.photos)
                scenes[(i + k) % n].scene.type == WrapUpFsSceneType.finale
                    ? 'fin:${p.id}'
                    : p.id,
          };
          expect(film.images.heldPhotos, want, reason: 'scene $i');
          fewest = math.min(fewest, film.images.heldPhotos.length);
        }
        // The 35-photo film never holds every photo at once.
        expect(fewest, lessThan(film.story.finalePhotos.length ~/ 2));
      } finally {
        film.dispose();
      }
    });
  });

  testWidgets('every scene and the finale look the same with the window', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final name in ['ski', 'fifteen_five']) {
        final story = FsExamples.byName(name);
        final photo = _covered();
        final before = await FsRenderedFilm.load(
          story,
          wrap: _Before.new,
          photo: photo,
        );
        final after = await FsRenderedFilm.load(
          story,
          windowed: true,
          photo: photo,
        );
        try {
          for (final s in after.timeline.scenes) {
            final finale = s.scene.type == WrapUpFsSceneType.finale;
            for (final p in finale ? [0.2, 0.5, 0.8, 0.95] : [0.1, 0.5, 0.9]) {
              final t = s.start + s.dur * p;
              await after.images.prepare(t);
              // The saved video's width.
              final a = before.frame(t, width: 1080);
              final b = after.frame(t, width: 1080);
              final (mean, worst) = await _diff(a, b);
              a.dispose();
              b.dispose();
              final what =
                  '$name ${s.scene.type.name} at ${t.toStringAsFixed(2)} s';
              if (finale) {
                if (const bool.fromEnvironment('DIFF')) {
                  // ignore: avoid_print
                  print('$what: $mean $worst');
                }
                expect(mean, lessThan(1.0), reason: '$what: mean $mean');
              } else {
                // Same decodes, the same pixels.
                expect(worst, 0, reason: '$what: worst $worst');
              }
            }
          }
        } finally {
          before.dispose();
          after.dispose();
        }
      }
    });
  });
}
