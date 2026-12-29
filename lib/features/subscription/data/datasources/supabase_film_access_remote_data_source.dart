import 'dart:io';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/film_access_model.dart';
import '../models/film_plan_model.dart';
import 'film_access_remote_data_source.dart';

class SupabaseFilmAccessRemoteDataSource implements FilmAccessRemoteDataSource {
  SupabaseFilmAccessRemoteDataSource({required SupabaseClient client})
    : _client = client;

  final SupabaseClient _client;

  @override
  Future<FilmAccessModel> filmAccess(String tripId) =>
      _call(DBFunctions.filmAccess, tripId);

  @override
  Future<FilmAccessModel> startFilm(String tripId) =>
      _call(DBFunctions.startFilm, tripId);

  @override
  Future<FilmAccessModel> unlockFilm(String tripId) =>
      _call(DBFunctions.unlockFilm, tripId);

  @override
  Future<FilmPlanModel> filmPlan() async =>
      FilmPlanModel.fromJson(await _rpc(DBFunctions.filmPlan, const {}));

  @override
  Future<bool> holdsFirstFilm(String tripId) => _guard(() async {
    final row = await _client
        .from(Tables.filmUnlocks)
        .select('unlocked_by')
        .eq('trip_id', tripId)
        .maybeSingle();
    return row?['unlocked_by'] == 'first';
  });

  Future<FilmAccessModel> _call(String function, String tripId) async =>
      FilmAccessModel.fromJson(await _rpc(function, {'p_trip_id': tripId}));

  Future<Object?> _rpc(String function, Map<String, dynamic> params) =>
      _guard(() => _client.rpc<dynamic>(function, params: params));

  Future<T> _guard<T>(Future<T> Function() call) async {
    if (_client.auth.currentUser == null) {
      throw const AuthenticationException(
        message: 'User is not authenticated',
      );
    }
    try {
      return await call();
    } on PostgrestException catch (e) {
      throw switch (e.code) {
        PostgresErrors.noFilmPass => NoFilmPassException(message: e.message),
        PostgresErrors.filmNotReady => FilmNotReadyException(
          message: e.message,
        ),
        PostgresErrors.insufficientPrivilege => PermissionException(
          message: e.message,
        ),
        _ => DatabaseException(message: e.message),
      };
    } on SocketException {
      throw const NetworkException();
    } on ClientException {
      // How the HTTP client reports no connection (it wraps the socket
      // error).
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }
}
