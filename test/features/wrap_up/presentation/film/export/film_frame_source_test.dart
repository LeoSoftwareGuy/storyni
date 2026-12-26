import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_frame_source.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_track.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_music.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_track.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_track.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_track.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_canvas.dart';

import '../sunkissed/sk_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_fixture.dart';
import 'package:traviato/l10n/app_localizations.dart';

FilmFrameSource _source(String template) =>
    FilmFrameSource(template: template, length: 1, paint: (_, _) {});

Widget _film(FilmFrameTap tap, {Key? key}) => Localizations(
  locale: const Locale('en'),
  delegates: AppLocalizations.localizationsDelegates,
  child: FilmExportScope(
    tap: tap,
    child: SkyStoryCanvas(
      key: key,
      story: SkyStoryFixtures.lisbon,
      photo: (_) => null,
    ),
  ),
);

void main() {
  group('FilmFrameTap', () {
    test('holds the last offer until that film withdraws it', () {
      final tap = FilmFrameTap();
      final a = _source('a');
      final b = _source('b');
      tap.offer(a);
      expect(tap.current, a);
      tap.offer(b);
      // An older film going away doesn't take the newer one's frames.
      tap.withdraw(a);
      expect(tap.current, b);
      tap.withdraw(b);
      expect(tap.current, isNull);
    });

    test('every film\'s export track is bundled (#617)', () {
      for (final asset in [
        JustAudioFilmMusicPlayer.skyStoryAsset,
        JustAudioFilmMusicPlayer.goldenVowsAsset,
        NeonTrack.asset,
        FnTrack.asset,
        FsTrack.asset,
        SkTrack.asset,
      ]) {
        expect(File(asset).existsSync(), isTrue, reason: asset);
      }
    });

    test('every bundled film track is AAC at 44.1 kHz (#617)', () {
      final tracks = Directory('assets/audio')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.m4a'))
          .toList();
      expect(tracks, hasLength(greaterThanOrEqualTo(6)));
      for (final track in tracks) {
        expect(_sampleRate(track), 44100, reason: track.path);
      }
    });

    test('a source with no ready future is ready at once', () async {
      await expectLater(_source('a').ready(), completes);
    });
  });

  group('a film under FilmExportScope (#617)', () {
    testWidgets('offers its frames, which paint at any film time', (
      tester,
    ) async {
      final tap = FilmFrameTap();
      await tester.pumpWidget(_film(tap));
      await tester.pump();

      final source = tap.current;
      expect(source, isNotNull);
      expect(source!.template, 'sky_story');
      expect(source.track?.asset, JustAudioFilmMusicPlayer.skyStoryAsset);
      expect(source.track?.speed, 1);
      expect(source.length, greaterThan(10));
      // Its photos aren't awaited here (asset loads don't finish on the
      // test's fake clock); a frame paints placeholders until they're in.

      // Out of order, as a resumed export would: each frame stands alone.
      for (final t in [source.length / 2, 0.0, source.length - 0.01]) {
        final recorder = ui.PictureRecorder();
        source.paintFrame(
          Canvas(recorder, Offset.zero & FilmFrameSource.size),
          t,
        );
        recorder.endRecording().dispose();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('Sunkissed declares its 540 × 960 units', (tester) async {
      final tap = FilmFrameTap();
      await tester.pumpWidget(
        FilmExportScope(
          tap: tap,
          child: SunkissedCanvas(
            plan: SkExample.named('n12').plan,
            photo: (_) => null,
          ),
        ),
      );
      // Its photos and plates never load on the test's clock: the cap.
      await tester.pump(const Duration(seconds: 9));
      await tester.pump();
      final source = tap.current;
      expect(source?.template, 'sunkissed');
      expect(source?.design, const Size(540, 960));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('withdraws them when it goes', (tester) async {
      final tap = FilmFrameTap();
      await tester.pumpWidget(_film(tap));
      await tester.pump();
      expect(tap.current, isNotNull);

      await tester.pumpWidget(const SizedBox());
      expect(tap.current, isNull);
    });

    testWidgets('offers nothing without a scope', (tester) async {
      await tester.pumpWidget(
        Localizations(
          locale: const Locale('en'),
          delegates: AppLocalizations.localizationsDelegates,
          child: SkyStoryCanvas(
            story: SkyStoryFixtures.lisbon,
            photo: (_) => null,
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}

/// The sample rate of an `.m4a` file's first AAC track, from its `mp4a`
/// sample entry (16.16 fixed point after 24 bytes), or null with none.
int? _sampleRate(File file) {
  final bytes = file.readAsBytesSync();
  const tag = [0x6d, 0x70, 0x34, 0x61]; // 'mp4a'
  for (var i = 4; i + 30 < bytes.length; i++) {
    if (bytes[i] == tag[0] &&
        bytes[i + 1] == tag[1] &&
        bytes[i + 2] == tag[2] &&
        bytes[i + 3] == tag[3]) {
      final at = i + 4 + 24;
      return (bytes[at] << 8) | bytes[at + 1];
    }
  }
  return null;
}
