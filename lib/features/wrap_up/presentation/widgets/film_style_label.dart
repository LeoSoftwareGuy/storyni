import '../../../../core/l10n/context_l10n.dart';
import '../../domain/film_template.dart';

/// The name of the film [vibes] play (#433) — "Neon Night". Shared by the
/// Journal's "Film style" line and the edit sheet's vibes (#484).
String filmStyleLabel(AppLocalizations l10n, Iterable<String> vibes) =>
    switch (FilmTemplate.playedFor(vibes)) {
      FilmTemplate.goldenVows => l10n.film_styleGoldenVows,
      FilmTemplate.neonNight => l10n.film_styleNeonNight,
      FilmTemplate.fieldNotes => l10n.film_styleFieldNotes,
      FilmTemplate.skyStory => l10n.film_styleSkyStory,
    };
