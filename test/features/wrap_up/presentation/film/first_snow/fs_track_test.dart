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

  test('the cut is longer than the longest film', () {
    expect(FsTrack.length, greaterThan(WrapUpLimits.longestFilmSeconds));
  });

  test('the music plays at its natural speed at every film tempo', () {
    for (final bpm in [86.0, 88.0, 90.0, 92.0]) {
      expect(FsTrack.speedFor(bpm), 1);
    }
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

  test('one asset: bundled and credited', () {
    expect(File(FsTrack.asset).existsSync(), isTrue);
    final credits = File('assets/audio/CREDITS.md').readAsStringSync();
    expect(credits, contains('first_snow_acoustic_folk.m4a'));
    expect(credits, contains('597954'));
  });

  test('the player plays that one asset', () {
    final player = FsTrack.player() as JustAudioFilmMusicPlayer;
    expect(player.asset, FsTrack.asset);
    unawaited(player.dispose());
  });
}
