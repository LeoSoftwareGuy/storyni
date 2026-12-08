import 'dart:convert';

import '../../../data/models/wrap_up_first_snow_model.dart';
import 'first_snow_story.dart';
import 'fs_examples_data.dart';

/// The spec's example films (#508) as the edge function builds them
/// (`fs_examples.ts`), joined with their photos like a real memory: the
/// debug preview's and the tests' films. Their photos are placeholders.
abstract final class FsExamples {
  /// A: a winter birthday at home — 1 day, 15 photos, 84 bpm, 55.0 s.
  static FirstSnowStory get birthday => byName('birthday');

  /// B: a ski week — 5 days, 35 photos, 4 quests, 92 bpm, 74.7 s.
  static FirstSnowStory get ski => byName('ski');

  /// C: a Norway road trip — 8 days, 60 photos, 7 places, 100 bpm.
  static FirstSnowStory get norway => byName('norway');

  /// 15 photos over 5 days.
  static FirstSnowStory get fifteenFive => byName('fifteen_five');

  static const names = ['birthday', 'ski', 'norway', 'fifteen_five'];

  /// The spec's stretch table (§6): each example's length, s.
  static const specSeconds = {
    'birthday': 55.0,
    'ski': 74.7,
    'norway': 74.1,
    'fifteen_five': 53.8,
  };

  static final _parsed = [
    for (final e in jsonDecode(fsExamplesJson) as List)
      (e as Map).cast<String, dynamic>(),
  ];

  static final _cache = <String, FirstSnowStory>{};

  /// The example's raw `content.first_snow`.
  static Map<String, dynamic> contentOf(String name) =>
      (_parsed.firstWhere((e) => e['name'] == name)['content'] as Map)
          .cast<String, dynamic>();

  static FirstSnowStory byName(String name) =>
      _cache[name] ??= _build(_parsed.firstWhere((e) => e['name'] == name));

  static FirstSnowStory _build(Map<String, dynamic> e) {
    final content = parseWrapUpFirstSnow({'first_snow': e['content']})!;
    final start = DateTime.parse(e['start_date'] as String);
    final photos = {
      for (final p in (e['photos'] as List).cast<Map<String, dynamic>>())
        p['id'] as String: FsPhoto(
          id: p['id'] as String,
          caption: p['caption'] as String?,
          place: p['place_text'] as String?,
          // Offsets are 0: the UTC wall clock is the place's.
          takenAt: switch (p['taken_at']) {
            final String at => DateTime.parse(at).toUtc(),
            _ => null,
          },
          day: fsDayOf(
            DateTime.tryParse(p['day_date'] as String? ?? ''),
            start,
          ),
        ),
    };
    return firstSnowFromWrapUp(
      content,
      photos: photos,
      seed: e['name'] as String,
    )!;
  }
}
