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
// Timing a save (#633): build with --dart-define=EXPORT=true, install,
// unplug the phone, let it cool, open the app; it saves the film and logs
// the export's report (per-frame stages, heat at the start, the slowest
// film seconds) as `report` lines. Plug back in and copy the log.
//
// Run by hand, never in CI.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_sunkissed_model.dart';
import 'package:traviato/features/wrap_up/presentation/film/debug/film_memory_probe.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_export_spike.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_frame_source.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_placeholder_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_fixture.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_story.dart';
import 'package:traviato/features/wrap_up/presentation/widgets/save/film_save_clock.dart';
import 'package:traviato/features/wrap_up/presentation/widgets/save/film_save_path_painter.dart';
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

/// FILM=all with EXPORT=true saves every film in one launch (#633), a
/// minute's rest between them; each report names its film and the heat
/// at its start.
const _allFilms = [
  'neon_night',
  'sunkissed',
  'first_snow',
  'field_notes',
  'golden_vows',
  'sky_story',
];

Widget _make([String film = _film]) {
  switch (film) {
    case 'golden_vows':
      return GoldenVowsCanvas(
        story: GoldenVowsFixtures.wedding,
        photo: _appPhoto,
      );
    case 'field_notes':
      return FieldNotesCanvas(story: FnExamples.roadtrip, photo: _appPhoto);
    case 'sky_story':
      return SkyStoryCanvas(story: _bigSky(), photo: _skyPhoto);
    case 'neon_night':
      final nn = NeonNightFixtures.reference;
      return NeonNightCanvas(
        story: nn,
        photo: _appPhoto,
      );
    case 'first_snow':
      final fs = FsExamples.ski;
      return FirstSnowCanvas(
        story: fs,
        photo: _appPhoto,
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

  /// While saving: the save sheet's balloon and its progress, at 30 frames
  /// a second ([_slowBalloon]) or every frame.
  bool _saving = false;
  bool _slowBalloon = true;
  final _progress = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    unawaited(_cycle());
  }

  /// Six quiet seconds, the film once through (82 s), then 15 s closed.
  Future<void> _cycle() async {
    await Future<void>.delayed(const Duration(seconds: 6));
    // The phone stays awake through every run: a locked phone suspends
    // the app mid-film.
    await WakelockPlus.enable();
    if (_film == 'all') {
      final runs = [
        // Neon Night first, while the phone is coolest, crossed so heat
        // doesn't favour one setting.
        ('neon_night', 4, true),
        ('neon_night', 3, false),
        ('neon_night', 4, false),
        ('neon_night', 3, true),
        for (final film in _allFilms.skip(1)) (film, 4, true),
      ];
      for (final (film, inFlight, slow) in runs) {
        await Future<void>.delayed(const Duration(seconds: 75));
        FilmMemoryProbe.mark('film opened $film · $inFlight in flight');
        setState(
          () => _child = KeyedSubtree(key: UniqueKey(), child: _make(film)),
        );
        await _saveVideo(inFlight: inFlight, slowBalloon: slow);
        FilmMemoryProbe.mark('film closed $film');
        setState(() => _child = null);
      }
      FilmMemoryProbe.note('all done');
      return;
    }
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

  Future<void> _saveVideo({
    int inFlight = FilmExportSpike.defaultInFlight,
    bool slowBalloon = true,
  }) async {
    setState(() {
      _saving = true;
      _slowBalloon = slowBalloon;
    });
    FilmMemoryProbe.note(
      'save: $inFlight in flight · balloon '
      '${slowBalloon ? '${FilmSaveClock.slowRate} fps' : 'every frame'}',
    );
    await Future<void>.delayed(const Duration(seconds: 3));
    final source = _tap.current;
    if (source == null) {
      FilmMemoryProbe.note('export: the film offered no frames');
      return;
    }
    setState(() => _held = true);
    final path = '${Directory.systemTemp.path}/film_memory_check.mp4';
    final result = await FilmExportSpike(source, inFlight: inFlight).run(
      path: path,
      onProgress: (done, total) {
        _progress.value = done / total;
        if (done % 600 == 0) FilmMemoryProbe.note('export $done / $total');
      },
    );
    FilmMemoryProbe.note(
      'export ${result == null ? 'cancelled' : 'done in ${result.wall}'}',
    );
    // The export's own report (#633): per-frame stages, heat at the start
    // and the slowest film seconds.
    if (result != null) {
      for (final line in result.text.split('\n')) {
        FilmMemoryProbe.note('report $line');
      }
      for (final line in result.secondsText.split('\n')) {
        FilmMemoryProbe.note('second $line');
      }
    }
    final file = File(path);
    if (!_keep && file.existsSync()) file.deleteSync();
    _progress.value = 0;
    setState(() {
      _held = false;
      _saving = false;
    });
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
          if (_held && _saving)
            Positioned(
              left: 24,
              right: 24,
              bottom: 80,
              height: 120,
              child: _SaveBalloon(
                key: ValueKey(_slowBalloon),
                slow: _slowBalloon,
                progress: _progress,
              ),
            )
          else if (_held)
            const CircularProgressIndicator(),
        ],
      ),
    ),
  );
}

