// The films' export check (#617): exports every template's sample film to
// an MP4 with the real encoder, in the iOS Simulator. `run.sh` starts it
// and then looks at the videos' pixels (`check_frames.swift`).
//
// Run by hand, never in CI:
//
//   tool/film_export_check/run.sh
//
// The Simulator reads the Sunkissed samples straight from the repo
// (`--dart-define=REPO=…`): they are a server fixture, not an app asset.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_sunkissed_model.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_export_spike.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_frame_source.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_placeholder_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_placeholder_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_placeholder_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_track.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_fixture.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_story.dart';
import 'package:traviato/l10n/app_localizations.dart';

const _repo = String.fromEnvironment('REPO');

/// The Sunkissed sample with [name], with a placeholder photo for each of
/// its photos (so its prints show).
(SkPlan, List<String>) _sunkissed(String name) {
  final json =
      jsonDecode(
            File(
              '$_repo/supabase/functions/generate_wrap_up/sk_examples.json',
            ).readAsStringSync(),
          )
          as List;
  final e = json.cast<Map<String, dynamic>>().firstWhere(
    (e) => e['name'] == name,
  );
  final ids = [
    for (final p in (e['photos'] as List).cast<Map<String, dynamic>>())
      p['id'] as String,
  ];
  final film = parseWrapUpSunkissed({'sunkissed': e['content']})!;
  return (skPlanFromWrapUp(film, available: ids.toSet()), ids);
}

/// Each template's sample film.
Map<String, Widget Function()> _films() {
  final fs = FsExamples.ski;
  final fn = FnExamples.hike;
  final nn = NeonNightFixtures.reference;
  final (sk, skIds) = _sunkissed('n12');
  return {
    'sky_story': () =>
        SkyStoryCanvas(story: SkyStoryFixtures.lisbon, photo: (_) => null),
    'golden_vows': () => GoldenVowsCanvas(story: GoldenVowsFixtures.wedding),
    'neon_night': () => NeonNightCanvas(
      story: nn,
      photo: NeonPlaceholderPhoto.forIds(NeonNightFixtures.photoIds(nn)),
      beat: NeonTrack.beat,
    ),
    'field_notes': () => FieldNotesCanvas(
      story: fn,
      photo: FnPlaceholderPhoto.forPhotos(
        fn.finalePhotos,
        orientationOf: FnExamples.orientationOf,
      ),
    ),
    'first_snow': () => FirstSnowCanvas(
      story: fs,
      photo: FsPlaceholderPhoto.forPhotos(fs.finalePhotos),
    ),
    'sunkissed': () =>
        SunkissedCanvas(plan: sk, photo: NeonPlaceholderPhoto.forIds(skIds)),
  };
}

final _film = ValueNotifier<Widget>(const SizedBox());

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final tap = FilmFrameTap();
  runApp(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: FilmExportScope(
        tap: tap,
        child: ValueListenableBuilder<Widget>(
          valueListenable: _film,
          builder: (_, film, _) => film,
        ),
      ),
    ),
  );
  unawaited(_exportAll(tap));
}

Future<void> _exportAll(FilmFrameTap tap) async {
  // `+` between names: Flutter splits --dart-define values on commas.
  final only = const String.fromEnvironment(
    'ONLY',
  ).split('+').where((s) => s.isNotEmpty).toSet();
  for (final MapEntry(key: name, value: make) in _films().entries) {
    if (only.isNotEmpty && !only.contains(name)) continue;
    _film.value = KeyedSubtree(key: ValueKey(name), child: make());
    FilmFrameSource? source;
    for (var i = 0; i < 600 && source?.template != name; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      source = tap.current;
    }
    if (source == null || source.template != name) {
      debugPrint('FILMCHECK $name failed: the film never offered its frames');
      continue;
    }
    final path = '${Directory.systemTemp.path}/film_check_$name.mp4';
    try {
      final result = await FilmExportSpike(
        source,
        bitrate: 8000000,
      ).run(path: path);
      debugPrint('FILMCHECK $name ok $path');
      debugPrint(
        'FILMCHECK $name ${result?.text.split('\n').where((l) => l.startsWith('Film') || l.startsWith('Bitrate') || l.startsWith('Export') || l.startsWith('Longest')).join(' | ')}',
      );
    } catch (error) {
      debugPrint('FILMCHECK $name failed: $error');
    }
  }
  debugPrint('FILMCHECK done');
}
