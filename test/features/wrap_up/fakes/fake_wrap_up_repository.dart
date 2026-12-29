import 'package:fpdart/fpdart.dart';
import 'package:traviato/features/wrap_up/domain/entities/film_preview_days.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_cover_photo.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_dates.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_field_notes.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_first_snow.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_sunkissed.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_entity.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_film_cut.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_flurry_leftovers.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_footnote.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_invitation.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_keepsake.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_moment.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_sky.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_golden_vows.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_neon_night.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_unlock.dart';
import 'package:traviato/features/wrap_up/domain/film_template.dart';
import 'package:traviato/features/wrap_up/domain/repositories/wrap_up_repository.dart';

class FakeWrapUpRepository implements WrapUpRepository {
  Either<Failure, WrapUpEntity>? getOrGenerateResult;
  Either<Failure, void>? publishResult;
  var getOrGenerateCallCount = 0;
  String? lastLanguage;
  var publishCallCount = 0;

  Either<Failure, void>? rebuildKeptResult;
  var rebuildKeptCallCount = 0;

  /// The server's answer to [previewFilm] (#628), by vibes. Default: the
  /// vibe rules alone (Romantic, Nightlife, Hiking & camping, else Sky
  /// Story); a test sets it for a film routed by facts.
  FilmTemplate Function(List<String> vibes) filmFor = _byVibes;

  /// Set to fail every [previewFilm] (offline).
  Failure? previewFailure;
  final previewedVibes = <List<String>>[];

  static FilmTemplate _byVibes(List<String> vibes) => vibes.contains('Romantic')
      ? FilmTemplate.goldenVows
      : vibes.contains('Nightlife')
      ? FilmTemplate.neonNight
      : vibes.contains('Hiking & camping')
      ? FilmTemplate.fieldNotes
      : FilmTemplate.skyStory;

  @override
  Future<Either<Failure, FilmTemplate>> previewFilm(
    String tripId,
    List<String> vibes,
  ) async {
    previewedVibes.add(vibes);
    final failure = previewFailure;
    return failure != null ? Left(failure) : Right(filmFor(vibes));
  }

  /// Delays [getOrGenerate] so tests can observe the loading state.
  Duration delay = Duration.zero;

  @override
  Future<Either<Failure, WrapUpEntity>> getOrGenerate(
    String tripId, {
    required String language,
  }) async {
    getOrGenerateCallCount++;
    lastLanguage = language;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return getOrGenerateResult ?? Right(buildWrapUpEntity());
  }

  /// Whether the memory has a film already (#672).
  Either<Failure, bool> hasFilmResult = const Right(true);

  @override
  Future<Either<Failure, bool>> hasFilm(String tripId) async => hasFilmResult;

  @override
  Future<Either<Failure, void>> publish(String tripId) async {
    publishCallCount++;
    return publishResult ?? const Right(null);
  }

  @override
  Future<Either<Failure, void>> rebuildKept(
    String tripId, {
    required String language,
  }) async {
    rebuildKeptCallCount++;
    return rebuildKeptResult ?? const Right(null);
  }
}

WrapUpEntity buildWrapUpEntity({
  WrapUpFilmCut? cut,
  int momentSlots = 8,
  WrapUpDates? dates,
  WrapUpCoverPhoto? coverPhoto,
  WrapUpInvitation? invitation,
  List<String> bridges = const ['', '', ''],
  List<WrapUpMoment> moments = const [],
  WrapUpFlurryLeftovers flurryLeftovers = const WrapUpFlurryLeftovers(),
  WrapUpFootnote? footnote,
  WrapUpUnlock? unlock,
  WrapUpKeepsake? keepsake,
  DateTime? generatedAt,
  DateTime? publishedAt,
  WrapUpSky? sky,
  WrapUpGoldenVows? goldenVows,
  WrapUpNeonNight? neonNight,
  WrapUpFieldNotes? fieldNotes,
  WrapUpFirstSnow? firstSnow,
  WrapUpSunkissed? sunkissed,
  bool refreshCapped = false,
  bool isPreview = false,
  FilmPreviewDays? previewDays,
}) {
  return WrapUpEntity(
    cut: cut,
    momentSlots: momentSlots,
    dates: dates ?? const WrapUpDates(formatted: '1–5 June 2026'),
    coverPhoto: coverPhoto ?? const WrapUpCoverPhoto(imagePath: 'asset:hero'),
    invitation:
        invitation ??
        const WrapUpInvitation(line1: 'Five days.', line2: 'One long road.'),
    bridges: bridges,
    moments: moments,
    flurryLeftovers: flurryLeftovers,
    footnote:
        footnote ??
        const WrapUpFootnote(photoCount: 0, bonusCompletedCount: 0, stars: 0),
    unlock: unlock,
    keepsake:
        keepsake ??
        const WrapUpKeepsake(
          titleLine1: 'Dolomites,',
          titleLine2: 'slowly',
          closingQuote: "This one you'll keep.",
        ),
    generatedAt: generatedAt ?? DateTime(2026, 1, 1),
    publishedAt: publishedAt,
    sky: sky,
    goldenVows: goldenVows,
    neonNight: neonNight,
    fieldNotes: fieldNotes,
    firstSnow: firstSnow,
    sunkissed: sunkissed,
    refreshCapped: refreshCapped,
    isPreview: isPreview,
    previewDays: previewDays,
  );
}
