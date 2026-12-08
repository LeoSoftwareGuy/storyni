import '../../domain/entities/film_director_report.dart';
import '../../domain/entities/film_neon_slot.dart';
import '../../domain/entities/film_photo_analysis.dart';

/// Hand-parsed like `WrapUpModel`: `wrap_ups.director` is function-written
/// JSONB (#328), and a dev tool should show what it can of an odd shape
/// rather than throw.
class FilmDirectorReportModel extends FilmDirectorReport {
  const FilmDirectorReportModel({
    required super.isPlanned,
    super.problems,
    super.skyProblems,
    super.skySlots,
    super.skyTrims,
    super.skyShownPages,
    super.skyShownPhotos,
    super.skyUnlisted,
    super.goldenVowsOccasion,
    super.goldenVowsProblems,
    super.hasNeonNight,
    super.neonNightProblems,
    super.neonSlots,
    super.gvSlots,
    super.gvTrims,
    super.gvShownPages,
    super.gvShownPhotos,
    super.gvUnlisted,
    super.gvTrigger,
    super.fnSlots,
    super.fnTrims,
    super.fnShownScenes,
    super.fnShownPhotos,
    super.fnUnlisted,
    super.fnVariant,
    super.fnVariantReason,
    super.fnChecks,
    super.fsSlots,
    super.fsTrims,
    super.fsShownScenes,
    super.fsShownPhotos,
    super.fsUnlisted,
    super.fsVariant,
    super.fsVariantReason,
    super.fsChecks,
    super.fsReveals,
    super.fsFallback,
    super.fsRuns,
    super.sceneVariety,
    super.template,
    super.routeTemplate,
    super.routeReason,
    super.filmSource,
    super.filmRepairs,
    super.runCount,
    super.attempts,
    super.model,
    super.ranAt,
    super.plannablePhotos,
    super.analysedNow,
    super.cachedPhotos,
    super.failedPhotos,
    super.inputTokens,
    super.outputTokens,
    super.estimatedUsd,
  });

  /// Null when [json] isn't a director record (the director never ran).
  /// [route] is the draft's `content.film_route` (#507); without it, the
  /// route the director ran with.
  static FilmDirectorReportModel? fromJson(dynamic json, {dynamic route}) {
    if (json is! Map) return null;
    final status = json['status'];
    if (status != 'planned' && status != 'fallback') return null;
    final filmRoute = _map(route is Map ? route : json['route']);
    final photos = _map(json['photos']);
    final usage = _map(json['usage']);
    return FilmDirectorReportModel(
      isPlanned: status == 'planned',
      problems: _list(json['problems']).whereType<String>().toList(),
      skyProblems: _list(json['sky_problems']).whereType<String>().toList(),
      skySlots: _list(
        json['sky_slots'],
      ).map(_neonSlot).whereType<FilmNeonSlot>().toList(),
      skyTrims: _list(json['sky_trims']).whereType<String>().toList(),
      skyShownPages: _shown(json['sky_shown'], 'pages'),
      skyShownPhotos: _shown(json['sky_shown'], 'photos'),
      skyUnlisted: _unlisted(json['sky_unlisted']),
      goldenVowsOccasion: _string(_map(json['golden_vows'])['occasion']),
      goldenVowsProblems: _list(
        json['golden_vows_problems'],
      ).whereType<String>().toList(),
      hasNeonNight: _map(json['neon_night']).isNotEmpty,
      neonNightProblems: _list(
        json['neon_night_problems'],
      ).whereType<String>().toList(),
      neonSlots: _list(
        json['neon_slots'],
      ).map(_neonSlot).whereType<FilmNeonSlot>().toList(),
      // The same shape as Neon's (#458).
      gvSlots: _list(
        json['gv_slots'],
      ).map(_neonSlot).whereType<FilmNeonSlot>().toList(),
      gvTrims: _list(json['gv_trims']).whereType<String>().toList(),
      gvShownPages: _shown(json['gv_shown'], 'pages'),
      gvShownPhotos: _shown(json['gv_shown'], 'photos'),
      gvUnlisted: _unlisted(json['gv_unlisted']),
      gvTrigger: _trigger(_map(json['gv_trigger'])),
      // Field Notes (#495): the same slot shape as Neon's.
      fnSlots: _list(
        json['fn_slots'],
      ).map(_neonSlot).whereType<FilmNeonSlot>().toList(),
      fnTrims: _list(json['fn_trims']).whereType<String>().toList(),
      fnShownScenes: _shown(json['fn_shown'], 'scenes'),
      fnShownPhotos: _shown(json['fn_shown'], 'photos'),
      fnUnlisted: _unlisted(json['fn_unlisted']),
      fnVariant: _string(_map(json['fn_variant'])['variant']),
      fnVariantReason: _string(_map(json['fn_variant'])['reason']),
      fnChecks: [
        for (final c in _list(json['fn_checks']).map(_map))
          if (_string(c['rule']) case final rule?)
            '${c['ok'] == true ? '✓' : '✗'} $rule'
                '${_string(c['note']) == null ? '' : ' — ${_string(c['note'])}'}',
      ],
      // First Snow (#508): the same shapes as Field Notes'.
      fsSlots: _list(
        json['fs_slots'],
      ).map(_neonSlot).whereType<FilmNeonSlot>().toList(),
      fsTrims: _list(json['fs_trims']).whereType<String>().toList(),
      fsShownScenes: _shown(json['fs_shown'], 'scenes'),
      fsShownPhotos: _shown(json['fs_shown'], 'photos'),
      fsUnlisted: _unlisted(json['fs_unlisted']),
      fsVariant: _string(_map(json['fs_variant'])['variant']),
      fsVariantReason: _string(_map(json['fs_variant'])['reason']),
      fsChecks: [
        for (final c in _list(json['fs_checks']).map(_map))
          if (_string(c['rule']) case final rule?)
            '${c['ok'] == true ? '✓' : '✗'} $rule'
                '${_string(c['note']) == null ? '' : ' — ${_string(c['note'])}'}',
      ],
      fsReveals: json['fs_reveals'] is num ? _int(json['fs_reveals']) : null,
      fsFallback: _fsFallback(json['fs_fallback']),
      fsRuns: [
        for (final r in _list(json['fs_runs']).map(_map))
          'group ${_int(r['group'])} · '
              '${r['short'] == true ? 'short' : 'long'} · '
              '${_double(r['seconds']).toStringAsFixed(1)} s · '
              'score ${_double(r['score']).toStringAsFixed(1)}'
              '${r['chosen'] == true ? ' ✓' : ''}',
      ],
      sceneVariety: _list(
        json['scene_variety'],
      ).whereType<String>().toList(),
      template: _string(json['template']),
      routeTemplate: _string(filmRoute['template']),
      routeReason: _string(filmRoute['reason']),
      filmSource: _string(json['${_string(json['template'])}_source']),
      filmRepairs: _list(
        json['${_string(json['template'])}_repairs'],
      ).whereType<String>().toList(),
      runCount: _int(json['run_count']),
      attempts: _int(json['attempts']),
      model: _string(json['model']) ?? '',
      ranAt: DateTime.tryParse(_string(json['ran_at']) ?? ''),
      plannablePhotos: _int(photos['plannable']),
      analysedNow: _int(photos['analysed_now']),
      cachedPhotos: _int(photos['cached']),
      failedPhotos: _int(photos['failed']),
      inputTokens: _int(usage['input_tokens']),
      outputTokens: _int(usage['output_tokens']),
      estimatedUsd: _double(usage['estimated_usd']),
    );
  }
}

