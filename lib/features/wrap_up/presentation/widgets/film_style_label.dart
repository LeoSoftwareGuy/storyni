import '../../../../core/l10n/context_l10n.dart';
import '../../domain/film_template.dart';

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
