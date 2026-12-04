import '../../../trip/domain/entities/trip_place.dart';
import '../../domain/country_backfill.dart';

abstract interface class CountryBackfillRemoteDataSource {
  Future<List<BackfillPhoto>> photosWithoutCountry();

  Future<List<BackfillTrip>> tripsWithoutCountry();

  Future<void> setPhotoCountries(Map<String, String> byId);

  Future<void> setTripPlaces(Map<String, TripPlace> byId);

  Future<void> checkAchievements();
}
