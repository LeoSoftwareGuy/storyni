import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_music.dart';
import 'package:traviato/features/wrap_up/domain/wrap_up_limits.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_fit.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_track.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('runs at 128 bpm: a bar is 1.875 s', () {
    expect(NeonTrack.beat.bpm, 128);
    expect(NeonTrack.beat.bar, closeTo(1.875, 1e-12));
  });

  test('the cut is whole bars, longer than the longest film', () {
    final bars = NeonTrack.length / NeonTrack.beat.bar;
    expect(bars, closeTo(bars.roundToDouble(), 1e-9));
    expect(NeonTrack.length, greaterThan(WrapUpLimits.longestFilmSeconds));
  });

  test('a film fitted to the longest length ends before the track', () {
    final fitted = NnFit.toLongest(NeonNightFixtures.reference);
    expect(
      NnFit.lengthOf(fitted, NeonTrack.beat),
      lessThanOrEqualTo(NeonTrack.length),
    );
  });

  test('one continuous asset: bundled, declared and credited', () {
    expect(File(NeonTrack.asset).existsSync(), isTrue);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('    - assets/audio/\n'));
    expect(pubspec, isNot(contains('assets/audio/neon_night/')));
    final credits = File('assets/audio/CREDITS.md').readAsStringSync();
    expect(credits, contains('neon_night_melodic_techno.m4a'));
    expect(credits, contains('Melodic Techno 04'));
    expect(Directory('assets/audio/neon_night').existsSync(), isFalse);
  });

  test('the player plays that one asset', () {
    final player = NeonTrack.player() as JustAudioFilmMusicPlayer;
    expect(player.asset, NeonTrack.asset);
    unawaited(player.dispose());
  });
}
