import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import 'export/film_video_encoder.dart';

/// How much a film draws for its effects: the particles, glitter,
/// fireflies, caustics, ripples and gusts that have a light version.
enum FilmEffects { full, light }

/// Picks the effects a film plays on this phone, from its memory (#634,
/// Leo): under 6 GB of RAM the light effects, else the full ones. Read
/// once at launch, so a frame stays a pure function of film time; the same
/// for every film that has a light version (Sunkissed, First Snow).
///
/// A saved video always draws [export], the full effects, on every phone:
/// it isn't played live, so it may take longer, and quality wins.
///
/// Replaces timing a dozen of the film's heaviest frames at its start
/// (#544, #551): with only its first scenes decoded (#634), later frames
/// timed cheaper than they are.
abstract final class FilmEffectTier {
  /// Below this the light effects play. iPhones report a little under
  /// their nominal RAM (a 6 GB one about 5.5 GiB, a 4 GB one about
  /// 3.7 GiB), so 5 GiB splits "under 6 GB" from "6 GB and up".
  static const lightBelowBytes = 5 * 1024 * 1024 * 1024;

  /// What a saved video draws, whatever the phone.
  static const FilmEffects export = FilmEffects.full;

  static int? _physicalBytes;

  /// Reads the phone's memory once (iOS; elsewhere, or if it fails, the
  /// full effects play).
  static Future<void> load({
    FilmVideoEncoder encoder = const FilmVideoEncoder(),
  }) async {
    try {
      final state = await encoder.deviceState();
      _physicalBytes = state.physicalBytes > 0 ? state.physicalBytes : null;
    } catch (error) {
      // Not iOS, or the channel isn't there: the full effects.
      _physicalBytes = null;
      developer.log('memory unknown: $error', name: 'FilmEffectTier');
    }
    developer.log(label, name: 'FilmEffectTier');
  }

  /// The effects for a phone with [physicalBytes] of RAM (null: unknown).
  static FilmEffects forMemory(int? physicalBytes) =>
      physicalBytes != null &&
          physicalBytes > 0 &&
          physicalBytes < lightBelowBytes
      ? FilmEffects.light
      : FilmEffects.full;

  /// The effects a film plays on screen on this phone.
  static FilmEffects get onScreen => forMemory(_physicalBytes);

  /// Frames a saved video keeps on the GPU at once on a phone with
  /// [physicalBytes] of RAM (#644, Leo): 2 under 6 GB, else 3 (unknown
  /// memory too). Each one holds ~20 MB more while saving, and First Snow
  /// sits near 900 MB at 1 until its scene window (#642).
  static int exportInFlightFor(int? physicalBytes) =>
      forMemory(physicalBytes) == FilmEffects.light ? 2 : 3;

  /// [exportInFlightFor] this phone.
  static int get exportInFlight => exportInFlightFor(_physicalBytes);

  /// Whether the films play their light effects on this phone.
  static bool get light => onScreen == FilmEffects.light;

  /// For the Plan inspector: the tier and the memory it comes from.
  static String get label {
    final bytes = _physicalBytes;
    if (bytes == null) return 'full (memory unknown)';
    final gib = bytes / (1024 * 1024 * 1024);
    return '${onScreen.name} (${gib.toStringAsFixed(1)} GiB of RAM; light '
        'under 5 GiB, a 6 GB phone)';
  }

  /// For tests: the phone's memory, or null for unknown.
  @visibleForTesting
  static set debugPhysicalBytes(int? bytes) => _physicalBytes = bytes;
}
