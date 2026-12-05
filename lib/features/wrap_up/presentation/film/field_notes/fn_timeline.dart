import 'dart:math' as math;

import '../../../domain/entities/wrap_up_field_notes.dart';
import 'field_notes_story.dart';
import 'fn_motion.dart';

/// Field Notes' beat clock (#494, spec §5): every scene is laid out in
/// beats; a track at another tempo only rescales the film.
class FnBeat {
  const FnBeat([this.bpm = referenceBpm]) : assert(bpm > 0, 'bpm: $bpm');

  /// The reference render's tempo.
  static const double referenceBpm = 96;

  /// Export frame rate.
  static const int fps = 30;

  final double bpm;

  /// One beat, s: 0.625 at 96 bpm.
  double get beat => 60 / bpm;

  /// The engine's `beatsFor`: [seconds] rounded up to whole beats.
  int beatsFor(double seconds) => (seconds / beat).ceil();
}

/// One scene on the film's clock.
class FnTimedScene {
  const FnTimedScene(this.index, this.scene, this.start, this.dur);

  final int index;
  final FnScene scene;
  final double start;
  final double dur;

  double get end => start + dur;
}

/// The film's scenes on its clock (#494): each starts where the last
/// ended; the cut between two crossfades for 0.45 s at most (under 0.75 of
/// a beat), the outgoing scene held on its last frame.
class FnTimeline {
  FnTimeline._(this.scenes, this.total, this.beat);

  factory FnTimeline.forStory(FieldNotesStory story, {FnBeat? beat}) {
    final clock = beat ?? FnBeat(story.bpm);
    final scenes = <FnTimedScene>[];
    var t = 0.0;
    for (final (i, s) in story.scenes.indexed) {
      final dur = s.beats * clock.beat;
      scenes.add(FnTimedScene(i, s, t, dur));
      t += dur;
    }
    return FnTimeline._(scenes, t, clock);
  }

  final List<FnTimedScene> scenes;

  /// The film's length, s.
  final double total;
  final FnBeat beat;

  /// The crossfade between scenes, s.
  double get crossfade => math.min(0.45, beat.beat * 0.75);

  /// The engine's `sceneAt`: the scene playing at [t].
  int indexAt(double t) {
    for (var i = scenes.length - 1; i >= 0; i--) {
      if (t >= scenes[i].start) return i;
    }
    return 0;
  }
}

/// Holds a Field Notes film to its length on the player's clock (#494,
/// spec §9) — the engine's fitting, on the beats the server sent: at most
/// min(75 s, 40 s + 0.9 s a photo), at least 46 s for 20 photos or fewer.
/// The server fits the film at 96 bpm; this re-fits it when the track's
/// tempo differs or photos are gone. Over the ceiling, the weakest
/// optional scene goes (never the note page, the blanket board a must, or
/// a day group's last moment), then day transitions and clotheslines
/// shorten; under the floor, the shortest holds stretch.
abstract final class FnFit {
  static const double ceilingSeconds = 75;
  static const double baseSeconds = 40;
  static const double secondsPerPhoto = 0.9;
  static const double floorSeconds = 46;
  static const int floorPhotos = 20;

  /// The longest the film may run for [photos] film photos.
  static double limitFor(int photos) =>
      math.min(ceilingSeconds, baseSeconds + photos * secondsPerPhoto);

  /// The shortest: 46 s for 20 photos or fewer.
  static double floorFor(int photos) =>
      photos <= floorPhotos ? floorSeconds : 0;

  /// [story]'s length on [beat], s — what the player loops.
  static double measure(FieldNotesStory story, {FnBeat? beat}) =>
      FnTimeline.forStory(story, beat: beat).total;

  static const _priority = {
    WrapUpFnSceneType.chapter: 9.0,
    WrapUpFnSceneType.note: 8.0,
    WrapUpFnSceneType.hero: 6.0,
    WrapUpFnSceneType.lake: 6.0,
    WrapUpFnSceneType.specimen: 5.0,
    WrapUpFnSceneType.filmstrip: 4.0,
    WrapUpFnSceneType.campfire: 5.5,
    WrapUpFnSceneType.roll: 6.5,
  };

  /// A scene's priority (the engine's `pr`).
  static double priorityOf(FnScene s) => switch (s.type) {
    WrapUpFnSceneType.specimen => s.must ? 20 : 5 + s.photos.length / 10,
    WrapUpFnSceneType.filmstrip => 4 + s.photos.length / 10,
    WrapUpFnSceneType.hero || WrapUpFnSceneType.lake =>
      (s.photos.first.caption != null || s.line != null ? 6 : 4) +
          s.photos.first.quality,
    _ => _priority[s.type] ?? 0,
  };

  /// The engine's `durOf` for the scenes a merge changes.
  static int beatsOf(FnScene s, FnBeat beat) => switch (s.type) {
    WrapUpFnSceneType.specimen => 4 + (s.photos.length / 2).ceil(),
    WrapUpFnSceneType.filmstrip => s.photos.length <= 3 ? 5 : 6,
    WrapUpFnSceneType.campfire => math.max(
      6,
      beat.beatsFor(FnMotion.readSec(s.line) + 1),
    ),
    // Its caption's reading time, else its line's (#500).
    WrapUpFnSceneType.lake => beat.beatsFor(
      math.max(
        2.8,
        (s.photos.first.caption ?? s.line) == null
            ? 0
            : FnMotion.readSec(s.photos.first.caption ?? s.line) + 0.4,
      ),
    ),
    _ => s.beats,
  };

