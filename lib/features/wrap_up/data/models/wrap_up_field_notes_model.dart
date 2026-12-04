import '../../domain/entities/wrap_up_field_notes.dart';

/// The `content.field_notes` version this app reads.
const fieldNotesContentVersion = 1;

/// Reads the Field Notes film from a wrap-up's `content` (#494, shape of
/// #495): null unless `content.field_notes` is version 1 with a title, a
/// cover and at least one scene, so the next film plays instead. A scene
/// of an unknown type, or without beats, is dropped. Never throws.
WrapUpFieldNotes? parseWrapUpFieldNotes(Map<String, dynamic> content) {
  final fn = content['field_notes'];
  if (fn is! Map || fn['fn_version'] != fieldNotesContentVersion) {
    return null;
  }
  final title = _string(fn['title']);
  final cover = _string(fn['cover_photo_id']);
  if (title == null || cover == null) return null;
  final scenes = _list(fn['scenes']).map(_scene).nonNulls.toList();
  if (scenes.isEmpty) return null;
  final counts = _map(fn['counts']);
  final bpm = fn['bpm'];
  return WrapUpFieldNotes(
    bpm: bpm is num && bpm > 0 ? bpm.toDouble() : 96,
    title: title,
    firstName: _string(fn['first_name']),
    language: fn['language'] == 'ru' ? 'ru' : 'en',
    startDate: _date(fn['start_date']),
    endDate: _date(fn['end_date']),
    variant: fn['variant'] == 'route'
        ? WrapUpFnVariant.route
        : WrapUpFnVariant.camp,
    coverPhotoId: cover,
    counts: WrapUpFnCounts(
      days: _int(counts['days']),
      photos: _int(counts['photos']),
      notes: _int(counts['notes']),
      places: _int(counts['places']),
    ),
    groups: _list(fn['groups']).map(_group).nonNulls.toList(),
    quests: _list(fn['quests']).map(_quest).nonNulls.toList(),
    scenes: scenes,
    finalePhotoIds: _ids(fn['finale_photo_ids']),
    photoScores: {
      for (final MapEntry(:key, :value) in _map(fn['photo_scores']).entries)
        if (value is num) key: value.toDouble(),
    },
    seconds: switch (fn['seconds']) {
      final num s when s > 0 => s.toDouble(),
      _ => null,
    },
  );
}

WrapUpFnScene? _scene(dynamic json) {
  if (json is! Map) return null;
  final type = _enum(WrapUpFnSceneType.values, json['type']);
  final beats = json['beats'];
  if (type == null || beats is! num || beats <= 0) return null;
  final line = _map(json['line']);
  return WrapUpFnScene(
    type: type,
    group: switch (json['group']) {
      final num g when g >= 0 => g.toInt(),
      _ => null,
    },
    photoIds: _ids(json['photo_ids']),
    tod: _enum(WrapUpFnTod.values, json['tod']) ?? WrapUpFnTod.noon,
    beats: beats.round(),
    title: _string(json['title']),
    line: _string(line['text']),
    lineNoteId: _string(line['note_id']),
    must: json['must'] == true,
  );
}

WrapUpFnGroup? _group(dynamic json) {
  if (json is! Map) return null;
  final first = json['first_day'];
  final last = json['last_day'];
  if (first is! num || last is! num) return null;
  return WrapUpFnGroup(
    firstDay: first.toInt(),
    lastDay: last.toInt(),
    place: _string(json['place']),
    lat: _double(json['lat']),
    lng: _double(json['lng']),
  );
}

final _clock = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

WrapUpFnQuest? _quest(dynamic json) {
  if (json is! Map) return null;
  final text = _string(json['text']);
  if (text == null) return null;
  final time = _string(json['time']);
  return WrapUpFnQuest(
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

double? _double(dynamic json) => json is num ? json.toDouble() : null;

DateTime? _date(dynamic json) =>
    json is String ? DateTime.tryParse(json) : null;
