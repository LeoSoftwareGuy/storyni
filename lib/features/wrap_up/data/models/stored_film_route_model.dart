import '../../domain/entities/stored_film_route.dart';

/// Reads `content.film_route` (#507); null for anything else — a film
/// built before routing was stored, or none yet.
StoredFilmRoute? storedFilmRouteFromJson(dynamic json) {
  if (json is! Map) return null;
  final version = json['version'];
  final template = json['template'];
  final vibes = json['vibes'];
  if (version is! int || template is! String || vibes is! List) return null;
  return StoredFilmRoute(
    version: version,
    template: template,
    vibes: vibes.whereType<String>().toList(),
  );
}
