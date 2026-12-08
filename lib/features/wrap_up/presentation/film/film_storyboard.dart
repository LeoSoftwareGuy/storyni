import '../../domain/entities/wrap_up_field_notes.dart';
import '../../domain/entities/wrap_up_first_snow.dart';
import '../../domain/wrap_up_limits.dart';
import 'field_notes/field_notes_canvas.dart';
import 'field_notes/field_notes_story.dart';
import 'field_notes/fn_timeline.dart';
import 'first_snow/first_snow_canvas.dart';
import 'first_snow/first_snow_story.dart';
import 'first_snow/fs_timeline.dart';
import 'golden_vows/golden_vows_scene_spec.dart';
import 'golden_vows/golden_vows_story.dart';
import 'golden_vows/golden_vows_timeline.dart';
import 'last_round/last_round_canvas.dart';
import 'last_round/last_round_fit.dart';
import 'last_round/last_round_scene_spec.dart';
import 'last_round/last_round_story.dart';
import 'last_round/last_round_timeline.dart';
import 'last_round/lr_track.dart';
import 'neon_night/neon_night_canvas.dart';
import 'neon_night/neon_night_scene_spec.dart';
import 'neon_night/neon_night_story.dart';
import 'neon_night/neon_track.dart';
import 'sky_story/sky_scene_spec.dart';
import 'sky_story/sky_story.dart';
import 'sky_story/sky_story_timeline.dart';

/// A film as it plays, as a Markdown table (#442): one row per scene with
/// its start, length, photos and words, from the same story and timeline
/// the player uses. The Plan inspector copies it, so the user can edit it
/// into a reference storyboard for the film.
abstract final class FilmStoryboard {
  /// Neon Night, on its music's clock.
  static String neonNight(NeonNightStory story, {required String memory}) {
    final timeline = NeonNightCanvas.timelineFor(story, beat: NeonTrack.beat);
    final momentIndex = <int, int>{};
    final rows = <_Row>[
      for (final scene in timeline.scenes)
        switch (scene.spec) {
          NnIgnitionSpec() => _Row(scene.start, scene.duration, 'Ignition'),
          NnPlanSpec() => _Row(
            scene.start,
            scene.duration,
            'Plan',
            words: [
              for (final row in story.plan)
                '${row.time} ${row.item}${row.done ? ' ✓' : ''}',
            ],
          ),
          NnChapterCardSpec(:final chapter, :final zooms) => () {
            final c = story.chapters[chapter];
            return _Row(
              scene.start,
              scene.duration,
              'Ch ${chapter + 1} card · ${c.title} · ${c.from}–${c.to}'
              '${zooms > 0 ? ' · $zooms zoom${zooms == 1 ? '' : 's'}' : ''}',
              photos: [for (final p in c.cardPhotos) _nn(p)],
              words: [?c.note],
            );
          }(),
          NnMomentSpec(:final chapter, :final type) => () {
            final k = momentIndex[chapter] = (momentIndex[chapter] ?? -1) + 1;
            final moments = story.chapters[chapter].moments;
            final moment = k < moments.length ? moments[k] : null;
            return _Row(
              scene.start,
              scene.duration,
              'Ch ${chapter + 1} · ${type.name}',
              photos: [for (final p in moment?.photos ?? const []) _nn(p)],
              words: [
                for (final p in moment?.photos ?? const <NnPhoto>[])
                  ?(p.line ?? p.caption),
              ],
            );
          }(),
          NnNoteSpec() => _Row(
            scene.start,
            scene.duration,
            'Note',
            photos: [if (story.note?.photo case final p?) _nn(p)],
            words: [?story.note?.text],
          ),
          NnFinaleSpec() => _Row(
            scene.start,
            scene.duration,
            'Finale · heart of ${story.heartIds.length}',
            words: [?story.headline],
          ),
          NnEndingSpec() => _Row(scene.start, scene.duration, 'Ending'),
        },
    ];
    // How many of the film's photos a scene shows (#444); the heart
    // shows the rest.
    final inFilm = {
      for (final c in story.chapters)
        for (final p in c.photos) p.id,
    };
    final shown = {
      for (final c in story.chapters) ...[
        for (final p in c.cardPhotos) p.id,
        for (final m in c.moments)
          for (final p in m.photos) p.id,
      ],
      ?story.note?.photo?.id,
    };
    return _table(
      memory: memory,
      film: 'Neon Night',
      total: timeline.total,
      // Neon Night may run to the longest film (#448, #450): its limit,
      // not its photo target.
      target: null,
      rows: rows,
      extra:
          'max ${WrapUpLimits.longestFilmSeconds} s · '
          '${shown.length} / ${inFilm.length} photos shown in scenes',
    );
  }

