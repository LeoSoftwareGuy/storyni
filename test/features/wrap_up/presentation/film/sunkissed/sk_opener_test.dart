import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_print.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scenes.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_text.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import 'sk_render_helper.dart';

// #559: a day page opens its chapter — the day, a title of its notes and
// up to 2 lines — inside the safe area and clear of every print, at the
// fewest and the most photos each page takes (day 1–3, route 2–4).
//
// SK_FRAMES=<dir> also writes the frames as PNGs (the PR's attachments).
void main() {
  setUpAll(loadSkFonts);

  const title = 'Latgest candellier in the world';
  const lines = [
    'Today we decided to go visit the body shop.',
    'We went to this small place we would never go',
  ];

  List<SkPhoto> photos(int n, SkOrientation o) => [
    for (final (i, p) in skTestPhotos(n).indexed)
      SkPhoto(id: 'p$i', orientation: o, caption: p.caption, hour: p.hour),
  ];

  SkSceneSpec spec(SkSceneType type, List<SkPhoto> ps) => SkSceneSpec(
    type: type,
    start: 0,
    dur: type.typicalBeats * SkFrame.beat,
    photos: ps,
    day: 4,
    label: 'Days 4–6',
    title: title,
    lines: lines,
  );

  // A print's on-screen box at rest: its slot's centre, width and turn.
  ui.Rect printBox(SkSceneSpec s, double u, int k) {
    final slot = SkScenes.of(s.type)!.slot(s, u, k)!;
    final d = SkPrintDims.of(s.photos[k].orientation, slot.w, slot.kind);
    final c = math.cos(slot.rot).abs();
    final sn = math.sin(slot.rot).abs();
    final w = d.w * c + d.h * sn;
    final h = d.w * sn + d.h * c;
    return ui.Rect.fromCenter(
      center: ui.Offset(slot.x, slot.y),
      width: w,
      height: h,
    );
  }

  final out = Platform.environment['SK_FRAMES'];

  for (final (type, counts) in [
    (SkSceneType.day, [1, 3]),
    (SkSceneType.route, [2, 4]),
  ]) {
    for (final n in counts) {
      for (final o in [SkOrientation.portrait, SkOrientation.landscape]) {
        testWidgets('${type.name}, $n ${o.name} photos: the opener stays in '
            'the safe area, clear of every print', (tester) async {
          await tester.runAsync(() async {
            final ps = photos(n, o);
            final images = SkTestImages();
            await images.load(ps);
            final s = spec(type, ps);
            final words = [title, ...lines, s.label!];
            for (final f in [0.5, 0.75, 1.0]) {
              final u = s.dur * f;
              SkText.debugDrawn = [];
              final frame = skFrame(images, s, u, width: SkFrame.width);
              final drawn = SkText.debugDrawn!
                  .where((e) => words.any((w) => w.contains(e.$1)))
                  .toList();
              // Every word of the opener is written by then.
              expect(
                drawn.map((e) => e.$1).join(' '),
                allOf(contains('Days 4–6'), contains(title)),
              );
              for (final (text, r) in drawn) {
                expect(
                  r.left,
                  greaterThanOrEqualTo(SkText.safeLeft * SkFrame.width - 0.5),
                  reason: '"$text" from ${r.left}',
                );
                expect(
                  r.right,
                  lessThanOrEqualTo(SkText.safeRight * SkFrame.width + 0.5),
                  reason: '"$text" to ${r.right}',
                );
                expect(r.top, greaterThan(SkFrame.height * 0.05));
                if (type == SkSceneType.route) {
                  expect(r.bottom, lessThan(SkFrame.height * 0.36));
                }
                for (var k = 0; k < n; k++) {
                  final box = printBox(s, u, k);
                  expect(
                    r.overlaps(box),
                    isFalse,
                    reason: '"$text" $r over print $k $box at $f',
                  );
                }
              }
              if (out != null && f == 1.0) {
                final png = await frame.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                File(
                  '$out/sk_opener_${type.name}_${n}_${o.name}.png',
                ).writeAsBytesSync(png!.buffer.asUint8List());
              }
              frame.dispose();
            }
            SkText.debugDrawn = null;
            images.dispose();
          });
        });
      }
    }
  }

  // A page's only line may run to 56 characters (#559), wrapped to 2 rows
  // inside the same band, still clear of the prints.
  for (final (type, n) in [
    (SkSceneType.day, 3),
    (SkSceneType.route, 4),
  ]) {
    testWidgets('${type.name}, $n photos: a sole 56-character line stays '
        'clear of the prints', (tester) async {
      await tester.runAsync(() async {
        final ps = photos(n, SkOrientation.portrait);
        final images = SkTestImages();
        await images.load(ps);
        const sole = 'It is just surreal like really beautiful, all of it.!!';
        final s = SkSceneSpec(
          type: type,
          start: 0,
          dur: type.typicalBeats * SkFrame.beat,
          photos: ps,
          label: 'Day 3',
          title: title,
          lines: const [sole],
        );
        for (final f in [0.5, 1.0]) {
          final u = s.dur * f;
          SkText.debugDrawn = [];
          skFrame(images, s, u, width: SkFrame.width).dispose();
          final rows = SkText.debugDrawn!
              .where((e) => sole.contains(e.$1))
              .toList();
          expect(rows.length, inInclusiveRange(1, 2));
          for (final (text, r) in rows) {
            for (var k = 0; k < n; k++) {
              expect(r.overlaps(printBox(s, u, k)), isFalse, reason: text);
            }
          }
        }
        SkText.debugDrawn = null;
        images.dispose();
      });
    });
  }

  test('content before #559: the day page keeps "Day N · place"', () {
    const s = SkSceneSpec(type: SkSceneType.day, start: 0, dur: 4);
    expect(s.opens, isFalse);
    expect(
      const SkSceneSpec(
        type: SkSceneType.day,
        start: 0,
        dur: 4,
        lines: ['a b'],
      ).opens,
      isTrue,
    );
  });
}
