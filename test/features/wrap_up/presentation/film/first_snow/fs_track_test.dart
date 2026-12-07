import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/wrap_up_limits.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_music.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_timeline.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_track.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test("runs at the film's own 92 bpm, inside 80–100", () {
    expect(FsTrack.beat.bpm, FsBeat.referenceBpm);
    expect(FsTrack.bpm, inInclusiveRange(80, 100));
  });

  test('the cut is whole bars, longer than the longest film', () {
    final bars = FsTrack.length / (4 * FsTrack.beat.beat);
    expect(bars, closeTo(30, 1e-3));
    expect(FsTrack.length, greaterThan(WrapUpLimits.longestFilmSeconds));
  });

  test('every example on the track ends before it', () {
    for (final name in FsExamples.names) {
      final film = FirstSnowCanvas.filmFor(
        FsExamples.byName(name),
        beat: FsTrack.beat,
      );
      expect(film.timeline.total, lessThanOrEqualTo(FsTrack.length));
    }
  });

  test('one asset: bundled and credited as a placeholder', () {
    expect(File(FsTrack.asset).existsSync(), isTrue);
    final credits = File('assets/audio/CREDITS.md').readAsStringSync();
    expect(credits, contains('first_snow_music_box.m4a'));
    expect(credits, contains('PLACEHOLDER'));
  });

  test('the player plays that one asset', () {
    final player = FsTrack.player() as JustAudioFilmMusicPlayer;
    expect(player.asset, FsTrack.asset);
    unawaited(player.dispose());
  });
}
