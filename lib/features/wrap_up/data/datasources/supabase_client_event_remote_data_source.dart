import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/film_fallback_event.dart';
import 'client_event_remote_data_source.dart';

class SupabaseClientEventRemoteDataSource
    implements ClientEventRemoteDataSource {
  SupabaseClientEventRemoteDataSource({required SupabaseClient client})
    : _client = client;

  final SupabaseClient _client;

  @override
  Future<void> insertFilmFallback(FilmFallbackEvent event) async {
    if (_client.auth.currentUser == null) {
      throw const AuthenticationException(
        message: 'User is not authenticated',
      );
    }
    try {
      // No select after the insert: nobody can read these rows (RLS).
      await _client.from(Tables.clientEvents).insert({
        'kind': 'film_fallback',
        'trip_id': event.tripId,
        'from_template': event.fromTemplate,
        'to_template': event.toTemplate,
        'error': event.error,
        'stack': event.stack,
        'app_version': event.appVersion,
        'device_model': event.deviceModel,
      });
    } on PostgrestException catch (e) {
      throw DatabaseException(message: e.message);
    } on SocketException {
      throw const NetworkException();
    }
  }
}