  /// Last Round (#476), as the player plays it: held to [LrFit]'s limit,
  /// varied so no 3 scenes of a kind follow each other, on the music's
  /// clock.
  static String lastRound(LastRoundStory story, {required String memory}) {
    final fitted = LrFit.toLimit(story);
    final film = LastRoundCanvas.filmFor(fitted, beat: LastRoundTrack.beat);
    final played = film.story;
    final rows = <_Row>[
      for (final scene in film.timeline.scenes)
        switch (scene.spec) {
          LrIgnitionSpec() => _Row(scene.start, scene.duration, 'Ignition'),
          LrSpecialsSpec() => _Row(
            scene.start,
            scene.duration,
            "Tonight's specials",
            words: [
              for (final row in played.specials)
                '${row.time} ${row.item}${row.done ? ' ✓' : ''}',
            ],
          ),
          LrCardSpec(:final chapter, :final look, :final zoomTiles) => () {
            final c = played.chapters[chapter];
            final shown = c.cardPhotos.take(look.tiles).toList();
            return _Row(
              scene.start,
              scene.duration,
              'Ch ${chapter + 1} ${look.name} · ${c.title} · ${c.from}–${c.to}'
              ' · ${zoomTiles.length} zoom${zoomTiles.length == 1 ? '' : 's'}',
              photos: [for (final p in shown) _lr(p)],
              words: [
                ?c.line,
                for (final k in zoomTiles)
                  if (k < shown.length) ?shown[k].label,
              ],
            );
          }(),
          LrMomentSpec(:final chapter, :final index, :final type) => () {
            final moment = played.chapters[chapter].moments[index];
            return _Row(
              scene.start,
              scene.duration,
              'Ch ${chapter + 1} · ${type.name}',
              photos: [for (final p in moment.photos) _lr(p)],
              words: [
                for (final p in moment.photos)
                  if (p.captioned && !p.captionHidden) ?p.caption,
              ],
            );
          }(),
          LrNoteSpec() => _Row(
            scene.start,
            scene.duration,
            'Note on a receipt',
            photos: [if (played.note?.photo case final p?) _lr(p)],
            words: [...?film.timeline.noteLines?.lines],
          ),
          LrFinaleSpec() => _Row(
            scene.start,
            scene.duration,
            'Finale · balloon of ${played.finaleIds.length}',
            words: [?played.headline],
          ),
          LrEndingSpec() => _Row(
            scene.start,
            scene.duration,
            'Ending receipt',
            words: [?played.quote],
          ),
        },
    ];
    final inFilm = {for (final p in played.allPhotos) p.id};
    final shown = <String>{
      for (final (i, c) in played.chapters.indexed) ...[
        for (final p in c.cardPhotos.take(
          played.cardKindOf(i).tiles,
        ))
          p.id,
        for (final m in c.moments)
          for (final p in m.photos) p.id,
      ],
      ?played.note?.photo?.id,
    };
    return _table(
      memory: memory,
      film: 'Last Round',
      total: film.timeline.total,
      target: null,
      rows: rows,
      extra:
          'max ${LrFit.limitFor(story).toStringAsFixed(0)} s · '
          '${shown.length} / ${inFilm.length} photos shown in scenes',
    );
  }

  static String _lr(LrPhoto photo) => '${photo.takenAt} #${_short(photo.id)}';

