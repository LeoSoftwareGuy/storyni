import '../models/wrap_up_model.dart';

abstract interface class WrapUpRemoteDataSource {
  Future<WrapUpModel> getOrGenerate(String tripId, {required String language});

  /// Whether the memory has a film already, kept or a draft (#672).
  Future<bool> hasFilm(String tripId);

  Future<void> publish(String tripId);

  /// Re-assembles a kept film from the current photos and picks (#294).
  Future<void> rebuildKept(String tripId, {required String language});

  /// The template code the server would play for the memory with [vibes]
  /// (#628: `generate_wrap_up`'s `route_preview`; builds nothing, no AI).
  Future<String> previewFilm(String tripId, List<String> vibes);
}
