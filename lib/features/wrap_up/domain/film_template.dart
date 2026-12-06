import 'entities/stored_film_route.dart';

/// The film a memory plays (#433) — the vibe rules of
/// `supabase/functions/generate_wrap_up/film_templates.json`
/// (`film_template_test.dart` fails if they disagree). The edge function
/// routes it before the director runs (#507: facts over vibes), and the
/// director can't change it. The server's winter rule (First Snow) reads
/// photos and is off until that film ships, so these vibe rules name the
/// film the server routes to.
enum FilmTemplate {
  goldenVows('golden_vows'),
  neonNight('neon_night'),
  fieldNotes('field_notes'),
  skyStory('sky_story');

  const FilmTemplate(this.code);

  /// The id the edge function uses.
  final String code;

  /// The vibe rules in priority order: the first with a vibe of the memory
  /// wins (Romantic > Nightlife > Hiking & camping > the rest). Adventure,
  /// Road trip and Wildlife choose no film since #507.
  static const priority = <(FilmTemplate, List<String>)>[
    (FilmTemplate.goldenVows, ['Romantic']),
    (FilmTemplate.neonNight, ['Nightlife']),
    (FilmTemplate.fieldNotes, ['Hiking & camping']),
  ];

  /// No rule matched.
  static const fallback = FilmTemplate.skyStory;

  /// What a template plays as until its player ships: none since Field
  /// Notes' (#494).
  static const playsAs = <FilmTemplate, FilmTemplate>{};

  /// The template [vibes] choose. Vibes match ignoring case and spacing.
  static FilmTemplate chosenFor(Iterable<String> vibes) {
    final own = {for (final v in vibes) v.trim().toLowerCase()};
    for (final (template, ruleVibes) in priority) {
      if (ruleVibes.any((v) => own.contains(v.toLowerCase()))) return template;
    }
    return fallback;
  }

  /// The routing rules' version (#507, `routingVersion` in the JSON): a
  /// stored route made with another version is routed again.
  static const routingVersion = 2;

  /// The template with [code]; null for one the app doesn't play
  /// (`first_snow`, until it ships).
  static FilmTemplate? byCode(String code) {
    for (final t in values) {
      if (t.code == code) return t;
    }
    return null;
  }

  /// The film a memory with [vibes] plays (#507): its stored [route] while
  /// the edge function keeps it — same routing version, same vibes — else
  /// the vibe rules (what a new or re-routed film gets). A route to a film
  /// the app can't play yet (First Snow) plays [fallback], as the server
  /// does.
  static FilmTemplate playedForRoute(
    StoredFilmRoute? route,
    Iterable<String> vibes,
  ) {
    if (route != null &&
        route.version == routingVersion &&
        _vibeKey(route.vibes) == _vibeKey(vibes)) {
      final routed = byCode(route.template) ?? fallback;
      return playsAs[routed] ?? routed;
    }
    return playedFor(vibes);
  }

  static String _vibeKey(Iterable<String> vibes) =>
      ({for (final v in vibes) v.trim().toLowerCase()}.toList()..sort()).join(
        '|',
      );

  /// The film [vibes] play today.
  static FilmTemplate playedFor(Iterable<String> vibes) {
    final chosen = chosenFor(vibes);
    return playsAs[chosen] ?? chosen;
  }
}