  /// Field Notes (#494), as the player plays it: held to [FnFit]'s limits
  /// on its clock, one row per scene with its day group, photos and words.
  static String fieldNotes(
    FieldNotesStory story, {
    required String memory,
    FnBeat? beat,
  }) {
    final film = FieldNotesCanvas.filmFor(story, beat: beat);
    final played = film.story;
    String group(FnScene s) {
      final g = s.group;
      if (g == null || g < 0 || g >= played.groups.length) return '';
      final d = played.groups[g];
      final days = d.firstDay == d.lastDay
          ? 'day ${d.firstDay}'
          : 'days ${d.firstDay}–${d.lastDay}';
      return ' · $days${d.place == null ? '' : ' · ${d.place}'}';
    }

    final rows = <_Row>[
      for (final scene in film.timeline.scenes)
        () {
          final s = scene.scene;
          final name = switch (s.type) {
            WrapUpFnSceneType.opening => 'Opening · trailhead',
            WrapUpFnSceneType.plan =>
              'The plan · ${played.quests.length} quests',
            WrapUpFnSceneType.daytrans => 'Day page · ${played.variant.name}',
            WrapUpFnSceneType.chapter => 'Clothesline',
            WrapUpFnSceneType.hero => 'Hero',
            WrapUpFnSceneType.lake => 'Lake hero',
            WrapUpFnSceneType.specimen => 'Blanket board',
            WrapUpFnSceneType.filmstrip => 'Film strip',
            WrapUpFnSceneType.note => 'Field notes page',
            WrapUpFnSceneType.campfire => 'Campfire',
            WrapUpFnSceneType.roll => 'Film roll',
            WrapUpFnSceneType.finale =>
              'Finale · mosaic of ${played.finalePhotos.length}',
            WrapUpFnSceneType.closing => 'Closing',
          };
          final showsPhotos = switch (s.type) {
            WrapUpFnSceneType.opening ||
            WrapUpFnSceneType.closing ||
            WrapUpFnSceneType.finale ||
            WrapUpFnSceneType.plan ||
            WrapUpFnSceneType.daytrans => false,
            _ => true,
          };
          return _Row(
            scene.start,
            scene.dur,
            '$name · ${s.tod.name}${group(s)}${s.must ? ' · must' : ''}',
            photos: [
              if (showsPhotos)
                for (final p in s.photos) _fn(p),
            ],
            words: [
              if (s.type == WrapUpFnSceneType.opening ||
                  s.type == WrapUpFnSceneType.closing)
                played.title,
              if (s.type == WrapUpFnSceneType.plan)
                for (final q in played.quests)
                  '${q.time ?? ''} ${q.text}${q.done ? ' ✓' : ''}'.trim(),
              ?s.title,
              ?s.line,
              if (showsPhotos)
                for (final p in s.photos) ?p.caption,
            ],
          );
        }(),
    ];
    final inFilm = {for (final p in played.finalePhotos) p.id};
    final shown = <String>{
      for (final s in played.scenes)
        if (s.type != WrapUpFnSceneType.finale)
          for (final p in s.photos) p.id,
    };
    final photos = played.finalePhotos.length;
    return _table(
      memory: memory,
      film: 'Field Notes',
      total: film.timeline.total,
      target: null,
      rows: rows,
      extra:
          '${played.variant.name} · ${film.timeline.beat.bpm.round()} bpm · '
          'max ${FnFit.limitFor(photos).toStringAsFixed(1)} s'
          '${FnFit.floorFor(photos) > 0 ? ' · min ${FnFit.floorFor(photos).toStringAsFixed(0)} s' : ''}'
          ' · ${shown.intersection(inFilm).length} / ${inFilm.length} photos '
          'in scenes',
    );
  }

  static String _fn(FnPhoto photo) =>
      '${photo.clock.isEmpty ? 'untimed' : photo.clock} #${_short(photo.id)}';

