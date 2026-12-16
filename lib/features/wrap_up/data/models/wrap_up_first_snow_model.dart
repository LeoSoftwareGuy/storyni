import '../../domain/entities/wrap_up_first_snow.dart';
import '../../domain/entities/film_day_part.dart';

/// The `content.first_snow` version this app reads.
const firstSnowContentVersion = 1;

/// Reads the First Snow film from a wrap-up's `content` (#508): null unless
/// `content.first_snow` is version 1 with a title and at least one scene,
/// so the next film plays instead. A scene of an unknown type, or without
/// beats, is dropped. Never throws.
WrapUpFirstSnow? parseWrapUpFirstSnow(Map<String, dynamic> content) {
  final fs = content['first_snow'];
  if (fs is! Map || fs['fs_version'] != firstSnowContentVersion) return null;
  final title = _string(fs['title']);
  if (title == null) return null;
  final scenes = _list(fs['scenes']).map(_scene).nonNulls.toList();
  if (scenes.isEmpty) return null;
  final counts = _map(fs['counts']);
  final bpm = fs['bpm'];
  return WrapUpFirstSnow(
    bpm: bpm is num && bpm > 0 ? bpm.toDouble() : 92,
    title: title,
    firstName: _string(fs['first_name']),
    language: fs['language'] == 'ru' ? 'ru' : 'en',
    startDate: _date(fs['start_date']),
    endDate: _date(fs['end_date']),
    variant: fs['variant'] == 'footprints'
        ? WrapUpFsVariant.footprints
        : WrapUpFsVariant.snowfall,
    multiDay: fs['multi_day'] == true,
    counts: WrapUpFsCounts(
      days: _int(counts['days']),
      photos: _int(counts['photos']),
      notes: _int(counts['notes']),
      places: _int(counts['places']),
    ),
    chapters: _list(fs['chapters']).map(_chapter).nonNulls.toList(),
    quests: _list(fs['quests']).map(_quest).nonNulls.toList(),
    scenes: scenes,
    finalePhotoIds: _ids(fs['finale_photo_ids']),
    photoScores: {
      for (final MapEntry(:key, :value) in _map(fs['photo_scores']).entries)
        if (value is num) key: value.toDouble(),
    },
    seconds: switch (fs['seconds']) {
      final num s when s > 0 => s.toDouble(),
      _ => null,
    },
  );
}

WrapUpFsScene? _scene(dynamic json) {
  if (json is! Map) return null;
  final type = _enum(WrapUpFsSceneType.values, json['type']);
  final beats = json['beats'];
  if (type == null || beats is! num || beats <= 0) return null;
  final line = _map(json['line']);
  return WrapUpFsScene(
    type: type,
    beats: beats.toDouble(),
    chapter: switch (json['chapter']) {
      final num c when c >= 0 => c.toInt(),
      _ => null,
    },
    photoIds: _ids(json['photo_ids']),
    line: _string(line['text']),
    lineNoteId: _string(line['note_id']),
    places: [
      for (final p in _list(json['places']))
        p is String && p.isNotEmpty ? p : null,
    ],
    tod: _enum(WrapUpFsTod.values, json['tod']),
    frozenIdx: switch (json['frozen_idx']) {
      final num i when i >= 0 => i.toInt(),
      _ => null,
    },
    counter: _string(json['counter']),
    montage: json['montage'] == true,
  );
}

WrapUpFsChapter? _chapter(dynamic json) {
  if (json is! Map) return null;
  final first = json['first_day'];
  final last = json['last_day'];
  if (first is! num || last is! num) return null;
  return WrapUpFsChapter(
    firstDay: first.toInt(),
    lastDay: last.toInt(),
    part: switch (json['part']) {
      final num p => p.toInt(),
      _ => null,
    },
    dayPart: FilmDayPart.parse(json['stretch']),
    title: _string(json['title']),
  );
}

final _clock = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

WrapUpFsQuest? _quest(dynamic json) {
  if (json is! Map) return null;
  final text = _string(json['text']);
  if (text == null) return null;
  final time = _string(json['time']);
  return WrapUpFsQuest(
    text: text,
    time: time != null && _clock.hasMatch(time) ? time : null,
    done: json['done'] == true,
    day: switch (json['day']) {
      final int d when d >= 1 => d,
      _ => null,
    },
  );
}

T? _enum<T extends Enum>(List<T> values, dynamic json) {
  for (final v in values) {
    if (v.name == json) return v;
  }
  return null;
}

String? _string(dynamic json) =>
    json is String && json.trim().isNotEmpty ? json : null;

List<dynamic> _list(dynamic json) => json is List ? json : const [];

Map<String, dynamic> _map(dynamic json) =>
    json is Map ? json.cast<String, dynamic>() : const {};

List<String> _ids(dynamic json) => [
  for (final id in _list(json))
    if (id is String && id.isNotEmpty) id,
];

int _int(dynamic json) => json is num && json > 0 ? json.toInt() : 0;

DateTime? _date(dynamic json) =>
    json is String ? DateTime.tryParse(json) : null;
