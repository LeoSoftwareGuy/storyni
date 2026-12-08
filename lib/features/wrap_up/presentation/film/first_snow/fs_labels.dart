import '../../../domain/entities/wrap_up_first_snow.dart';

/// First Snow's fixed words (#508, the engine's `LABELS`) in the film's
/// language — the memory's notes', never the phone's: day labels, the
/// ending's counts, the dates and the signature. Russian counts take their
/// plural by number (1 день, 2 дня, 5 дней); Russian dates put the month
/// in the genitive (16 января), the signature in the nominative (Январь).
class FsLabels {
  const FsLabels._(this.language);

  factory FsLabels.of(String language) =>
      language == 'ru' ? const FsLabels._('ru') : const FsLabels._('en');

  /// `en` or `ru`.
  final String language;

  bool get _ru => language == 'ru';

  static const _monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _monthsRu = [
    'январь',
    'февраль',
    'март',
    'апрель',
    'май',
    'июнь',
    'июль',
    'август',
    'сентябрь',
    'октябрь',
    'ноябрь',
    'декабрь',
  ];
  static const _monthsRuOf = [
    'января',
    'февраля',
    'марта',
    'апреля',
    'мая',
    'июня',
    'июля',
    'августа',
    'сентября',
    'октября',
    'ноября',
    'декабря',
  ];

  /// "Day 3" / "День 3".
  String day(int n) => _ru ? 'День $n' : 'Day $n';

  /// "Days 2–3" / "Дни 2–3".
  String days(int a, int b) => _ru ? 'Дни $a–$b' : 'Days $a–$b';

  /// A chapter's label: one day or a range.
  String dayRange(int first, int last) =>
      first == last ? day(first) : days(first, last);

  /// The engine's `plRu`: the form for [n] of one / few / many.
  static String plRu(int n, String one, String few, String many) {
    final m = n % 10;
    final h = n % 100;
    if (m == 1 && h != 11) return one;
    if (m >= 2 && m <= 4 && (h < 10 || h >= 20)) return few;
    return many;
  }

  String _count(
    int n,
    String en1,
    String enN,
    String ru1,
    String ru2,
    String ru5,
  ) => _ru ? '$n ${plRu(n, ru1, ru2, ru5)}' : '$n ${n == 1 ? en1 : enN}';

  String countDays(int n) => _count(n, 'day', 'days', 'день', 'дня', 'дней');

  String countPhotos(int n) =>
      _count(n, 'photo', 'photos', 'фото', 'фото', 'фото');

  String countNotes(int n) =>
      _count(n, 'note', 'notes', 'заметка', 'заметки', 'заметок');

  String countPlaces(int n) =>
      _count(n, 'place', 'places', 'место', 'места', 'мест');

  /// The ending's counts: zero counts hidden, places from 2.
  String counts(WrapUpFsCounts c) => [
    if (c.days > 0) countDays(c.days),
    if (c.photos > 0) countPhotos(c.photos),
    if (c.notes > 0) countNotes(c.notes),
    if (c.places > 1) countPlaces(c.places),
  ].join('  ·  ');

  /// The month of [d] in a date ("16 January 2027" / "16 января 2027").
  String _monthOf(DateTime d) => (_ru ? _monthsRuOf : _monthsEn)[d.month - 1];

  /// The memory's dates: "16 January 2027", "8–12 February 2027",
  /// "28 February – 3 March 2027", or with both years across a new year.
  String dates(DateTime? start, DateTime? end) {
    if (start == null) return '';
    final e = end ?? start;
    String full(DateTime d) => '${d.day} ${_monthOf(d)} ${d.year}';
    if (e.year == start.year && e.month == start.month && e.day == start.day) {
      return full(start);
    }
    if (e.year != start.year) return '${full(start)} – ${full(e)}';
    if (e.month != start.month) {
      return '${start.day} ${_monthOf(start)} – ${full(e)}';
    }
    return '${start.day}–${full(e)}';
  }

  /// The signature: "Anna · February 2027" / "Анна · Февраль 2027".
  String signature(String? firstName, DateTime? start) {
    final month = start == null
        ? null
        : '${_capital((_ru ? _monthsRu : _monthsEn)[start.month - 1])} '
              '${start.year}';
    return [?firstName, ?month].join(' · ');
  }

  static String _capital(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
