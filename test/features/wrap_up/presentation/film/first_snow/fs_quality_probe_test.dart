import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_motion.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_quality_probe.dart';

import 'fs_render_helper.dart';
import 'fs_test_fonts.dart';

/// The particle tier is picked once from the device (#544).
void main() {
  setUpAll(loadFirstSnowFonts);
  tearDown(FsQualityProbe.reset);

  testWidgets('the probe frames cover the gusts and the finale, and time', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final film = await FsRenderedFilm.load(FsExamples.ski);
      try {
        final times = FsQualityProbe.probeTimes(
          film.timeline,
          film.painter.plan,
        );
        expect(times, hasLength(12));
        for (final t in times) {
          expect(t, inInclusiveRange(0, film.timeline.total));
        }
        final ms = FsQualityProbe.medianRecordMs(film.painter, film.timeline);
        expect(ms, greaterThan(0));
        expect(ms.isFinite, isTrue);
      } finally {
        film.dispose();
      }
    });
  });

  testWidgets('a debug build is never measured: full tier, and it sticks', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final film = await FsRenderedFilm.load(FsExamples.birthday);
      try {
        expect(
          FsQualityProbe.pick(film.painter, film.timeline),
          FsQuality.full,
        );
        expect(
          FsQualityProbe.pick(film.painter, film.timeline),
          FsQuality.full,
        );
      } finally {
        film.dispose();
      }
    });
  });
}