/// Save video's balloon on its path, as the save sheet draws it (#633).
class _SaveBalloon extends StatefulWidget {
  const _SaveBalloon({required this.slow, required this.progress, super.key});

  final bool slow;
  final ValueListenable<double> progress;

  @override
  State<_SaveBalloon> createState() => _SaveBalloonState();
}

class _SaveBalloonState extends State<_SaveBalloon>
    with SingleTickerProviderStateMixin {
  final _time = ValueNotifier<double>(0);
  late final _clock = FilmSaveClock(this, (t) => _time.value = t);

  @override
  void initState() {
    super.initState();
    _clock
      ..slow = widget.slow
      ..start();
  }

  @override
  void dispose() {
    _clock.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: _time,
    builder: (_, t, _) => CustomPaint(
      size: Size.infinite,
      painter: FilmSavePathPainter(
        FilmSavePathFrame(
          look: FilmSavePathLook.travel,
          progress: widget.progress.value,
          time: t,
          phaseTime: t,
          reduced: false,
        ),
      ),
    ),
  );
}

/// Sky Story at full size: 5 pages of a hero and 4 extras and a mosaic of
/// 116 photos, every id its own photo (drawn from the bundled covers).
SkyStory _bigSky() {
  final base = SkyStoryFixtures.lisbon;
  var n = 0;
  String id() => 'p${n++}';
  return SkyStory(
    title: base.title,
    startDate: DateTime(2026, 6, 12),
    endDate: DateTime(2026, 6, 16),
    names: base.names,
    momentCount: 240,
    mosaicPhotoIds: [for (var i = 0; i < 116; i++) 'm$i'],
    pages: [
      for (var d = 0; d < 5; d++)
        SkyPage(
          firstDay: d + 1,
          date: DateTime(2026, 6, 12 + d),
          photoCount: 30,
          headline: base.pages[d % base.pages.length].headline,
          hero: SkyPhoto(id: id(), place: 'Alfama'),
          extras: [for (var e = 0; e < 4; e++) SkyPhoto(id: id())],
          note: base.pages[d % base.pages.length].note,
          signature: base.pages[d % base.pages.length].signature,
        ),
    ],
  );
}

ImageProvider? _skyPhoto(String id) {
  final i = int.parse(id.substring(1)) + (id.startsWith('m') ? 7 : 0);
  return _DistinctAsset(
    'assets/images/covers/${_covers[i % _covers.length]}.jpg',
    id,
  );
}

/// Each id its own bundled cover, as stored: the app hands every film the
/// stored photo, which sizes its own decode (`WrapUpFilmPhoto.sourceFor`,
/// #639).
ImageProvider? _appPhoto(String id) => _DistinctAsset(
  'assets/images/covers/${_covers[id.hashCode.abs() % _covers.length]}.jpg',
  id,
);

/// A bundled asset under its own key, so each id decodes on its own as a
/// real memory's photos would.
class _DistinctAsset extends ImageProvider<_DistinctAsset> {
  const _DistinctAsset(this.asset, this.id);

  final String asset;
  final String id;

  @override
  Future<_DistinctAsset> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _DistinctAsset key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: rootBundle.loadBuffer(asset).then(decode),
    scale: 1,
  );

  @override
  bool operator ==(Object other) =>
      other is _DistinctAsset && other.id == id && other.asset == asset;

  @override
  int get hashCode => Object.hash(asset, id);
}
