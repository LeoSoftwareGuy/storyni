import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_film.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_layers.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_print.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_day.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_sky.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import '../field_notes/fn_test_fonts.dart';
import 'sk_render_helper.dart';

/// The hour that gives each grade (SkGrade.ofHours).
const _hourOf = {
  SkGrade.sunrise: 7.0,
  SkGrade.noon: 12.0,
  SkGrade.golden: 17.5,
  SkGrade.dusk: 20.5,
};

SkSceneSpec _day(SkGrade g, {bool opens = true, double start = 0}) =>
    SkSceneSpec(
      type: SkSceneType.day,
      start: start,
      dur: 7 * SkFrame.beat,
      photos: [
        for (var i = 0; i < 3; i++)
          SkPhoto(
            id: 'p$i',
            orientation: SkOrientation.values[i % 3],
            caption: 'Muttrah',
            hour: _hourOf[g],
          ),
      ],
      day: 5,
      label: opens ? 'Days 5–6' : null,
      title: opens ? 'Bazaar place' : null,
      lines: opens
          ? const ['My friends invited me to their house', 'Habibi in da house']
          : const [],
    );

void main() {
  group('the day page sky (#569)', () {
    test('every grade keeps the spec colours, smooth top to bottom', () {
      for (final g in SkGrade.values) {
        // Neighbouring stops never jump: a smooth gradient, no band.
        for (var k = 1; k < SkSky.stops.length; k++) {
          final a = SkSky.colorAt(g, SkSky.stops[k - 1]);
          final b = SkSky.colorAt(g, SkSky.stops[k]);
          final jump = [
            (a.r - b.r).abs(),
            (a.g - b.g).abs(),
            (a.b - b.b).abs(),
          ].reduce((x, y) => x > y ? x : y);
          expect(jump, lessThan(0.2), reason: '$g at ${SkSky.stops[k]}');
        }
      }
      // Dusk is the darkest at the top, noon the bluest.
      final top = {for (final g in SkGrade.values) g: SkSky.colorAt(g, 0)};
      double lum(ui.Color c) => 0.3 * c.r + 0.59 * c.g + 0.11 * c.b;
      expect(
        SkGrade.values.every(
          (g) => g == SkGrade.dusk || lum(top[g]!) > lum(top[SkGrade.dusk]!),
        ),
        isTrue,
      );
      expect(top[SkGrade.noon]!.b, greaterThan(top[SkGrade.noon]!.r));
    });

    test('noon is clear blue above, warm cream and gold below, never grey', () {
      // Grey: the channels within 0.08 of each other, and not near white.
      bool grey(ui.Color c) {
        final hi = [c.r, c.g, c.b].reduce((a, b) => a > b ? a : b);
        final lo = [c.r, c.g, c.b].reduce((a, b) => a < b ? a : b);
        return hi - lo < 0.08 && hi < 0.9;
      }

      for (var y = 0.0; y <= 1.0001; y += 0.02) {
        expect(grey(SkSky.colorAt(SkGrade.noon, y)), isFalse, reason: '$y');
      }
      final top = SkSky.colorAt(SkGrade.noon, 0);
      expect(top.b - top.r, greaterThan(0.4));
      final horizon = SkSky.colorAt(SkGrade.noon, SkSky.horizon);
      expect(horizon.r, greaterThan(horizon.b + 0.25));
    });

    test('the sun never sits behind the day label, title or lines', () {
      // An opener's words: its short centred label (baseline 0.125), its
      // title (0.2, 54 px) and lines from 0.27 (up to 4 rows), within
      // x 0.13–0.87; a plain page's "Day N · place" at 0.2, full width.
      const zones = [
        ui.Rect.fromLTRB(0.28, 0.09, 0.72, 0.135),
        ui.Rect.fromLTRB(0.13, 0.14, 0.87, 0.40),
        ui.Rect.fromLTRB(0, 0.13, 1, 0.22),
      ];
      for (final g in SkGrade.values) {
        for (var p = 0.0; p <= 1.0001; p += 0.05) {
          final (x, y) = SkSky.sunAt(g, p);
          const rx = SkSky.sunRadius * 1.35;
          const ry = rx * SkFrame.width / SkFrame.height;
          final sun = ui.Rect.fromLTRB(x - rx, y - ry, x + rx, y + ry);
          for (final z in zones) {
            expect(sun.overlaps(z), isFalse, reason: '$g at $p over $z');
          }
        }
      }
    });

    test('grain over the sky is at most 0.05', () {
      expect(SkLayers.grainAlpha(1), lessThanOrEqualTo(0.05));
      expect(SkLayers.grainAlpha(0), SkLayers.frameGrain);
      final day = _day(SkGrade.dusk);
      final hero = SkSceneSpec(
        type: SkSceneType.hero,
        start: day.dur,
        dur: 7 * SkFrame.beat,
        photos: [const SkPhoto(id: 'p9')],
      );
      final plan = SkPlan(scenes: [day, hero], trip: skTestTrip);
      expect(SkFilm.skyShare(plan, day.dur / 2), 1);
      expect(SkFilm.skyShare(plan, day.dur + 3), 0);
      // Eased across the cut.
      final cut = SkFilm.skyShare(plan, day.dur);
      expect(cut, closeTo(0.5, 0.01));
    });

    test('plate 03 is gone: the sky is drawn', () {
      expect(SkPlate.values.map((p) => p.name), isNot(contains('p03')));
    });
  });

  test('the props are baked into their plates: no cut-out files (#594)', () {
    expect(Directory('assets/film/sunkissed/cutouts').existsSync(), isFalse);
  });

  // ── 3× crops of the four grades ─────────────────────────────────────────
  // Skipped unless SK_SKY_DIR is set: renders a day page opener of each
  // grade at an iPhone's 3× (1170 px wide), zoomed in by the camera at its
  // end, and writes `sky_<grade>.png` (the whole 1170 × 2080 frame)
  // there.
  final dir = Platform.environment['SK_SKY_DIR'];
  testWidgets('renders the 3× sky crops', skip: dir == null, (tester) async {
    await loadFieldNotesFonts();
    await tester.runAsync(() async {
      final images = SkTestImages();
      await images.load(_day(SkGrade.noon).photos);
      const k = 1170 / SkFrame.width;
      for (final g in SkGrade.values) {
        final spec = _day(g);
        final plan = SkPlan(scenes: [spec], trip: skTestTrip);
        final rec = ui.PictureRecorder();
        final canvas = ui.Canvas(rec)..scale(k);
        canvas.clipRect(SkFrame.rect);
        SkFilm.paint(canvas, plan, spec.dur * 0.8, images);
        final pic = rec.endRecording();
        final full = await pic.toImage(1170, (SkFrame.height * k).round());
        pic.dispose();
        const crop = ui.Rect.fromLTWH(0, 0, 1170, 2080);
        final out = ui.PictureRecorder();
        ui.Canvas(out).drawImageRect(
          full,
          crop,
          const ui.Rect.fromLTWH(0, 0, 1170, 2080),
          ui.Paint(),
        );
        final img = await out.endRecording().toImage(1170, 2080);
        final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!;
        File('$dir/sky_${g.name}.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes.buffer.asUint8List());
        full.dispose();
        img.dispose();
      }
      images.dispose();
    });
  });
}
