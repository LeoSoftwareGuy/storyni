import 'package:equatable/equatable.dart';

/// The days a preview's end card names (#600, FILM_PASSES.md §4), from
/// `content.preview`: the journal days still to come after the preview
/// stops, from chapter 2's first day to the memory's last. Day numbers,
/// not dates (1 = the memory's first day).
class FilmPreviewDays extends Equatable {
  const FilmPreviewDays({
    required this.chapters,
    required this.fromDay,
    required this.lastDay,
  });

  /// The film's chapters.
  final int chapters;

  /// Chapter 2's first day; null with one chapter.
  final int? fromDay;

  /// The memory's last day (its day count).
  final int lastDay;

  /// No days part on the card: a single-day memory, or a film of one
  /// chapter.
  bool get hasDays => lastDay > 1 && fromDay != null;

  /// Only one day to come: "Day 6".
  bool get isOneDay => hasDays && fromDay! >= lastDay;

  @override
  List<Object?> get props => [chapters, fromDay, lastDay];
}

/// `content.preview`, or null when the content has none (a film kept
/// before Film passes, an older server).
FilmPreviewDays? parseFilmPreviewDays(Map<String, dynamic> content) {
  final json = content['preview'];
  if (json is! Map) return null;
  int? asInt(Object? v) => v is num ? v.toInt() : null;
  final lastDay = asInt(json['last_day']);
  if (lastDay == null) return null;
  return FilmPreviewDays(
    chapters: asInt(json['chapters']) ?? 0,
    fromDay: asInt(json['from_day']),
    lastDay: lastDay < 1 ? 1 : lastDay,
  );
}
