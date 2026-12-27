/// The films a memory can play. Which one is the server's choice
/// (`generate_wrap_up`'s routing, #507: vibes, then the photos' winter and
/// warm facts); the app never routes, it asks (#628, `previewFilm`).
enum FilmTemplate {
  goldenVows('golden_vows'),
  neonNight('neon_night'),
  fieldNotes('field_notes'),
  firstSnow('first_snow'),
  sunkissed('sunkissed'),
  skyStory('sky_story');

  const FilmTemplate(this.code);

  /// The id the edge function uses.
  final String code;

  /// The template with [code]; null for one the app doesn't know.
  static FilmTemplate? byCode(String code) {
    for (final t in values) {
      if (t.code == code) return t;
    }
    return null;
  }
}
