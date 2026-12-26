import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../../../../core/config/film_debug_flags.dart';
import '../export/film_video_encoder.dart';

/// Decoded image bytes the films hold, by group (#634): each film's image
/// sources add what they decode and take it back when they let it go.
abstract final class FilmImageBytes {
  static final _bytes = <String, int>{};

  static void add(String group, int bytes) =>
      _bytes.update(group, (b) => b + bytes, ifAbsent: () => bytes);

  static void remove(String group, int bytes) =>
      _bytes.update(group, (b) => b - bytes, ifAbsent: () => -bytes);

  /// Every group's bytes, the biggest first.
  static List<MapEntry<String, int>> get groups =>
      _bytes.entries.where((e) => e.value != 0).toList()
        ..sort((a, b) => b.value.compareTo(a.value));

  static int get total => _bytes.values.fold(0, (a, b) => a + b);

  @visibleForTesting
  static void reset() => _bytes.clear();
}

/// In Plan inspector builds, logs the app's memory every 2 s (#634): its
/// footprint (what Xcode's memory gauge shows), the peak, the films'
/// decoded images by group and Flutter's image cache, as one `FILMMEM`
/// line, read from the phone's console.
abstract final class FilmMemoryProbe {
  static Timer? _timer;
  static double _peak = 0;

  static void start() {
    if (!hasPlanInspector || _timer != null) return;
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _sample());
  }

  /// Marks a moment in the log (a film opened, an export started).
  static void mark(String what) {
    if (_timer == null) return;
    debugPrint('FILMMEM mark $what');
    unawaited(_sample());
  }

  static Future<void> _sample() async {
    final double mb;
    try {
      mb = (await const FilmVideoEncoder().deviceState()).memoryMb;
    } catch (_) {
      return;
    }
    if (mb > _peak) _peak = mb;
    final cache = PaintingBinding.instance.imageCache;
    String m(int bytes) => (bytes / 1e6).toStringAsFixed(0);
    final groups = [
      for (final e in FilmImageBytes.groups) '${e.key} ${m(e.value)}',
    ].join(' · ');
    debugPrint(
      'FILMMEM footprint ${mb.toStringAsFixed(0)} · peak '
      '${_peak.toStringAsFixed(0)} · film images '
      '${m(FilmImageBytes.total)} ($groups) · image cache '
      '${m(cache.currentSizeBytes)} in ${cache.currentSize} + '
      '${cache.liveImageCount} live',
    );
  }
}
