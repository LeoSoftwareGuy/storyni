import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_first_snow.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_motion.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_timeline.dart';

import 'fs_render_helper.dart';
import 'fs_test_fonts.dart';

Future<Uint8List> _rgba(ui.Image image) async =>
    (await image.toByteData())!.buffer.asUint8List();

/// First Snow v2 motion (#544, spec `FIRST_SNOW_V2_MOTION.md` §2–§4, §8).
void main() {
  setUpAll(loadFirstSnowFonts);

  test('the particle tier scales counts, never below one', () {
    expect(FsQuality.full.count(90), 90);
    expect(FsQuality.light.count(90), lessThan(90));
    expect(FsQuality.light.count(1), 1);
  });

  group('beat clock', () {
    const b = 60 / 92;

    test('an accent after every beat, a bigger one on beat 1 of a bar', () {
      expect(FsPulse.pulse(0, b), closeTo(1, 1e-3));
      expect(FsPulse.pulse(b * 0.5, b), closeTo(math.exp(-2.5), 1e-3));
      // Just before the next beat it has decayed; on it, it fires again.
      expect(FsPulse.pulse(b * 0.99, b), lessThan(0.01));
      expect(FsPulse.pulse(b * 2, b), closeTo(1, 1e-3));
      expect(FsPulse.bar(0, b), closeTo(1, 1e-3));
      expect(FsPulse.bar(b, b), 0);
      expect(FsPulse.bar(4 * b, b), closeTo(1, 1e-3));
    });
  });

  group('gusts', () {
    test('the wind is the closed-form integral of a sin² bump', () {
      const g = FsGust(2, 1.5, 1, 520);
      const gusts = FsGusts([g]);
      expect(gusts.windX(1.9), 0);
      // After the gust: dir · A · d / 2 px, however it is sampled.
      expect(gusts.windX(3.5), closeTo(520 * 1.5 / 2, 1e-6));
      expect(gusts.windX(10), closeTo(520 * 1.5 / 2, 1e-6));
      // It only ever grows while blowing.
      var last = 0.0;
      for (var t = 2.0; t <= 3.5; t += 0.05) {
        final x = gusts.windX(t);
        expect(x, greaterThanOrEqualTo(last));
        last = x;
      }
      expect(gusts.env(2.75)!.e, closeTo(1, 1e-9));
      expect(gusts.env(1.9), isNull);
      expect(gusts.env(3.6), isNull);
    });

    test('they start on a downbeat, last 2 beats, are seeded and sparse', () {
      const b = 60 / 92;
      final a = FsGusts.forFilm(total: 75, beat: b);
      final again = FsGusts.forFilm(total: 75, beat: b);
      expect(a.list.length, again.list.length);
      expect(a.list, isNotEmpty);
      for (final g in a.list) {
        expect(g.t0 / (4 * b), closeTo((g.t0 / (4 * b)).roundToDouble(), 1e-9));
        expect(g.d, closeTo(2 * b, 1e-9));
        expect(g.a, 520);
      }
      // About 30 % of the bars.
      final bars = (75 / (4 * b)).floor() - 1;
      expect(a.list.length / bars, inInclusiveRange(0.1, 0.55));
    });
  });

  group('camera', () {
    test('every scene has its start and end (§4), eased', () {
      const b = 60 / 92;
      // The hero pulls back from 1.16 to 1.06.
      final s = FsCamera.of(WrapUpFsSceneType.hero, 0, 7 * b, 0.1, b);
      final e = FsCamera.of(WrapUpFsSceneType.hero, 7 * b, 7 * b, 1.3, b);
      expect(s.s, closeTo(1.16, 0.01));
      expect(e.s, closeTo(1.06, 1e-9));
      expect(s.y, closeTo(30, 0.5));
      expect(e.y, closeTo(0, 1e-9));
      final mid = FsCamera.of(WrapUpFsSceneType.hero, 3.5 * b, 7 * b, 3, b);
      expect(mid.s, closeTo(1.11, 0.01));
    });

    test('a bar bump adds 0.8 % on beat 1 of a bar only', () {
      const b = 60 / 92;
      final on = FsCamera.of(WrapUpFsSceneType.list, 1, 5, 0, b);
      final off = FsCamera.of(WrapUpFsSceneType.list, 1, 5, b, b);
      expect(on.s / off.s, closeTo(1.008, 1e-3));
    });

    test('every scene type has a camera that never shows a plate edge', () {
      // A pan stays inside (s − 1) · W / 2.
      for (final type in WrapUpFsSceneType.values) {
        for (final u in [0.0, 0.25, 0.5, 0.75, 1.0]) {
          final c = FsCamera.of(type, u * 10, 10, 1, 1);
          expect(c.x.abs(), lessThanOrEqualTo((c.s - 1) * 1080 / 2));
          expect(c.y.abs(), lessThanOrEqualTo((c.s - 1) * 1920 / 2 + 1e-9));
        }
      }
    });
  });

  group('film strip length (§8, step changed by Leo)', () {
    FsScene strip(int n) => FsScene(
      type: WrapUpFsSceneType.strip,
      beats: 1,
      photos: [for (var i = 0; i < n; i++) FsPhoto(id: 's$i')],
    );

    test('2 + (n + 5) · step: 0.75 b for 3–4 photos, 0.5 b from 5', () {
      expect(FsFit.baseBeats(strip(3), 0), 8);
      expect(FsFit.baseBeats(strip(4), 0), 8.75);
      expect(FsFit.baseBeats(strip(5), 0), 7);
      expect(FsFit.baseBeats(strip(9), 0), 9);
      expect(FsFit.baseBeats(strip(15), 0), 12);
    });
  });

  group('frames', () {
    testWidgets('something always moves: no still stretch beyond ~2 s', (
      tester,
    ) async {
      await tester.runAsync(() async {
        for (final name in ['birthday', 'ski']) {
          final film = await FsRenderedFilm.load(FsExamples.byName(name));
          try {
            final b = film.timeline.beat.beat;
            var stillSince = -1.0;
            var longest = 0.0;
            // Past the fade-up from navy and before the fade-out.
            for (var t = 0.8 * b; t < film.timeline.total - 1.5; t += 0.25) {
              final a = await _rgba(film.frame(t, width: 135));
              final c = await _rgba(film.frame(t + 0.1, width: 135));
              var moved = 0;
              for (var i = 0; i < a.length; i += 4) {
                if ((a[i] - c[i]).abs() > 16) moved++;
              }
              final share = moved / (a.length / 4);
              if (share < 0.005) {
                stillSince = stillSince < 0 ? t : stillSince;
                longest = math.max(longest, t - stillSince + 0.25);
              } else {
                stillSince = -1;
              }
            }
            // 1.5 s in PR A; the ski week's list now has a 1.75 s calm tail
            // before the balloon's flight and the gust build up (#544 B).
            expect(longest, lessThanOrEqualTo(2), reason: name);
          } finally {
            film.dispose();
          }
        }
      });
    });

    testWidgets('reduce motion: the scenes fall back to v1 (no camera)', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final film = await FsRenderedFilm.load(FsExamples.ski);
        try {
          // Two instants of the day transition a beat apart: v2 moves the
          // camera and stamps footsteps; reduced, the plate is still apart
          // from the trail.
          final day = film.timeline.scenes.firstWhere(
            (s) => s.scene.type == WrapUpFsSceneType.snowday,
          );
          final t = day.start + 0.2 * film.timeline.beat.beat;
          final full = await _rgba(film.frame(t));
          final reduced = await _rgba(film.frame(t, reduce: true));
          expect(full, isNot(equals(reduced)));
        } finally {
          film.dispose();
        }
      });
    });
  });
}
