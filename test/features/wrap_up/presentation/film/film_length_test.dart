import 'dart:convert';
import 'dart:math' as math;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_golden_vows_model.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_neon_night_model.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_sky_model.dart';
import 'package:traviato/features/wrap_up/domain/wrap_up_limits.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_fit.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_from_wrap_up.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_timeline.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_from_wrap_up.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_texts.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_track.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_from_wrap_up.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_timeline.dart';

/// The edge function's content for a 15-, 25- and 40-photo memory of each
/// film (#434; written by `write_film_lengths.ts`), played through the
/// real parsers and timelines: each lasts about its target length.
void main() {
  final fixtures =
      jsonDecode(
            File(
              'supabase/functions/generate_wrap_up/film_lengths.json',
            ).readAsStringSync(),
          )
          as List<dynamic>;

  /// How far a film may land from its target: a bar of Neon Night, a page
  /// that needs time to be read.
  const tolerance = 3.0;

  double lengthOf(Map<String, dynamic> fixture) {
    final content = (fixture['content'] as Map).cast<String, dynamic>();
    final ids = (fixture['photo_ids'] as List<dynamic>).cast<String>();
    final start = DateTime.parse(fixture['start_date'] as String);
    final end = DateTime.parse(fixture['end_date'] as String);
    switch (fixture['film']) {
      case 'golden_vows':
        final story = goldenVowsFromWrapUp(
          parseWrapUpGoldenVows(content)!,
          photoIds: ids.toSet(),
          startDate: start,
          endDate: end,
        )!;
        return GoldenVowsTimeline.forStory(story).total;
      case 'neon_night':
        final story = neonNightFromWrapUp(
          parseWrapUpNeonNight(content)!,
          photoIds: ids.toSet(),
          startDate: start,
        )!;
        // As it plays: on the music's clock.
        return NeonNightCanvas.timelineFor(story, beat: NeonTrack.beat).total;
      default:
        final story = skyStoryFromWrapUp(
          parseWrapUpSky(content)!,
          photos: {for (final id in ids) id: SkyPhoto(id: id)},
          startDate: start,
          endDate: end,
        )!;
        return SkyStoryTimeline.forStory(story).total;
    }
  }

  for (final raw in fixtures) {
    final fixture = (raw as Map).cast<String, dynamic>();
    if (fixture['case'] != null) continue;
    final photos = fixture['photos'] as int;
    test('${fixture['film']} at $photos photos lasts about '
        '${WrapUpLimits.filmSeconds(photos)} s (#434)', () {
      final target = WrapUpLimits.filmSeconds(photos);
      expect(
        (fixture['content'] as Map)['film_seconds'],
        target,
        reason: 'the edge function and the app agree on the target',
      );
      final length = lengthOf(fixture);
      printOnFailure('${fixture['film']} $photos: $length s');
      if (fixture['film'] == 'golden_vows' || fixture['film'] == 'neon_night') {
        // Neon Night (#448) and Golden Vows (#460) may use the room up to
        // the longest film, and never play shorter than their target.
        expect(length, greaterThan(target - tolerance));
        expect(length, lessThanOrEqualTo(WrapUpLimits.longestFilmSeconds));
        if (fixture['film'] == 'golden_vows') {
          // A small album plays quick (#460): about 4 s a photo at most.
          expect(length, lessThanOrEqualTo(GvFit.secondsPerPhoto * photos));
        }
      } else {
        // Sky Story (#463): a page per day, at most 75 s and 4 s a photo;
        // it stretches for the target, never past that limit.
        expect(
          length,
          lessThanOrEqualTo(
            // Floating-point noise on a film that fills its limit (#565).
            math.min(WrapUpLimits.longestFilmSeconds, 4.0 * photos) + 1e-6,
          ),
        );
        if (target > length) {
          expect(length, greaterThan(target - tolerance));
        }
      }
    });
  }

  test('ADE-Amsterdam: at most 75 s, every card zooms (#448)', () {
    final fixture = fixtures
        .cast<Map<dynamic, dynamic>>()
        .firstWhere((f) => f['case'] == 'ade')
        .cast<String, dynamic>();
    final length = lengthOf(fixture);
    printOnFailure('ADE: $length s');
    expect(length, lessThanOrEqualTo(WrapUpLimits.longestFilmSeconds));
    final story = neonNightFromWrapUp(
      parseWrapUpNeonNight(
        (fixture['content'] as Map).cast<String, dynamic>(),
      )!,
      photoIds: (fixture['photo_ids'] as List<dynamic>).cast<String>().toSet(),
    )!;
    for (final (i, chapter) in story.chapters.indexed) {
      expect(
        NnChapterTexts.zoomTilesFor(chapter, i + 1),
        isNotEmpty,
        reason: chapter.title,
      );
    }
  });

  test('without film_seconds a film keeps its reference pacing', () {
    // The 40-photo Neon Night (the last of the generated set).
    final fixture =
        (fixtures.lastWhere((f) => (f as Map)['case'] == null) as Map)
            .cast<String, dynamic>();
    final content = {
      ...(fixture['content'] as Map).cast<String, dynamic>(),
    }..remove('film_seconds');
    expect(parseWrapUpSky(content)!.filmSeconds, isNull);
    expect(parseWrapUpNeonNight(content)!.filmSeconds, isNull);
  });
}
