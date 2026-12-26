// The films' memory check (#634): plays one template's sample film in the
// iOS Simulator and logs FILMMEM lines (FilmMemoryProbe) while it plays.
//
//   flutter build ios --release -t tool/film_memory_check/main.dart \
//     --dart-define=PLAN_INSPECTOR=true --dart-define=FILM=sunkissed
//   xcrun devicectl device copy to … --source \
//     supabase/functions/generate_wrap_up/sk_examples.json \
//     --destination tmp/sk_examples.json   (Sunkissed's samples)
//   then launch it and copy tmp/filmmem.log back. The Simulator reports no
//   GPU memory, so measure on a phone.
//
// Run by hand, never in CI.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_sunkissed_model.dart';
import 'package:traviato/features/wrap_up/presentation/film/debug/film_memory_probe.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_export_spike.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_frame_source.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_placeholder_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_placeholder_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_story.dart';
import 'package:traviato/l10n/app_localizations.dart';

const _repo = String.fromEnvironment('REPO');
const _film = String.fromEnvironment('FILM', defaultValue: 'sunkissed');
const _plan = String.fromEnvironment('PLAN', defaultValue: 'n30');

/// EXPORT=true saves the film as a video (Save video's export) instead
/// of playing it through: 3 s of playback, then the film holds still
/// behind the export, as behind the save sheet.
const _export = bool.fromEnvironment('EXPORT');

/// KEEP=true leaves the saved video in the app's tmp
/// (film_memory_check.mp4), to copy off the phone.
const _keep = bool.fromEnvironment('KEEP');

/// PHOTOS=covers draws the bundled cover photos (1080–2048 px, real
/// detail) in place of the placeholders, for comparing sharpness.
const _photos = String.fromEnvironment('PHOTOS');

const _covers = [
  'a_frame_cabin', 'autumn_woods', 'birthday', 'canoe', 'cime_mountains', //
  'cultural', 'departure', 'foodie', 'forest_waterfall', 'lago_di_braies',
  'maui', 'mountain_town', 'nightlife', 'picnic_on_the_edge', 'romantic',
  'rooftop_gathering', 'summit_lookout', 'sunset_peaks', 'wedding',
  'wellness',
];

ImageProvider? Function(String id) _photoFor(List<String> ids) {
  if (_photos != 'covers') return NeonPlaceholderPhoto.forIds(ids);
  return (id) {
    final i = ids.indexOf(id);
    if (i < 0) return null;
    return AssetImage(
      'assets/images/covers/${_covers[i % _covers.length]}.jpg',
    );
  };
}

(SkPlan, List<String>) _sunkissed(String name) {
  // On a phone the repo isn't there: the samples are copied into the
  // app's tmp first (devicectl device copy to).
  final inRepo = File(
    '$_repo/supabase/functions/generate_wrap_up/sk_examples.json',
  );
  final file = inRepo.existsSync()
      ? inRepo
      : File('${Directory.systemTemp.path}/sk_examples.json');
  final json = jsonDecode(file.readAsStringSync()) as List;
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

Widget _make() {
  switch (_film) {
    case 'neon_night':
      final nn = NeonNightFixtures.reference;
      return NeonNightCanvas(
        story: nn,
        photo: NeonPlaceholderPhoto.forIds(NeonNightFixtures.photoIds(nn)),
      );
    case 'first_snow':
      final fs = FsExamples.ski;
      return FirstSnowCanvas(
        story: fs,
        photo: FsPlaceholderPhoto.forPhotos(fs.finalePhotos),
      );
    default:
      final (sk, ids) = _sunkissed(_plan);
      for (final sc in sk.scenes) {
        FilmMemoryProbe.note(
          'scene ${sc.type.name} ${sc.start.toStringAsFixed(1)}'
          '–${(sc.start + sc.dur).toStringAsFixed(1)}',
        );
      }
      return SunkissedCanvas(plan: sk, photo: _photoFor(ids));
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FilmMemoryProbe.start(every: const Duration(milliseconds: 500));
  runApp(
    const MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: _Player(),
    ),
  );
}

class _Player extends StatefulWidget {
  const _Player();

  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  Widget? _child;
  final _tap = FilmFrameTap();
  bool _held = false;

  @override
  void initState() {
    super.initState();
    unawaited(_cycle());
  }

  /// Six quiet seconds, the film once through (82 s), then 15 s closed.
  Future<void> _cycle() async {
    await Future<void>.delayed(const Duration(seconds: 6));
    FilmMemoryProbe.mark('film opened');
    setState(() => _child = KeyedSubtree(key: UniqueKey(), child: _make()));
    if (_export) {
      await _saveVideo();
    } else {
      await Future<void>.delayed(const Duration(seconds: 82));
    }
    FilmMemoryProbe.mark('film closed');
    setState(() => _child = null);
    await Future<void>.delayed(const Duration(seconds: 15));
    debugPrint('FILMMEM done');
  }

  Future<void> _saveVideo() async {
    await Future<void>.delayed(const Duration(seconds: 3));
    final source = _tap.current;
    if (source == null) {
      FilmMemoryProbe.note('export: the film offered no frames');
      return;
    }
    setState(() => _held = true);
    final path = '${Directory.systemTemp.path}/film_memory_check.mp4';
    final result = await FilmExportSpike(source).run(
      path: path,
      onProgress: (done, total) {
        if (done % 600 == 0) FilmMemoryProbe.note('export $done / $total');
      },
    );
    FilmMemoryProbe.note(
      'export ${result == null ? 'cancelled' : 'done in ${result.wall}'}',
    );
    final file = File(path);
    if (!_keep && file.existsSync()) file.deleteSync();
    setState(() => _held = false);
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black,
    child: FilmExportScope(
      tap: _tap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TickerMode(enabled: !_held, child: _child ?? const SizedBox()),
          // Something on screen keeps moving while it saves, as Save
          // video's balloon does.
          if (_held) const CircularProgressIndicator(),
        ],
      ),
    ),
  );
}
