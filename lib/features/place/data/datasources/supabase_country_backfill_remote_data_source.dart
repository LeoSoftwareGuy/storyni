import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../trip/domain/entities/trip_place.dart';
import '../../domain/country_backfill.dart';
import 'country_backfill_remote_data_source.dart';

/// Supabase reads and writes for the country backfill (#487). Owner-only
/// through RLS: a user only ever sees and updates their own rows.
class SupabaseCountryBackfillRemoteDataSource
    implements CountryBackfillRemoteDataSource {
  SupabaseCountryBackfillRemoteDataSource({required SupabaseClient client})
    : _client = client;

  final SupabaseClient _client;

  @override
  Future<List<BackfillPhoto>> photosWithoutCountry() => _guard(() async {
    final rows = await _client
        .from(Tables.photos)
        .select('id, lat, lng')
        .isFilter('country_code', null)
        .not('lat', 'is', null)
        .not('lng', 'is', null);
    return [
      for (final row in rows)
        BackfillPhoto(
          id: row['id'] as String,
          lat: (row['lat'] as num).toDouble(),
          lng: (row['lng'] as num).toDouble(),
        ),
    ];
  });

  @override
  Future<List<BackfillTrip>> tripsWithoutCountry() => _guard(() async {
    final rows = await _client
        .from(Tables.trips)
        .select('id, destination')
        .isFilter('country_code', null)
        .not('destination', 'is', null);
    return [
      for (final row in rows)
        BackfillTrip(
          id: row['id'] as String,
          destination: row['destination'] as String,
        ),
    ];
  });

  /// One update per country, not per photo.
  @override
  Future<void> setPhotoCountries(Map<String, String> byId) => _guard(() async {
    final idsByCode = <String, List<String>>{};
    byId.forEach((id, code) => (idsByCode[code] ??= []).add(id));
    for (final MapEntry(key: code, value: ids) in idsByCode.entries) {
      await _client
          .from(Tables.photos)
          .update({'country_code': code})
          .inFilter('id', ids);
    }
  });

  @override
  Future<void> setTripPlaces(Map<String, TripPlace> byId) => _guard(() async {
    for (final MapEntry(key: id, value: place) in byId.entries) {
      await _client
          .from(Tables.trips)
          .update({
            'country_code': place.countryCode,
            'place_city': place.city,
            'place_lat': place.lat,
            'place_lng': place.lng,
          })
          .eq('id', id);
    }
  });

  @override
  Future<void> checkAchievements() =>
      _guard(() => _client.rpc<void>(DBFunctions.checkAchievements));

  Future<T> _guard<T>(Future<T> Function() run) async {
    if (_client.auth.currentUser == null) {
      throw const AuthenticationException(
        message: 'User is not authenticated',
      );
    }
    try {
      return await run();
    } on PostgrestException catch (e) {
      if (e.code == PostgresErrors.insufficientPrivilege) {
        throw PermissionException(message: e.message);
      }
      throw DatabaseException(message: e.message);
    } on SocketException {
      throw const NetworkException();
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }
}
