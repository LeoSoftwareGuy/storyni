import 'dart:math' as math;

import '../../../domain/entities/wrap_up_first_snow.dart';
import 'first_snow_story.dart';

/// First Snow's beat clock (#508, spec §4): every scene is laid out in
/// beats (halves allowed). It plays on its track's clock (`FsTrack`, 92 bpm).
class FsBeat {
  const FsBeat([this.bpm = referenceBpm]) : assert(bpm > 0, 'bpm: $bpm');

  /// The film's tempo while it has no music.
  static const double referenceBpm = 92;

  /// Export frame rate: an MP4 renders `T = frame / fps`.
  static const int fps = 30;

  final double bpm;

  /// One beat, s.
  double get beat => 60 / bpm;
}

/// One scene on the film's clock.
class FsTimedScene {
  const FsTimedScene(this.index, this.scene, this.start, this.dur);

  final int index;
  final FsScene scene;
  final double start;
  final double dur;

  double get end => start + dur;
}

/// The film's scenes on its clock (#508): each starts where the last
/// ended; the next scene crossfades in over the last half beat of the one
/// before (a sine ease), the film fades up from navy over 0.6 beat and
/// down to it over its last 0.8 beat (the engine's `renderFrame`).
class FsTimeline {
  FsTimeline._(this.scenes, this.total, this.beat);

  factory FsTimeline.forStory(FirstSnowStory story, {FsBeat? beat}) {
    final clock = beat ?? FsBeat(story.bpm);
    final scenes = <FsTimedScene>[];
    var t = 0.0;
    for (final (i, s) in story.scenes.indexed) {
      final dur = s.beats * clock.beat;
      scenes.add(FsTimedScene(i, s, t, dur));
      t += dur;
    }
    return FsTimeline._(scenes, t, clock);
  }

  final List<FsTimedScene> scenes;

  /// The film's length, s.
  final double total;
  final FsBeat beat;

  /// The crossfade into the next scene, s.
  double get crossfade => beat.beat * 0.5;

  /// The engine's `sceneAt`: the scene playing at [t].
  int indexAt(double t) {
    for (var i = scenes.length - 1; i >= 0; i--) {
      if (t >= scenes[i].start) return i;
    }
    return 0;
  }
}

/// Holds a First Snow film to its limit on the player's clock (#508, spec
/// §6.8): 55.5 s for up to 20 film photos (57.6 s when the server used its
/// variety rescue, #544, so the ceiling here), else 75 s
/// (`supabase/functions/generate_wrap_up/first_snow.json`). The server
/// fits the film at its tempo; this re-fits it only when the clock is
/// slower than the one it was cut for. Over the limit, in turn: a line
/// that lengthened its scene gives way (the longest first, never the note
/// page's), then a montage strip goes, then the photo scene showing the
/// fewest photos (never the note page), then the list loses a quest at a
/// time (not-done ones first, the latest first).
abstract final class FsFit {
  static const double maxSeconds = 75;
  static const double shortFilmSeconds = 57.6;
  static const int shortFilmPhotos = 20;

  /// The longest the film may run for [photos] film photos.
  static double limitFor(int photos) =>
      photos <= shortFilmPhotos ? shortFilmSeconds : maxSeconds;

  /// [story]'s length on [beat], s — what the player loops.
  static double measure(FirstSnowStory story, {FsBeat? beat}) =>
      FsTimeline.forStory(story, beat: beat).total;

  /// A scene's beats without its line (the engine's `baseBeats`).
  static double baseBeats(FsScene s, int quests) => switch (s.type) {
    WrapUpFsSceneType.opening => 8,
    WrapUpFsSceneType.list => 3 + 1.5 * quests,
    WrapUpFsSceneType.snowday => 3,
    WrapUpFsSceneType.footprints => 4,
    WrapUpFsSceneType.hero => 7,
    WrapUpFsSceneType.frozen => 6,
    WrapUpFsSceneType.pair => 7,
    WrapUpFsSceneType.scattered => 3.0 + s.photos.length,
    WrapUpFsSceneType.icicle => 2.5 + 1.25 * s.photos.length,
    // v2 (#544): 2 + (n + 5) · step, step 0.5 b from 5 photos, else 0.75 b.
    WrapUpFsSceneType.strip =>
      2 + (s.photos.length + 5) * (s.photos.length >= 5 ? 0.5 : 0.75),
    WrapUpFsSceneType.window => 2.5 + 1.25 * s.photos.length,
    WrapUpFsSceneType.warm => 3 + 1.4 * s.photos.length,
    WrapUpFsSceneType.note => 7,
    WrapUpFsSceneType.finale => 9,
    WrapUpFsSceneType.ending => 7,
  };

  static const _photoScenes = {
    WrapUpFsSceneType.hero,
    WrapUpFsSceneType.frozen,
    WrapUpFsSceneType.pair,
    WrapUpFsSceneType.scattered,
    WrapUpFsSceneType.icicle,
    WrapUpFsSceneType.strip,
    WrapUpFsSceneType.window,
    WrapUpFsSceneType.warm,
  };

  /// [story] held to its limit on [beat].
  static FirstSnowStory toLimit(FirstSnowStory story, {FsBeat? beat}) {
    final clock = beat ?? FsBeat(story.bpm);
    final max = limitFor(story.finalePhotos.length);
    var list = [...story.scenes];
    var quests = [...story.quests];
    double total() => list.fold<double>(0, (n, s) => n + s.beats) * clock.beat;
    if (total() <= max + 1e-9) return story;

    // 1. Lines that lengthened their scene, the longest stretch first.
    while (total() > max + 1e-9) {
      var best = -1;
      var gain = 0.0;
      for (final (i, s) in list.indexed) {
        if (s.line == null || s.type == WrapUpFsSceneType.note) continue;
        final g = s.beats - math.max(baseBeats(s, quests.length), 1);
        if (g > gain) {
          gain = g;
          best = i;
        }
      }
      if (best < 0) break;
      final s = list[best];
      list[best] = s.copyWith(
        line: () => null,
        beats: math.max(baseBeats(s, quests.length), 1),
      );
    }
    // 2. Montage strips, then the photo scene with the fewest photos.
    while (total() > max + 1e-9) {
      var k = list.indexWhere((s) => s.montage);
      if (k < 0) {
        final photoScenes = [
          for (final (i, s) in list.indexed)
            if (_photoScenes.contains(s.type)) i,
        ];
        if (photoScenes.length <= 1) break;
        photoScenes.sort(
          (a, b) => list[a].photos.length.compareTo(list[b].photos.length),
        );
        k = photoScenes.first;
      }
      list.removeAt(k);
    }
    // 3. The list, a quest at a time.
    while (total() > max + 1e-9) {
      final i = list.indexWhere((s) => s.type == WrapUpFsSceneType.list);
      if (i < 0) break;
      if (quests.length <= 1) {
        list.removeAt(i);
        quests = [];
        break;
      }
      var q = quests.lastIndexWhere((q) => !q.done);
      if (q < 0) q = quests.length - 1;
      quests.removeAt(q);
      list[i] = list[i].copyWith(beats: baseBeats(list[i], quests.length));
    }
    return story.withScenes(list, quests: quests);
  }
}
