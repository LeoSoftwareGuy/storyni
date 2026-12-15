/// The part of a day a chapter covers when a film splits the day (#561):
/// "Day 1 · morning" (before 12:00), "· afternoon" (12–17), "· evening"
/// (from 17:00, and after midnight, the evening's). Decided by the edge
/// function from most of the part's photos.
enum FilmDayPart {
  morning,
  afternoon,
  evening;

  /// The server's value (`morning`, `afternoon`, `evening`), else null.
  static FilmDayPart? parse(Object? value) => switch (value) {
    'morning' => FilmDayPart.morning,
    'afternoon' => FilmDayPart.afternoon,
    'evening' => FilmDayPart.evening,
    _ => null,
  };

  /// The word in a film's language (`en` / `ru`).
  String word({required bool ru}) => switch (this) {
    FilmDayPart.morning => ru ? 'утро' : 'morning',
    FilmDayPart.afternoon => ru ? 'день' : 'afternoon',
    FilmDayPart.evening => ru ? 'вечер' : 'evening',
  };

  /// [label] with this part: "Day 1 · morning".
  String after(String label, {required bool ru}) => '$label · ${word(ru: ru)}';
}