  /// First Snow (#508), on its own clock (92 bpm unless given).
  static String firstSnow(
    FirstSnowStory story, {
    required String memory,
    FsBeat? beat,
  }) {
    final film = FirstSnowCanvas.filmFor(story, beat: beat);
    final played = film.story;
    final rows = <_Row>[
      for (final scene in film.timeline.scenes)
        () {
          final s = scene.scene;
          final name = switch (s.type) {
            WrapUpFsSceneType.opening => 'Opening · frost',
            WrapUpFsSceneType.list =>
              'The list · ${played.quests.length} quests',
            WrapUpFsSceneType.snowday => 'Day · snowfall',
            WrapUpFsSceneType.footprints => 'Day · footprints',
            WrapUpFsSceneType.hero => 'Hero · ice frame',
            WrapUpFsSceneType.frozen => 'Frozen photo',
            WrapUpFsSceneType.pair => 'Pair',
            WrapUpFsSceneType.scattered => 'Scattered on snow',
            WrapUpFsSceneType.icicle => 'Icicle line',
            WrapUpFsSceneType.strip =>
              s.montage ? 'Film strip · montage' : 'Film strip',
            WrapUpFsSceneType.window => 'Frosted window',
            WrapUpFsSceneType.note => 'Note page',
            WrapUpFsSceneType.warm => 'Warm evening',
            WrapUpFsSceneType.finale =>
              'Finale · snowflake of ${played.finalePhotos.length}',
            WrapUpFsSceneType.ending => 'Ending',
          };
          final showsPhotos = switch (s.type) {
            WrapUpFsSceneType.opening ||
            WrapUpFsSceneType.ending ||
            WrapUpFsSceneType.finale ||
            WrapUpFsSceneType.list ||
            WrapUpFsSceneType.snowday ||
            WrapUpFsSceneType.footprints => false,
            _ => true,
          };
          return _Row(
            scene.start,
            scene.dur,
            '$name · ${s.tod.name}'
            '${s.chapter == null ? '' : ' · ch ${s.chapter! + 1}'}',
            photos: [
              if (showsPhotos)
                for (final p in s.photos) _fs(p),
            ],
            words: [
              if (s.type == WrapUpFsSceneType.opening ||
                  s.type == WrapUpFsSceneType.ending)
                played.title,
              if (s.type == WrapUpFsSceneType.list)
                for (final q in played.quests)
                  '${q.time ?? ''} ${q.text}${q.done ? ' ✓' : ''}'.trim(),
              ?s.big,
              ?s.small,
              for (final p in s.places) ?p,
              ?s.line,
              if (showsPhotos && s.type != WrapUpFsSceneType.note)
                for (final p in s.photos) ?p.caption,
            ],
          );
        }(),
    ];
    final inFilm = {for (final p in played.finalePhotos) p.id};
    final shown = <String>{
      for (final s in played.scenes)
        if (s.type != WrapUpFsSceneType.finale)
          for (final p in s.photos) p.id,
    };
    return _table(
      memory: memory,
      film: 'First Snow',
      total: film.timeline.total,
      target: null,
      rows: rows,
      extra:
          '${played.variant.name} · ${film.timeline.beat.bpm.round()} bpm · '
          'max ${FsFit.limitFor(inFilm.length).toStringAsFixed(1)} s'
          ' · ${shown.intersection(inFilm).length} / ${inFilm.length} photos '
          'in scenes',
    );
  }

  static String _fs(FsPhoto photo) =>
      '${photo.clock.isEmpty ? 'untimed' : photo.clock} #${_short(photo.id)}';

  /// Sky Story.
  static String skyStory(SkyStory story, {required String memory}) {
    final timeline = SkyStoryTimeline.forStory(story);
    final rows = <_Row>[
      for (final scene in timeline.scenes)
        switch (scene.spec) {
          SkyOpeningSpec() => _Row(
            scene.start,
            scene.duration,
            'Opening',
            words: [story.title],
          ),
          SkyInterludeSpec() => _Row(scene.start, scene.duration, 'Interlude'),
          SkyChapterSpec(:final index) => () {
            final page = story.pages[index];
            final days = page.lastDay == null || page.lastDay == page.firstDay
                ? 'day ${page.firstDay}'
                : 'days ${page.firstDay}–${page.lastDay}';
            return _Row(
              scene.start,
              scene.duration,
              'Page ${index + 1} · $days · ${story.layouts[index].name}',
              photos: [
                '${_sky(page.hero)} (hero)',
                for (final p in page.extras) _sky(p),
              ],
              words: [
                ?page.headline,
                if (page.noteLines.isNotEmpty)
                  ...page.noteLines
                else
                  ?(page.note ?? page.skyLine),
                ?page.hero.caption,
              ],
            );
          }(),
          SkyGatherSpec() => _Row(
            scene.start,
            scene.duration,
            'Gather · mosaic of ${story.mosaicPhotoIds.length}',
          ),
          SkyOutroSpec() => _Row(scene.start, scene.duration, 'Outro'),
        },
    ];
    return _table(
      memory: memory,
      film: 'Sky Story',
      total: timeline.total,
      target: story.targetSeconds,
      rows: rows,
    );
  }

