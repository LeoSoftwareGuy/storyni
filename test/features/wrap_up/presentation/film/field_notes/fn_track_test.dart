import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/wrap_up_limits.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_track.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_music.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('runs at 99 bpm, inside the spec\'s 90–110', () {
    expect(FnTrack.beat.bpm, 99);
    expect(FnTrack.bpm, inInclusiveRange(90, 110));
  });

  test('the cut is whole bars, longer than the longest film', () {
    final bars = FnTrack.length / (4 * FnTrack.beat.beat);
    expect(bars, closeTo(33, 1e-9));
    expect(FnTrack.length, greaterThan(WrapUpLimits.longestFilmSeconds));
  });

  test('every example on the track keeps its scenes and ends before it', () {
    for (final name in FnExamples.names) {
      final story = FnExamples.byName(name);
      final film = FieldNotesCanvas.filmFor(story, beat: FnTrack.beat);
      expect(film.story.scenes, hasLength(story.scenes.length), reason: name);
      expect(film.timeline.total, lessThanOrEqualTo(FnTrack.length));
    }
  });

  test('one asset: bundled and credited', () {
    expect(File(FnTrack.asset).existsSync(), isTrue);
    final credits = File('assets/audio/CREDITS.md').readAsStringSync();
    expect(credits, contains('field_notes_folk_hip_hop.m4a'));
    expect(credits, contains('Folk Hip Hop'));
  });

  test('the player plays that one asset', () {
    final player = FnTrack.player() as JustAudioFilmMusicPlayer;
    expect(player.asset, FnTrack.asset);
    unawaited(player.dispose());
  });
}
