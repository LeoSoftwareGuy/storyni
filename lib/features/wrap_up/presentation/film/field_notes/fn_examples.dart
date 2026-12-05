import 'dart:convert';

import '../../../data/models/wrap_up_field_notes_model.dart';
import 'field_notes_story.dart';
import 'fn_examples_data.dart';

/// The design's example films (#494) as the edge function builds them
/// (`fn_examples.ts`), joined with their photos like a real memory: the
/// debug preview's and the tests' films. Their photos are placeholders,
/// painted from each photo's kind and time.
abstract final class FnExamples {
  /// A lake weekend: 2 days, 1 place, no quests.
  static FieldNotesStory get fishing => byName('fishing');

  /// The reference MP4's 4-day hike: 4 places, 5 quests.
  static FieldNotesStory get hike => byName('hike');

  /// A 10-day road trip in Russian with English lines: 60 photos.
  static FieldNotesStory get roadtrip => byName('roadtrip');

  /// The lake weekend on one day, without places.
  static FieldNotesStory get oneDay => byName('one_day');

  /// 15 photos, no notes, no quests.
  static FieldNotesStory get quiet => byName('quiet');

  static const names = ['fishing', 'hike', 'roadtrip', 'one_day', 'quiet'];

  static final _parsed = [
    for (final e in jsonDecode(fnExamplesJson) as List)
      (e as Map).cast<String, dynamic>(),
  ];

  static final _cache = <String, FieldNotesStory>{};

  static FieldNotesStory byName(String name) =>
      _cache[name] ??= _build(_parsed.firstWhere((e) => e['name'] == name));

  static FieldNotesStory _build(Map<String, dynamic> e) {
    final content = parseWrapUpFieldNotes({'field_notes': e['content']})!;
    final start = DateTime.parse(e['start_date'] as String);
    final photos = {
      for (final p in (e['photos'] as List).cast<Map<String, dynamic>>())
        p['id'] as String: FnPhoto(
          id: p['id'] as String,
          caption: p['caption'] as String?,
          place: p['place_text'] as String?,
          // Offsets are 0: the UTC wall clock is the place's.
          takenAt: switch (p['taken_at']) {
            final String at => DateTime.parse(at).toUtc(),
            _ => null,
          },
          day: fnDayOf(
            DateTime.tryParse(p['day_date'] as String? ?? ''),
            start,
          ),
          kind: p['kind'] as String?,
        ),
    };
    return fieldNotesFromWrapUp(
      content,
      photos: photos,
      seed: e['name'] as String,
    )!;
  }

  /// Each example photo's orientation, as the design generated it: the
  /// placeholders are painted in that shape.
  static String? orientationOf(String id) => _orientations[id];

  static final _orientations = {
    for (final e in _parsed)
      for (final p in (e['photos'] as List).cast<Map<String, dynamic>>())
        p['id'] as String: p['orientation'] as String?,
  };
}
