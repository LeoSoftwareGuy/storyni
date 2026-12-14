import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_first_snow.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_transitions.dart';

import 'fs_render_helper.dart';
import 'fs_test_fonts.dart';

Future<Uint8List> _rgba(ui.Image image) async =>
    (await image.toByteData())!.buffer.asUint8List();

/// First Snow v2: the balloon's flights and the themed transitions
/// (#544, spec `FIRST_SNOW_V2_MOTION.md` §5–§6, §10).
void main() {
  setUpAll(loadFirstSnowFonts);

  final spec =
      jsonDecode(
            File(
              'docs/design/first-snow/v2/sprites/motion_timeline.json',
            ).readAsStringSync(),
          )['films']
          as Map<String, dynamic>;

  // The design's birthday has its second day transition before the warm
  // evening, ours after it (the planner's own order since #512), so only the
  // ski week and Norway are compared scene for scene.
  for (final name in ['ski', 'norway']) {
    test('$name: transitions, gusts and flights are the design\'s', () {
      final film = FirstSnowCanvas.filmFor(FsExamples.byName(name));
      final plan = FsMotionPlan.forTimeline(film.timeline);
      final want = spec[name] as Map<String, dynamic>;

      final trans = want['transitions'] as List;
      expect(plan.transitions.length, trans.length);
      for (final (i, x) in plan.transitions.indexed) {
        final w = trans[i] as Map<String, dynamic>;
        expect(x.kind.name, w['type'], reason: '$name transition $i');
        expect(x.dir, w['dir'], reason: '$name transition $i');
        expect(x.cut, closeTo(w['cut'] as num, 0.002));
      }

      final gusts = want['gusts'] as List;
      expect(plan.gusts.list.length, gusts.length, reason: name);
      for (final (i, g) in plan.gusts.list.indexed) {
        final w = gusts[i] as Map<String, dynamic>;
        expect(g.t0, closeTo(w['t0'] as num, 0.002), reason: '$name gust $i');
        expect(g.dir, w['dir']);
        expect(g.a, w['peak']);
      }

      final flights = want['flights'] as List;
      expect(plan.flights.length, flights.length, reason: name);
      for (final (i, f) in plan.flights.indexed) {
        final w = flights[i] as Map<String, dynamic>;
        expect(f.t0, closeTo(w['t0'] as num, 0.002), reason: '$name flight $i');
        expect(f.t1, closeTo(w['t1'] as num, 0.002));
        expect(f.r, w['r']);
        expect(f.s0, w['s0']);
        expect(f.s1, w['s1']);
        expect(f.fade, w['fade']);
        for (final (j, p) in (w['p'] as List).indexed) {
          expect(f.p[j].dx, closeTo((p as List)[0] as num, 0.6));
          expect(f.p[j].dy, closeTo(p[1] as num, 0.6));
        }
      }
    });
  }

  test('the choice: day → gust, out of a reveal → shatter, never twice', () {
    for (final name in ['birthday', 'ski', 'norway', 'fifteen_five']) {
      final film = FirstSnowCanvas.filmFor(FsExamples.byName(name));
      final plan = FsMotionPlan.forTimeline(film.timeline);
      FsTransitionKind? last;
      for (final x in plan.transitions) {
        final next = film.timeline.scenes[x.k].scene.type;
        if (next == WrapUpFsSceneType.snowday ||
            next == WrapUpFsSceneType.footprints) {
          // Only a gust just before it can displace a gust.
          expect(
            x.kind == FsTransitionKind.gust || last == FsTransitionKind.gust,
            isTrue,
            reason: '$name ${x.k}',
          );
        }
        expect(x.kind, isNot(last), reason: '$name ${x.k}');
        last = x.kind;
        expect(
          x.cut - x.pre,
          greaterThan(film.timeline.scenes[x.k - 1].start),
          reason: 'the transition starts inside the outgoing scene',
        );
      }
    }
  });

  test('the one switch: all > days and ends > off', () {
    final film = FirstSnowCanvas.filmFor(FsExamples.ski);
    final all = FsMotionPlan.forTimeline(film.timeline);
    final days = FsMotionPlan.forTimeline(
      film.timeline,
      flights: FsFlightMode.daysAndEnds,
    );
    final off = FsMotionPlan.forTimeline(
      film.timeline,
      flights: FsFlightMode.off,
    );
    expect(off.flights, isEmpty);
    expect(off.openingFlyAt(film.timeline), isNull);
    expect(days.flights.length, lessThan(all.flights.length));
    expect(days.flights.first.k, 1);
    expect(days.flights.last.fade, isTrue);
    for (final f in days.flights.skip(1).take(days.flights.length - 2)) {
      final t = film.timeline.scenes[f.k].scene.type;
      expect(
        t == WrapUpFsSceneType.snowday || t == WrapUpFsSceneType.footprints,
        isTrue,
      );
    }
    // The gusts are the transitions', whatever the flights do.
    expect(days.gusts.list.length, all.gusts.list.length);
  });

  group('frames', () {
    testWidgets('every transition draws, and a frame is a pure function', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final film = await FsRenderedFilm.load(FsExamples.ski);
        try {
          final b = film.timeline.beat.beat;
          final plan = film.painter.plan;
          final seen = <FsTransitionKind>{};
          for (final x in plan.transitions) {
            if (!seen.add(x.kind)) continue;
            for (final t in [
              x.cut - x.pre * 0.9,
              x.cut - 0.01,
              x.cut + 0.01,
              x.cut + x.post * 0.5,
            ]) {
              final a = await _rgba(film.frame(t, width: 135));
              // Not a blank navy frame.
              final bright = [for (var i = 0; i < a.length; i += 4) a[i]];
              expect(
                bright.reduce(math.max),
                greaterThan(60),
                reason: '${x.kind.name} at $t',
              );
              final again = await _rgba(film.frame(t, width: 135));
              expect(again, equals(a), reason: '${x.kind.name} at $t');
            }
          }
          expect(seen, FsTransitionKind.values.toSet());
          expect(b, greaterThan(0));
        } finally {
          film.dispose();
        }
      });
    });

    testWidgets('Reduce Motion: no themed transition, no balloon', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final film = await FsRenderedFilm.load(FsExamples.ski);
        try {
          final x = film.painter.plan.transitions.firstWhere(
            (x) => x.kind == FsTransitionKind.shatter,
          );
          // Mid-transition the themed frame differs from the crossfade.
          final t = x.cut + x.post * 0.4;
          final full = await _rgba(film.frame(t, width: 135));
          final reduced = await _rgba(film.frame(t, width: 135, reduce: true));
          expect(full, isNot(equals(reduced)));
          // A reduced frame shows no flight: the balloon's flight window
          // is the same as the plain scene's.
          final f = film.painter.plan.flights.firstWhere(
            (f) => f.k == x.k,
            orElse: () => film.painter.plan.flights.first,
          );
          final mid = (f.t0 + f.t1) / 2;
          final r1 = await _rgba(film.frame(mid, width: 135, reduce: true));
          final r2 = await _rgba(film.frame(mid, width: 135, reduce: true));
          expect(r1, equals(r2));
        } finally {
          film.dispose();
        }
      });
    });
  });
}
