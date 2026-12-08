import 'package:equatable/equatable.dart';

import 'film_neon_slot.dart';

/// The last director run for a memory (#328, `wrap_ups.director`): the
/// words it picked for the memory's film (#454, #458, #463), why code
/// picked them instead, and what it cost.
/// Read by the debug-only Plan inspector — never shown to users.
class FilmDirectorReport extends Equatable {
  const FilmDirectorReport({
    required this.isPlanned,
    this.problems = const [],
    this.skyProblems = const [],
    this.skySlots = const [],
    this.skyTrims = const [],
    this.skyShownPages,
    this.skyShownPhotos,
    this.skyUnlisted = const [],
    this.goldenVowsOccasion,
    this.goldenVowsProblems = const [],
    this.hasNeonNight = false,
    this.neonNightProblems = const [],
    this.neonSlots = const [],
    this.gvSlots = const [],
    this.gvTrims = const [],
    this.gvShownPages,
    this.gvShownPhotos,
    this.gvUnlisted = const [],
    this.gvTrigger,
    this.fnSlots = const [],
    this.fnTrims = const [],
    this.fnShownScenes,
    this.fnShownPhotos,
    this.fnUnlisted = const [],
    this.fnVariant,
    this.fnVariantReason,
    this.fnChecks = const [],
    this.fsSlots = const [],
    this.fsTrims = const [],
    this.fsShownScenes,
    this.fsShownPhotos,
    this.fsUnlisted = const [],
    this.fsVariant,
    this.fsVariantReason,
    this.fsChecks = const [],
    this.fsReveals,
    this.fsFallback,
    this.fsRuns = const [],
    this.sceneVariety = const [],
    this.template,
    this.routeTemplate,
    this.routeReason,
    this.filmSource,
    this.filmRepairs = const [],
    this.runCount = 0,
    this.attempts = 0,
    this.model = '',
    this.ranAt,
    this.plannablePhotos = 0,
    this.analysedNow = 0,
    this.cachedPhotos = 0,
    this.failedPhotos = 0,
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.estimatedUsd = 0,
  });

  /// `planned`: the director picked the film's words (#463) — false means
  /// code picked every slot.
  final bool isPlanned;
  final List<String> problems;

  /// Why the director's Sky Story words weren't used; empty when they
  /// were.
  final List<String> skyProblems;

  /// Every Sky Story slot (#463), as [neonSlots]. Empty for a run from
  /// before, or for a Golden Vows or Neon Night memory.
  final List<FilmNeonSlot> skySlots;

  /// What Sky Story gave up for its length, in order.
  final List<String> skyTrims;

  /// "N / M photos on pages" (the mosaic holds the rest).
  final int? skyShownPages;
  final int? skyShownPhotos;

  /// Notes on no page, each "its text — why".
  final List<String> skyUnlisted;

  /// The occasion of the run's Golden Vows section (#346); null when the
  /// director chose another occasion or its section stayed invalid.
  final String? goldenVowsOccasion;

  /// Why the section stayed invalid; empty when there is one, or when the
  /// director left it out on purpose.
  final List<String> goldenVowsProblems;

  /// The run produced a Neon Night section (#363).
  final bool hasNeonNight;

  /// Why the Neon Night section stayed invalid; empty when there is one,
  /// or when the director left it out on purpose.
  final List<String> neonNightProblems;

  /// Every Neon Night slot (#454): its candidates, the director's pick,
  /// what plays and why. Empty for a run from before.
  final List<FilmNeonSlot> neonSlots;

  /// Every Golden Vows slot (#458), as [neonSlots]. Empty for a run from
  /// before.
  final List<FilmNeonSlot> gvSlots;

  /// What the album gave up for its length (#458), in order.
  final List<String> gvTrims;

  /// "N / M photos shown" on the album's pages (the heart holds them all).
  final int? gvShownPages;
  final int? gvShownPhotos;

  /// Notes on no main page, each "its text — why".
  final List<String> gvUnlisted;

