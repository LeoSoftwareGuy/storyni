import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/data/models/stored_film_route_model.dart';
import 'package:traviato/features/wrap_up/domain/entities/stored_film_route.dart';
import 'package:traviato/features/wrap_up/domain/film_template.dart';

FilmTemplate _byCode(String code) =>
    FilmTemplate.values.firstWhere((t) => t.code == code);

void main() {
  test('matches the edge function mapping (#433)', () {
    final json =
        jsonDecode(
              File(
                'supabase/functions/generate_wrap_up/film_templates.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final priority = [
      for (final rule in json['priority'] as List<dynamic>)
        [
          (rule as Map<String, dynamic>)['template'] as String,
          ...(rule['vibes'] as List<dynamic>).cast<String>(),
        ],
    ];
    expect(priority, [
      for (final (template, vibes) in FilmTemplate.priority)
        [template.code, ...vibes],
    ]);
    expect(_byCode(json['default'] as String), FilmTemplate.fallback);
    expect(json['routingVersion'], FilmTemplate.routingVersion);
    expect({
      for (final e in (json['playsAs'] as Map<String, dynamic>).entries)
        _byCode(e.key): _byCode(e.value as String),
    }, FilmTemplate.playsAs);
  });

  test('vibes choose the film, by priority', () {
    expect(FilmTemplate.playedFor(['Nightlife']), FilmTemplate.neonNight);
    expect(FilmTemplate.playedFor(['Romantic']), FilmTemplate.goldenVows);
    expect(
      FilmTemplate.chosenFor(['Hiking & camping']),
      FilmTemplate.fieldNotes,
    );
    expect(
      FilmTemplate.playedFor([' hiking & Camping ']),
      FilmTemplate.fieldNotes,
    );
    expect(FilmTemplate.playedFor(['Foodie']), FilmTemplate.skyStory);
    expect(FilmTemplate.playedFor(const []), FilmTemplate.skyStory);
    expect(
      FilmTemplate.playedFor(['Nightlife', 'Romantic']),
      FilmTemplate.goldenVows,
    );
    expect(
      FilmTemplate.playedFor(['Adventure', 'Nightlife']),
      FilmTemplate.neonNight,
    );
  });

  test('Adventure, Road trip and Wildlife pick no film any more (#507)', () {
    for (final vibe in ['Adventure', 'Road trip', 'Wildlife']) {
      expect(FilmTemplate.playedFor([vibe]), FilmTemplate.skyStory);
    }
    expect(
      FilmTemplate.playedFor(['Adventure', 'Hiking & camping']),
      FilmTemplate.fieldNotes,
    );
    expect(
      FilmTemplate.playedFor(['Hiking & camping', 'Nightlife']),
      FilmTemplate.neonNight,
    );
  });

  group('playedForRoute (#507)', () {
    const winter = StoredFilmRoute(
      version: FilmTemplate.routingVersion,
      template: 'golden_vows',
      vibes: ['Chill'],
    );

    test('the stored route names the film while it holds', () {
      // A route the vibes alone wouldn't give (e.g. one routed by facts).
      expect(
        FilmTemplate.playedForRoute(winter, [' chill ']),
        FilmTemplate.goldenVows,
      );
    });

    test('other vibes, an older version or no route: the vibe rules', () {
      expect(
        FilmTemplate.playedForRoute(winter, ['Nightlife']),
        FilmTemplate.neonNight,
      );
      expect(
        FilmTemplate.playedForRoute(
          const StoredFilmRoute(
            version: 1,
            template: 'field_notes',
            vibes: ['Adventure'],
          ),
          ['Adventure'],
        ),
        FilmTemplate.skyStory,
      );
      expect(
        FilmTemplate.playedForRoute(null, ['Hiking & camping']),
        FilmTemplate.fieldNotes,
      );
    });

    test('a route to First Snow plays First Snow (#508)', () {
      expect(
        FilmTemplate.playedForRoute(
          const StoredFilmRoute(
            version: FilmTemplate.routingVersion,
            template: 'first_snow',
            vibes: [],
          ),
          const [],
        ),
        FilmTemplate.firstSnow,
      );
    });

    test('content.film_route parses; anything else is null', () {
      expect(
        storedFilmRouteFromJson({
          'version': 2,
          'template': 'sky_story',
          'reason': 'Default',
          'vibes': ['Chill', 3],
        }),
        const StoredFilmRoute(
          version: 2,
          template: 'sky_story',
          vibes: ['Chill'],
        ),
      );
      expect(storedFilmRouteFromJson(null), isNull);
      expect(storedFilmRouteFromJson({'template': 'sky_story'}), isNull);
    });
  });
}
