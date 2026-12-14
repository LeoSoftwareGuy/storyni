import 'dart:developer' as developer;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'fs_motion.dart';
import 'fs_painter.dart';
import 'fs_timeline.dart';
import 'fs_transitions.dart';

/// Picks a film's particle tier from the device (#544), **once**, when the
/// film starts — never per frame, so every frame stays a pure function of
/// film time. An MP4 export never asks: it always uses [FsQuality.full].
///
/// It records a dozen of the film's heaviest frames (the gust transitions,
/// the finale, the middle) at full quality, off screen, and takes the
/// median time the UI thread needs to record one. A frame must be recorded
/// in under 16.7 ms for 60 fps, and the app, the music and the engine need
/// part of that: over [lightAboveMs] the film plays its light tier.
///
/// The thresholds are a first guess from a desktop run; they are tuned on a
/// phone (the median is logged as `FirstSnowQuality`).
abstract final class FsQualityProbe {
  /// Median recording time (ms) above which the light tier plays.
  static const double lightAboveMs = 7;

  static const _samples = 12;
  static const _warmUp = 4;

  static FsQuality? _decided;

  /// For tests: forget the decision.
  @visibleForTesting
  static void reset() => _decided = null;

  /// The tier for the device. Debug builds (JIT) can't be measured and
  /// always play [FsQuality.full].
  static FsQuality pick(FsFilmPainter painter, FsTimeline timeline) {
    final hit = _decided;
    if (hit != null) return hit;
    if (!kReleaseMode && !kProfileMode) return FsQuality.full;
    final ms = medianRecordMs(painter, timeline);
    final tier = ms > lightAboveMs ? FsQuality.light : FsQuality.full;
    developer.log(
      'median frame record ${ms.toStringAsFixed(2)} ms → ${tier.name}',
      name: 'FirstSnowQuality',
    );
    return _decided = tier;
  }

  /// The times that probe the film: its gust transitions' middles, the
  /// finale's middle, then evenly through the film.
  static List<double> probeTimes(FsTimeline timeline, FsMotionPlan plan) {
    final out = <double>[];
    for (final x in plan.transitions) {
      if (x.kind == FsTransitionKind.gust) out.add(x.cut);
    }
    for (final s in timeline.scenes) {
      if (s.scene.type.name == 'finale') out.add(s.start + s.dur * .5);
    }
    final total = timeline.total;
    for (var i = 1; out.length < _samples; i++) {
      out.add(total * i / (_samples + 1));
    }
    return out.take(_samples).toList();
  }

  /// Median ms the UI thread takes to record one of [probeTimes]' frames
  /// (after a warm-up that builds the caches), at the painter's quality.
  @visibleForTesting
  static double medianRecordMs(FsFilmPainter painter, FsTimeline timeline) {
    final times = probeTimes(timeline, painter.plan);
    double once(double t) {
      final sw = Stopwatch()..start();
      final rec = PictureRecorder();
      painter.paint(Canvas(rec), t);
      rec.endRecording().dispose();
      return sw.elapsedMicroseconds / 1000;
    }

    for (final t in times.take(_warmUp)) {
      once(t);
    }
    final ms = [for (final t in times) once(t)]..sort();
    return ms[ms.length ~/ 2];
  }
}
