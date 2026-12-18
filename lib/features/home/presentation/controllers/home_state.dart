import 'package:equatable/equatable.dart';

import '../../../trip/domain/entities/trip_card_entity.dart';

class HomeState extends Equatable {
  const HomeState({required this.trips});

  final List<TripCardEntity> trips;

  bool get isEmpty => trips.isEmpty;

  List<TripCardEntity> get _activeByStartDate {
    final active =
        trips
            .where(
              (t) =>
                  t.status == TripStatus.current ||
                  t.status == TripStatus.upcoming,
            )
            .toList()
          ..sort((a, b) => a.startDate!.compareTo(b.startDate!));
    return active;
  }

  /// The single soonest current/upcoming trip, featured as the "Up next"
  /// hero card. Null when nothing is running or on the calendar yet.
  TripCardEntity? get heroTrip =>
      _activeByStartDate.isEmpty ? null : _activeByStartDate.first;

  /// Current/upcoming trips after the hero, for the "Coming up" row.
  List<TripCardEntity> get upcomingTrips {
    final active = _activeByStartDate;
    return active.length <= 1 ? const [] : active.sublist(1);
  }

  /// Finished trips, most recently ended first.
  List<TripCardEntity> get _finishedNewestFirst =>
      trips.where((t) => t.status == TripStatus.finished).toList()..sort(
        (a, b) =>
            (b.endDate ?? b.createdAt).compareTo(a.endDate ?? a.createdAt),
      );

  /// Finished memories whose film isn't kept yet, newest first: the "Ready
  /// to keep" section (#573).
  List<TripCardEntity> get readyToKeepTrips =>
      _finishedNewestFirst.where((t) => !t.isKeptForever).toList();

  /// Finished memories whose film is kept, newest first: "Kept forever".
  List<TripCardEntity> get keptTrips =>
      _finishedNewestFirst.where((t) => t.isKeptForever).toList();

  HomeState copyWith({List<TripCardEntity>? trips}) =>
      HomeState(trips: trips ?? this.trips);

  @override
  List<Object?> get props => [trips];
}