  /// What made it a wedding, engagement…: "«свадьба» in note n1"; null
  /// = romance (nothing did).
  final String? gvTrigger;

  /// Every Field Notes slot (#495), as [neonSlots]. Empty unless the
  /// memory's film is Field Notes.
  final List<FilmNeonSlot> fnSlots;

  /// What Field Notes gave up for its length (#495), in order.
  final List<String> fnTrims;

  /// "N / M photos in scenes" (the finale's mosaic holds them all).
  final int? fnShownScenes;
  final int? fnShownPhotos;

  /// Notes shown nowhere in the film, each "its text — why".
  final List<String> fnUnlisted;

  /// `route` or `camp`, and why code chose it.
  final String? fnVariant;
  final String? fnVariantReason;

  /// The design's rhythm rules, each "✓ rule" or "✗ rule — note".
  final List<String> fnChecks;

  /// First Snow (#508): its slots (the same shape as Neon's), what it gave
  /// up for its length, "N / M photos in scenes", notes shown nowhere,
  /// `footprints` or `snowfall` and why, the design's rules, the reveal
  /// count, the last-resort note (null when a cut fitted) and the cuts it
  /// tried ("group 1 · long · 61.2 s · score 3.1 ✓").
  final List<FilmNeonSlot> fsSlots;
  final List<String> fsTrims;
  final int? fsShownScenes;
  final int? fsShownPhotos;
  final List<String> fsUnlisted;
  final String? fsVariant;
  final String? fsVariantReason;
  final List<String> fsChecks;
  final int? fsReveals;
  final String? fsFallback;
  final List<String> fsRuns;

  /// The played film's scene choices (#503): per scene, which types fitted
  /// its photos and why this one ("specimen · day 2: fits …").
  final List<String> sceneVariety;

  /// The film the director picked words for (#433): `golden_vows`,
  /// `neon_night`, `field_notes` or `sky_story`; null for a run from before.
  final String? template;

  /// The memory's route (#507, `content.film_route`): the template the
  /// rules chose (`first_snow` too, once it ships) and why — "Hiking &
  /// camping vibe", "Winter: 42 % snow photos". Null before #507.
  final String? routeTemplate;
  final String? routeReason;

  /// Where that film's section came from: `director` (repaired where it
  /// had to be) or `code`; null for Sky Story or an older run.
  final String? filmSource;

  /// Every repair the section needed, with its reason (#433).
  final List<String> filmRepairs;

  /// Runs for this memory so far (automatic re-runs are capped).
  final int runCount;
  final int attempts;
  final String model;
  final DateTime? ranAt;
  final int plannablePhotos;
  final int analysedNow;
  final int cachedPhotos;
  final int failedPhotos;
  final int inputTokens;
  final int outputTokens;
  final double estimatedUsd;

  @override
  List<Object?> get props => [
    isPlanned,
    problems,
    skyProblems,
    skySlots,
    skyTrims,
    skyShownPages,
    skyShownPhotos,
    skyUnlisted,
    goldenVowsOccasion,
    goldenVowsProblems,
    hasNeonNight,
    neonNightProblems,
    neonSlots,
    gvSlots,
    gvTrims,
    gvShownPages,
    gvShownPhotos,
    gvUnlisted,
    gvTrigger,
    fnSlots,
    fnTrims,
    fnShownScenes,
    fnShownPhotos,
    fnUnlisted,
    fnVariant,
    fnVariantReason,
    fnChecks,
    fsSlots,
    fsTrims,
    fsShownScenes,
    fsShownPhotos,
    fsUnlisted,
    fsVariant,
    fsVariantReason,
    fsChecks,
    fsReveals,
    fsFallback,
    fsRuns,
    sceneVariety,
    template,
    routeTemplate,
    routeReason,
    filmSource,
    filmRepairs,
    runCount,
    attempts,
    model,
    ranAt,
    plannablePhotos,
    analysedNow,
    cachedPhotos,
    failedPhotos,
    inputTokens,
    outputTokens,
    estimatedUsd,
  ];
}
