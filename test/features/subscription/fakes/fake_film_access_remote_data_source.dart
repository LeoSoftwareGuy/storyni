import 'package:traviato/core/errors/exceptions.dart';
import 'package:traviato/features/subscription/data/datasources/film_access_remote_data_source.dart';
import 'package:traviato/features/subscription/data/models/film_access_model.dart';
import 'package:traviato/features/subscription/data/models/film_plan_model.dart';

class FakeFilmAccessRemoteDataSource implements FilmAccessRemoteDataSource {
  FilmPlanModel plan = const FilmPlanModel();
  Object? planError;

  /// Successive answers of [unlockFilm]; a [NoFilmPassException] entry is
  /// thrown. Repeats the last once exhausted.
  List<Object> unlockResults = [
    const FilmAccessModel(isFull: true, passes: 0),
  ];
  final unlockCalls = <String>[];
  String? firstFilmTripId;

  @override
  Future<bool> holdsFirstFilm(String tripId) async => tripId == firstFilmTripId;

  @override
  Future<FilmAccessModel> filmAccess(String tripId) async =>
      const FilmAccessModel(isFull: false);

  @override
  Future<FilmAccessModel> startFilm(String tripId) async =>
      const FilmAccessModel(isFull: false);

  @override
  Future<FilmAccessModel> unlockFilm(String tripId) async {
    final i = unlockCalls.length < unlockResults.length
        ? unlockCalls.length
        : unlockResults.length - 1;
    unlockCalls.add(tripId);
    final r = unlockResults[i];
    if (r is AppException) throw r;
    return r as FilmAccessModel;
  }

  @override
  Future<FilmPlanModel> filmPlan() async {
    if (planError != null) throw planError!;
    return plan;
  }
}