  /// Golden Vows. [takenAt] gives each photo's time, for the rows.
  static String goldenVows(
    GoldenVowsStory story, {
    required String memory,
    Map<String, DateTime> takenAt = const {},
  }) {
    final timeline = GoldenVowsTimeline.forStory(story);
    String photo(String id) => _labelled(takenAt[id], id);
    final rows = <_Row>[
      for (final scene in timeline.film.scenes)
        switch (scene.spec) {
          GvInvitationSpec() => _Row(
            scene.start,
            scene.duration,
            'Invitation',
            words: [?story.occasionLine, story.names],
          ),
          GvPackingCardSpec() => _Row(
            scene.start,
            scene.duration,
            'Packing card',
            words: story.packed,
          ),
          GvAlbumOpenSpec() => _Row(scene.start, scene.duration, 'Album opens'),
          GvPageSpec(:final kind, :final index) => switch (kind) {
            GvPageKind.hero => _Row(
              scene.start,
              scene.duration,
              'Hero ${index + 1}',
              photos: [photo(story.heroes[index].photoId)],
              words: [
                ?story.heroes[index].caption,
                ?story.heroes[index].note,
              ],
            ),
            GvPageKind.chapter => _Row(
              scene.start,
              scene.duration,
              'Chapter ${index + 1} · ${story.chapters[index].title}',
              photos: [
                for (final id in story.chapters[index].photoIds.take(
                  GoldenVowsStory.maxChapterPhotos,
                ))
                  photo(id),
              ],
              words: [?story.chapters[index].line],
            ),
            GvPageKind.carousel => _Row(
              scene.start,
              scene.duration,
              'Carousel',
              photos: [
                for (final id
                    in story.carousel?.photoIds.take(
                          GoldenVowsStory.maxCarouselPhotos,
                        ) ??
                        const <String>[])
                  photo(id),
              ],
              words: [?story.carousel?.title],
            ),
            GvPageKind.heart => _Row(
              scene.start,
              scene.duration,
              'Heart of ${story.heartPhotos.length}',
            ),
          },
          GvAlbumCloseSpec() => _Row(
            scene.start,
            scene.duration,
            'Album closes',
          ),
          GvEndingSpec() => _Row(
            scene.start,
            scene.duration,
            'Ending',
            words: [?story.endLine],
          ),
        },
    ];
    return _table(
      memory: memory,
      film: 'Golden Vows',
      total: timeline.total,
      target: story.targetSeconds,
      rows: rows,
    );
  }

  static String _nn(NnPhoto photo) => '${photo.takenAt} #${_short(photo.id)}';

  static String _sky(SkyPhoto photo) => _labelled(photo.takenAt, photo.id);

  static String _labelled(DateTime? at, String id) => at == null
      ? '#${_short(id)}'
      : '${_two(at.hour)}:${_two(at.minute)} #${_short(id)}';

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// Enough of a photo's id to tell it apart in one memory.
  static String _short(String id) => id.length <= 6 ? id : id.substring(0, 6);

  static String _table({
    required String memory,
    required String film,
    required double total,
    required double? target,
    required List<_Row> rows,
    String? extra,
  }) {
    final buffer = StringBuffer()
      ..writeln('# $memory · $film')
      ..writeln(
        'Length ${total.toStringAsFixed(1)} s'
        '${target == null ? '' : ' · target ${target.toStringAsFixed(1)} s'}'
        ' · ${rows.length} scenes'
        '${extra == null ? '' : ' · $extra'}',
      )
      ..writeln()
      ..writeln('| # | at | length | scene | photos | words |')
      ..writeln('|---|---|---|---|---|---|');
    for (final (i, row) in rows.indexed) {
      buffer.writeln(
        '| ${i + 1} | ${row.start.toStringAsFixed(1)} s '
        '| ${row.length.toStringAsFixed(1)} s | ${_cell(row.scene)} '
        '| ${row.photos.isEmpty ? '—' : '${row.photos.length}: ${row.photos.map(_cell).join(', ')}'} '
        '| ${row.words.isEmpty ? '—' : row.words.map((w) => '“${_cell(w)}”').join(' / ')} |',
      );
    }
    return buffer.toString();
  }

  /// [text] fit for one table cell.
  static String _cell(String text) =>
      text.replaceAll('|', '/').replaceAll(RegExp(r'\s+'), ' ').trim();
}

class _Row {
  const _Row(
    this.start,
    this.length,
    this.scene, {
    this.photos = const [],
    this.words = const [],
  });

  final double start;
  final double length;
  final String scene;
  final List<String> photos;
  final List<String> words;
}