/// First Snow's last resort (#508), when no cut fitted its limit: what
/// the plan and the photos gave up. Null when a cut fitted.
String? _fsFallback(Object? json) {
  if (json is! Map) return null;
  final quests = _int(json['quests_removed']);
  final dropped = json['plan_dropped'] == true;
  final below = _int(json['photos_below_coverage']);
  return [
    if (dropped)
      'plan dropped'
    else if (quests > 0)
      '$quests quests cut from the plan',
    if (below > 0) '$below photos below the coverage rule',
  ].join(' · ').ifEmpty('no cut fitted the limit');
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

/// A `photo_analysis` row, or null when it's missing its id.
FilmPhotoAnalysis? filmPhotoAnalysisFromRow(Map<String, dynamic> row) {
  final id = _string(row['photo_id']);
  if (id == null) return null;
  return FilmPhotoAnalysis(
    photoId: id,
    summary: _string(row['summary']) ?? '',
    setting: _string(row['setting']) ?? '',
    people: _string(row['people']) ?? '',
    energy: _string(row['energy']) ?? '',
    quality: _string(row['quality']) ?? '',
    heroScore: _int(row['hero_score']),
    dupGroup: _string(row['dup_group']),
  );
}

/// A `neon_slots` entry (#454), or null without its slot name.
FilmNeonSlot? _neonSlot(dynamic json) {
  final map = _map(json);
  final slot = _string(map['slot']);
  if (slot == null) return null;
  final pick = _map(map['pick']);
  final chosen = _list(map['chosen']).map(_map).toList();
  return FilmNeonSlot(
    slot: slot,
    candidates: [
      for (final c in _list(map['candidates']).map(_map))
        if (_string(c['id']) case final id?)
          FilmNeonCandidate(
            id: id,
            text: _string(c['text']) ?? '',
            score: _int(c['score']),
          ),
    ],
    // The director's ids carry their slot's name ("ch2.card/n:…").
    pickedIds: [
      for (final id in _list(pick['ids']).whereType<String>())
        id.startsWith('$slot/') ? id.substring(slot.length + 1) : id,
    ],
    freeText: _string(pick['free_title']),
    chosenIds: [for (final c in chosen) ?_string(c['id'])],
    chosen: [for (final c in chosen) ?_string(c['text'])],
    source: _string(map['source']) ?? 'none',
    reason: _string(map['reason']) ?? '',
  );
}

/// A `{pages, photos}` count, or null when absent.
int? _shown(dynamic json, String key) =>
    _map(json)[key] is num ? _int(_map(json)[key]) : null;

/// Notes on no page: "its text — why".
List<String> _unlisted(dynamic json) => [
  for (final n in _list(json).map(_map))
    if (_string(n['text']) case final text?)
      '$text — ${_string(n['reason']) ?? '?'}',
];

Map<String, dynamic> _map(dynamic json) =>
    json is Map ? json.cast<String, dynamic>() : const {};

List<dynamic> _list(dynamic json) => json is List ? json : const [];

String? _string(dynamic json) => json is String ? json : null;

int _int(dynamic json) => json is num ? json.toInt() : 0;

double _double(dynamic json) => json is num ? json.toDouble() : 0;

/// "«bride» in photo p03": the word that set the album's occasion (#458).
String? _trigger(Map<String, dynamic> json) {
  final word = _string(json['word']);
  if (word == null) return null;
  final source = switch (_string(json['source'])) {
    'note' => 'note',
    'caption' => "photo's caption",
    _ => "photo's summary",
  };
  return '«$word» in $source ${_string(json['id']) ?? '?'}';
}