  /// [story] held to its limits on [beat].
  static FieldNotesStory toLimit(FieldNotesStory story, {FnBeat? beat}) {
    final clock = beat ?? FnBeat(story.bpm);
    final photos = story.finalePhotos.length;
    final max = limitFor(photos);
    final min = floorFor(photos);
    var list = [...story.scenes];
    double total() => list.fold<int>(0, (n, s) => n + s.beats) * clock.beat;
    if (total() <= max + 1e-9 && total() >= min - 1e-9) return story;

    var guard = 0;
    while (total() > max + 1e-9 && guard++ < 200) {
      final counts = <WrapUpFnSceneType, int>{};
      for (final s in list) {
        counts[s.type] = (counts[s.type] ?? 0) + 1;
      }
      final optional = [
        for (final (i, s) in list.indexed)
          if (_priority.containsKey(s.type) &&
              s.type != WrapUpFnSceneType.note &&
              !s.must &&
              list
                      .where(
                        (x) =>
                            x.group == s.group && _priority.containsKey(x.type),
                      )
                      .length >
                  1)
            i,
      ];
      if (optional.isEmpty) {
        final k = list.indexWhere(
          (s) => s.type == WrapUpFnSceneType.daytrans && s.beats > 4,
        );
        final c = k >= 0
            ? k
            : list.indexWhere(
                (s) => s.type == WrapUpFnSceneType.chapter && s.beats > 7,
              );
        if (c < 0) break;
        list[c] = list[c].copyWith(beats: list[c].beats - 1);
        continue;
      }
      double score(int i) =>
          priorityOf(list[i]) - 1.5 * ((counts[list[i].type] ?? 1) - 1);
      optional.sort((a, b) => score(a).compareTo(score(b)));
      list.removeAt(optional.first);
      list = fixRepeats(list, clock);
    }

    guard = 0;
    const stretchable = {
      WrapUpFnSceneType.chapter,
      WrapUpFnSceneType.specimen,
      WrapUpFnSceneType.filmstrip,
      WrapUpFnSceneType.campfire,
      WrapUpFnSceneType.note,
      WrapUpFnSceneType.opening,
      WrapUpFnSceneType.closing,
    };
    while (total() < min - 1e-9 && guard++ < 40) {
      var best = -1;
      for (final (i, s) in list.indexed) {
        if (!stretchable.contains(s.type)) continue;
        if (best < 0 || s.beats < list[best].beats) best = i;
      }
      if (best < 0) break;
      list[best] = list[best].copyWith(beats: list[best].beats + 1);
    }
    return story.withScenes(list);
  }

  /// The engine's `fixRepeats`: never the same scene type twice in a row —
  /// a later scene of the group swaps in, else two strips or boards merge,
  /// two heroes become hero + lake, else the second goes.
  static List<FnScene> fixRepeats(List<FnScene> scenes, FnBeat beat) {
    final l = [...scenes];
    const fixed = {
      WrapUpFnSceneType.daytrans,
      WrapUpFnSceneType.finale,
      WrapUpFnSceneType.closing,
    };
    for (var pass = 0; pass < 4; pass++) {
      for (var i = 1; i < l.length; i++) {
        if (l[i].type != l[i - 1].type) continue;
        var j = -1;
        for (var k = i + 1; k < l.length; k++) {
          final s = l[k];
          if (s.group == l[i].group &&
              s.type != l[i].type &&
              !fixed.contains(s.type) &&
              (k + 1 >= l.length || l[k + 1].type != l[i].type)) {
            j = k;
            break;
          }
        }
        if (j > 0) {
          final t = l[i];
          l[i] = l[j];
          l[j] = t;
          continue;
        }
        final a = l[i - 1];
        final b = l[i];
        if (a.type == WrapUpFnSceneType.filmstrip ||
            a.type == WrapUpFnSceneType.specimen ||
            a.type == WrapUpFnSceneType.campfire) {
          final cap = a.type == WrapUpFnSceneType.filmstrip ? 6 : 8;
          final merged = a.copyWith(
            photos: [...a.photos, ...b.photos].take(cap).toList(),
          );
          l[i - 1] = merged.copyWith(beats: beatsOf(merged, beat));
          l.removeAt(i);
          i--;
          continue;
        }
        if (a.type == WrapUpFnSceneType.hero &&
            b.type == WrapUpFnSceneType.hero) {
          final lake = b.copyWith(type: WrapUpFnSceneType.lake);
          l[i] = lake.copyWith(beats: beatsOf(lake, beat));
          continue;
        }
        if (b.must && !a.must) {
          l.removeAt(i - 1);
          i--;
          continue;
        }
        l.removeAt(i);
        i--;
      }
    }
    return l;
  }
}
