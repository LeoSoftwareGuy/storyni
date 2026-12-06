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

  /// The film [vibes] play today.
  static FilmTemplate playedFor(Iterable<String> vibes) {
    final chosen = chosenFor(vibes);
    return playsAs[chosen] ?? chosen;
  }
}
