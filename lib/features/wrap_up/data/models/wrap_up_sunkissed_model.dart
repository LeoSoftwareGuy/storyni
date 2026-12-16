import '../../domain/entities/wrap_up_sunkissed.dart';
import '../../domain/entities/film_day_part.dart';

/// The `content.sunkissed` version this app reads.
const sunkissedContentVersion = 1;

/// Reads the Sunkissed film from a wrap-up's `content` (#551): null unless
/// `content.sunkissed` is version 1 with a title and at least one scene, so
/// the next film plays instead. A scene of an unknown type or without beats
/// is dropped. Never throws.
WrapUpSunkissed? parseWrapUpSunkissed(Map<String, dynamic> content) {
  final sk = content['sunkissed'];
  if (sk is! Map || sk['sk_version'] != sunkissedContentVersion) return null;
  final title = _string(sk['title']);
  if (title == null) return null;
  final scenes = _list(sk['scenes']).map(_scene).nonNulls.toList();
  if (scenes.isEmpty) return null;
  final bpm = sk['bpm'];
  final note = _map(sk['note']);
  return WrapUpSunkissed(
    bpm: bpm is num && bpm > 0 ? bpm.toDouble() : 100,
    title: title,
    dates: _string(sk['dates']) ?? '',
    language: sk['language'] == 'ru' ? 'ru' : 'en',
    wordsBy: sk['source'] == 'director' ? 'director' : 'code',
    scenes: scenes,
    quests: _list(sk['quests']).map(_string).nonNulls.toList(),
    note: _string(note['text']),
    photos: {
      for (final MapEntry(:key, :value) in _map(sk['photos']).entries)
        if (value is Map) key: _photo(value),
    },
    seconds: switch (sk['seconds']) {
      final num s when s > 0 => s.toDouble(),
      _ => null,
    },
    checks: [
      for (final c in _list(sk['checks']))
        if (c is Map && _string(c['rule']) != null)
          '${c['ok'] == true ? '✓' : '✗'} ${_string(c['rule'])}'
              '${_string(c['note']) == null ? '' : ' · ${_string(c['note'])}'}',
    ],
    features: {
      for (final MapEntry(:key, :value) in _map(sk['features']).entries)
        if (key is String && value is String) key: value,
    },
  );
}

const _types = {
  'opening',
  'quest',
  'day',
  'route',
  'hero',
  'pair',
  'rack',
  'montage',
  'note',
  'water',
  'night',
  'finale',
  'ending',
};

WrapUpSkScene? _scene(dynamic json) {
  if (json is! Map) return null;
  final type = json['type'];
  final beats = json['beats'];
  if (type is! String || !_types.contains(type)) return null;
  if (beats is! num || beats <= 0) return null;
  final day = json['day'];
  String? by(dynamic w) => switch (_map(w)['by']) {
    'director' => 'director',
    'code' => 'code',
    _ => null,
  };
  final lines = _list(json['lines']);
  return WrapUpSkScene(
    type: type,
    beats: beats.toDouble(),
    photoIds: _list(json['photo_ids']).whereType<String>().toList(),
    carryIn: _string(json['carry_in']),
    balloon: json['balloon'] == true,
    balloonCarry: json['balloon_carry'] == true,
    transition: _string(json['transition_in']),
    day: day is num && day >= 1 ? day.toInt() : 1,
    note: _string(_map(json['note'])['text']),
    line: _string(_map(json['line'])['text']),
    days: [
      for (final d in _list(json['days']))
        if (d is num && d >= 1) d.toInt(),
    ],
    dayPart: FilmDayPart.parse(json['part']),
    title: _string(_map(json['title'])['text']),
    titleFromNote: _string(_map(json['title'])['note_id']) != null,
    lines: [
      for (final l in _list(json['lines'])) ?_string(_map(l)['text']),
    ].take(2).toList(),
    captions: {
      for (final MapEntry(:key, :value) in _map(json['captions']).entries)
        if (key is String && _string(_map(value)['text']) != null)
          key: _string(_map(value)['text'])!,
    },
    wordsBy: {
      'title': ?by(json['title']),
      'note': ?by(json['note']),
      'line': ?by(json['line']),
      for (final (k, l) in lines.take(2).indexed) 'line$k': ?by(l),
      for (final MapEntry(:key, :value) in _map(json['captions']).entries)
        if (key is String) 'cap:$key': ?by(value),
    },
  );
}

WrapUpSkPhoto _photo(Map<dynamic, dynamic> json) {
  final hour = json['hour'];
  return WrapUpSkPhoto(
    caption: _string(json['caption']),
    place: _string(json['place']),
    hour: hour is num ? hour.toDouble() : 13,
    orientation: switch (json['orientation']) {
      'portrait' => 'portrait',
      'square' => 'square',
      _ => 'landscape',
    },
  );
}

String? _string(dynamic v) {
  if (v is! String) return null;
  final t = v.trim();
  return t.isEmpty ? null : t;
}

List<dynamic> _list(dynamic v) => v is List ? v : const [];

Map<dynamic, dynamic> _map(dynamic v) => v is Map ? v : const {};
