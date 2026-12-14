import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_first_snow.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples_data.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_timeline.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_track.dart';

void main() {
  const server = 'supabase/functions/generate_wrap_up';

  test("the app's examples are the server's (fs_examples.json)", () {
    final json = File('$server/fs_examples.json').readAsStringSync();
    expect(jsonDecode(fsExamplesJson), jsonDecode(json));
  });

  test("FsFit's limits are the server's (first_snow.json)", () {
    final c =
        jsonDecode(File('$server/first_snow.json').readAsStringSync()) as Map;
    expect(FsFit.maxSeconds, c['maxSeconds']);
    // The player's ceiling for a short film is the server's limit plus its
    // variety rescue (#544).
    expect(
      FsFit.shortFilmSeconds,
      closeTo(
        (c['shortFilmSeconds'] as num) + (c['varietyRescueSeconds'] as num),
        1e-9,
      ),
    );
    expect(FsFit.shortFilmPhotos, c['shortFilmPhotos']);
    // The track's tempo (and older content's): a film plays at 86–92 bpm
    // (`tempos`, #557) and the track at film bpm / track bpm.
    expect(FsTrack.bpm, c['trackBpm']);
    expect(FsBeat.referenceBpm, c['trackBpm']);
    expect((c['tempos'] as List).last, c['trackBpm']);
  });

  for (final name in FsExamples.names) {
    test("$name plays the spec's length within ±2 s (§6)", () {
      final story = FsExamples.byName(name);
      final film = FirstSnowCanvas.filmFor(story);
      final content = FsExamples.contentOf(name);
      // As the server cut it …
      expect(
        film.timeline.total,
        closeTo((content['seconds'] as num).toDouble(), 0.05),
      );
      // … and as the spec's table says.
      expect(
        film.timeline.total,
        closeTo(FsExamples.specSeconds[name]!, 2),
      );
      expect(
        film.timeline.total,
        lessThanOrEqualTo(FsFit.limitFor(story.finalePhotos.length) + 1e-6),
      );
    });
  }

  test('scenes follow each other; the crossfade is half a beat', () {
    final film = FirstSnowCanvas.filmFor(FsExamples.ski);
    final t = film.timeline;
    expect(t.crossfade, closeTo(t.beat.beat / 2, 1e-9));
    for (var i = 1; i < t.scenes.length; i++) {
      expect(t.scenes[i].start, closeTo(t.scenes[i - 1].end, 1e-9));
    }
    expect(t.scenes.first.scene.type, WrapUpFsSceneType.opening);
    expect(t.scenes.last.scene.type, WrapUpFsSceneType.ending);
    expect(t.indexAt(t.scenes[3].start + 0.01), 3);
  });

  test('a slower clock is fitted back to the limit, scenes trimmed', () {
    final story = FsExamples.norway;
    const slow = FsBeat(70);
    final fitted = FsFit.toLimit(story, beat: slow);
    expect(
      FsFit.measure(fitted, beat: slow),
      lessThanOrEqualTo(FsFit.maxSeconds + 1e-6),
    );
    expect(fitted.scenes.length, lessThanOrEqualTo(story.scenes.length));
    // The frame of the film stays.
    expect(fitted.scenes.first.type, WrapUpFsSceneType.opening);
    expect(fitted.scenes.last.type, WrapUpFsSceneType.ending);
    expect(
      fitted.scenes.where((s) => s.type == WrapUpFsSceneType.finale),
      hasLength(1),
    );
  });

  test('a film on its own clock is never trimmed', () {
    final story = FsExamples.ski;
    expect(FsFit.toLimit(story).scenes, hasLength(story.scenes.length));
  });
}
