import 'package:equatable/equatable.dart';

/// The account's side of Film passes (#600), from `film_plan()`: the pass
/// balance, Pro, and whether the first free film is used. The Profile card
/// reads it (PR 4); the options sheet compares it around a Restore.
class FilmPlanEntity extends Equatable {
  const FilmPlanEntity({
    this.passes = 0,
    this.isProActive = false,
    this.proExpiresAt,
    this.proEndedAt,
    this.firstFilmUsed = false,
  });

  /// A refund may leave the balance below 0; shown as 0.
  final int passes;
  final bool isProActive;
  final DateTime? proExpiresAt;
  final DateTime? proEndedAt;
  final bool firstFilmUsed;

  @override
  List<Object?> get props => [
    passes,
    isProActive,
    proExpiresAt,
    proEndedAt,
    firstFilmUsed,
  ];
}
