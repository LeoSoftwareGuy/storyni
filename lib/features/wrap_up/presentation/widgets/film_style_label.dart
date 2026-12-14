import '../../../../core/l10n/context_l10n.dart';
import '../../domain/entities/stored_film_route.dart';
import '../../domain/film_template.dart';

/// The name of the film a memory plays (#433) — "Neon Night": its stored
/// [route] when there is one that still holds (#507), else what [vibes]
/// choose. Shared by the Journal's "Film style" line and the edit sheet's
/// vibes (#484).
String filmStyleLabel(
  AppLocalizations l10n,
  Iterable<String> vibes, {
  StoredFilmRoute? route,
}) => filmTemplateLabel(l10n, FilmTemplate.playedForRoute(route, vibes));

/// The name of [template].
String filmTemplateLabel(AppLocalizations l10n, FilmTemplate template) =>
    switch (template) {
      FilmTemplate.goldenVows => l10n.film_styleGoldenVows,
      FilmTemplate.neonNight => l10n.film_styleNeonNight,
      FilmTemplate.fieldNotes => l10n.film_styleFieldNotes,
      FilmTemplate.firstSnow => l10n.film_styleFirstSnow,
      FilmTemplate.sunkissed => l10n.film_styleSunkissed,
      FilmTemplate.skyStory => l10n.film_styleSkyStory,
    };
