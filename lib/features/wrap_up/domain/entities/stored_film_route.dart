import 'package:equatable/equatable.dart';

/// A draft's film route (#507, `wrap_ups.content.film_route`): the film the
/// edge function routed it to when the film was first built — from its
/// vibes and, for winter, its photos — kept on later opens.
class StoredFilmRoute extends Equatable {
  const StoredFilmRoute({
    required this.version,
    required this.template,
    required this.vibes,
  });

  /// The routing rules' version it was made with.
  final int version;

  /// The template code it chose (`first_snow` too, once that ships).
  final String template;

  /// The vibes it was routed from: other vibes are routed again.
  final List<String> vibes;

  @override
  List<Object?> get props => [version, template, vibes];
}
