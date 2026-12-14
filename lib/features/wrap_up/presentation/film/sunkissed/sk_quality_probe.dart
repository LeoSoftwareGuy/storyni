import 'dart:developer' as developer;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'sk_film.dart';
import 'sk_images.dart';
import 'sk_story.dart';

/// Picks a Sunkissed film's particle tier from the device (#551), **once**,
/// when the film starts — never per frame, so every frame stays a pure
/// function of film time; an MP4 export never asks and always plays the
/// full tier (as First Snow's `FsQualityProbe`, #544).
///
/// It records a dozen of the film's heaviest frames (the splash and flash
/// transitions, the finale and the middle) at full quality, off screen, and
/// takes the median UI-thread time to record one: over [lightAboveMs] the
/// film plays its light tier (the splash ripple once instead of twice, fewer
/// glitter, fireflies and caustics). The threshold is a first guess from a
/// desktop run, tuned on a phone (the median is logged as `SunkissedQuality`).
abstract final class SkQualityProbe {
  /// Median recording time (ms) above which the light tier plays.
  static const double lightAboveMs = 7;

  static const _samples = 12;
  static const _warmUp = 4;

  static bool? _decidedLight;
  static double? _decidedMs;

  /// For tests: forget the decision.
  @visibleForTesting
  static void reset() {
    _decidedLight = null;
    _decidedMs = null;
  }

  /// The tier this device plays, for the Plan inspector (#557): "light"
  /// or "full" with the median it was picked from, else why there's none.
  static String get tierLabel {
    final light = _decidedLight;
    if (light == null) {
      return 'not measured yet (picked when a Sunkissed film starts)';
    }
    final ms = _decidedMs;
    final tier = light ? 'light' : 'full';
    return ms == null
        ? '$tier (debug build: always full)'
        : '$tier (median frame ${ms.toStringAsFixed(2)} ms, light above '
              '${lightAboveMs.toStringAsFixed(0)} ms)';
  }

  /// Whether the device plays the light tier. Debug builds (JIT) can't be
  /// measured and always play the full tier.
  static bool pickLight(SkPlan plan, SkImageSource images) {
    final hit = _decidedLight;
    if (hit != null) return hit;
    if (!kReleaseMode && !kProfileMode) return _decidedLight = false;
    final ms = medianRecordMs(plan, images);
    _decidedMs = ms;
    final light = ms > lightAboveMs;
    developer.log(
      'median frame record ${ms.toStringAsFixed(2)} ms → '
      '${light ? 'light' : 'full'}',
      name: 'SunkissedQuality',
    );
    return _decidedLight = light;
  }

  /// The times that probe the film: the middles of the splash and flash
  /// cuts, the finale's middle, then evenly through the film.
  static List<double> probeTimes(SkPlan plan) {
    final out = <double>[];
    for (final s in plan.scenes) {
      if (s.transitionIn == SkTransitionKind.splash ||
          s.transitionIn == SkTransitionKind.flash) {
        out.add(s.start);
      }
      if (s.type == SkSceneType.finale) out.add(s.start + s.dur * .5);
    }
    for (var i = 1; out.length < _samples; i++) {
      out.add(plan.total * i / (_samples + 1));
    }
    return out.take(_samples).toList();
  }

  /// Median ms the UI thread takes to record one of [probeTimes]' frames
  /// (after a warm-up that builds the caches), at full quality.
  @visibleForTesting
  static double medianRecordMs(SkPlan plan, SkImageSource images) {
    final times = probeTimes(plan);
    double once(double t) {
      final sw = Stopwatch()..start();
      final rec = PictureRecorder();
      SkFilm.paint(Canvas(rec), plan, t, images);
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
