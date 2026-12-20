import 'film_preview_days.dart';
import 'package:equatable/equatable.dart';

import 'film_clock.dart';
import 'wrap_up_cover_photo.dart';
import 'wrap_up_dates.dart';
import 'wrap_up_film_cut.dart';
import 'wrap_up_flurry_leftovers.dart';
import 'wrap_up_footnote.dart';
import 'wrap_up_invitation.dart';
import 'wrap_up_keepsake.dart';
import 'wrap_up_moment.dart';
import 'wrap_up_photo_ref.dart';
import 'wrap_up_field_notes.dart';
import 'wrap_up_first_snow.dart';
import 'wrap_up_sunkissed.dart';
import 'wrap_up_golden_vows.dart';
import 'wrap_up_neon_night.dart';
import 'wrap_up_sky.dart';
import 'wrap_up_unlock.dart';

/// The generated Wrap-Up Film data (docs/data-model.md `wrap_ups`, #125's
/// schema). Every field is parsed defensively at the data layer — a
/// malformed field falls back to an empty/neutral default rather than
/// throwing, so playback degrades gracefully instead of crashing (#126 AC).
class WrapUpEntity extends Equatable {
  const WrapUpEntity({
    this.cut,
    this.momentSlots = 8,
    required this.dates,
    required this.coverPhoto,
    required this.invitation,
    this.bridges = const ['', '', ''],
    this.moments = const [],
    this.flurryLeftovers = const WrapUpFlurryLeftovers(),
    required this.footnote,
    this.unlock,
    required this.keepsake,
    required this.generatedAt,
    this.publishedAt,
    this.sky,
    this.goldenVows,
    this.neonNight,
    this.fieldNotes,
    this.firstSnow,
    this.sunkissed,
    this.clock = FilmClock.phone,
    this.refreshCapped = false,
    this.previewDays,
    this.isPreview = false,
  });

  /// Each photo's and note's place clock (#461); the phone's for a film
  /// kept before it.
  final FilmClock clock;

  /// The generator's resolved film plan (#151); `null` for a wrap-up
  /// generated before cuts existed, which plays exactly as it always did.
  final WrapUpFilmCut? cut;

  /// The moment layout the film was built for (#304): 16, or 8 for a film
  /// made before it (or for an older app build). Places the bridges.
  final int momentSlots;

  final WrapUpDates dates;
  final WrapUpCoverPhoto coverPhoto;
  final WrapUpInvitation invitation;

  /// Always exactly 3 entries — AI text, never a photograph.
  final List<String> bridges;
  final List<WrapUpMoment> moments;
  final WrapUpFlurryLeftovers flurryLeftovers;
  final WrapUpFootnote footnote;
  final WrapUpUnlock? unlock;
  final WrapUpKeepsake keepsake;
  final DateTime generatedAt;
  final DateTime? publishedAt;

  /// Sky Story's pages (#345), read from `content.sky`; null on kept films
  /// and on memories without photos, which play the classic film.
  final WrapUpSky? sky;

  /// The Golden Vows album (#346), from `content.golden_vows`: only for a
  /// memory the director read as a wedding, engagement, anniversary or date
  /// night. Plays before [sky].
  final WrapUpGoldenVows? goldenVows;

  /// The Neon Night party film (#363), from `content.neon_night`: only for
  /// a memory the director read as a party, rave, club night, festival,
  /// concert or night out. Plays after [goldenVows], before [sky].
  final WrapUpNeonNight? neonNight;

  /// The Field Notes trail journal (#494), from `content.field_notes`:
  /// only for a Hiking & camping memory (#507). Plays instead of
  /// [sky] when there is one.
  final WrapUpFieldNotes? fieldNotes;

  /// The First Snow winter film (#508), from `content.first_snow`: only
  /// for a memory the routing reads as winter. Plays instead of [sky]
  /// when there is one.
  final WrapUpFirstSnow? firstSnow;

  /// The Sunkissed warm-weather film (#551), from `content.sunkissed`:
  /// only for a memory the routing reads as warm. Plays instead of [sky]
  /// when there is one.
  final WrapUpSunkissed? sunkissed;

  /// A draft whose memory used today's AI refreshes while changes wait
  /// (#596, docs/film-refresh-rules.md): the player says they're worked
  /// in tomorrow. Never stored; false for kept films.
  final bool refreshCapped;

  /// Film passes (#600): the days the preview's end card names, from
  /// `content.preview`; null on films kept before it.
  final FilmPreviewDays? previewDays;

  /// Film passes (#600): generate_wrap_up read this memory's film as a
  /// preview (locked). The player confirms with start_film as it starts.
  /// Never stored; false for kept films, which are always unlocked.
  final bool isPreview;

  bool get isPublished => publishedAt != null;

  /// Pre-#151 wrap-ups carry no resolved Flurry lists, so the player keeps
  /// its original split of the leftovers: the first 15, then the next 15.
  bool get _isLegacy => cut == null;

  /// What Flurry1 shows; empty means the scene is cut.
  List<WrapUpPhotoRef> get flurry1Photos => _isLegacy
      ? flurryLeftovers.photos.take(15).toList()
      : flurryLeftovers.flurry1;

  /// What Flurry2 shows; empty means the scene is cut.
  List<WrapUpPhotoRef> get flurry2Photos => _isLegacy
      ? flurryLeftovers.photos.skip(15).take(15).toList()
      : flurryLeftovers.flurry2;

  WrapUpEntity copyWith({
    WrapUpDates? dates,
    WrapUpInvitation? invitation,
    DateTime? Function()? publishedAt,
  }) => WrapUpEntity(
    cut: cut,
    momentSlots: momentSlots,
    dates: dates ?? this.dates,
    coverPhoto: coverPhoto,
    invitation: invitation ?? this.invitation,
    bridges: bridges,
    moments: moments,
    flurryLeftovers: flurryLeftovers,
    footnote: footnote,
    unlock: unlock,
    keepsake: keepsake,
    generatedAt: generatedAt,
    publishedAt: publishedAt != null ? publishedAt() : this.publishedAt,
    sky: sky,
    goldenVows: goldenVows,
    neonNight: neonNight,
    fieldNotes: fieldNotes,
    firstSnow: firstSnow,
    sunkissed: sunkissed,
    clock: clock,
    refreshCapped: refreshCapped,
    previewDays: previewDays,
    isPreview: isPreview,
  );

  @override
  List<Object?> get props => [
    cut,
    momentSlots,
    dates,
    coverPhoto,
    invitation,
    bridges,
    moments,
    flurryLeftovers,
    footnote,
    unlock,
    keepsake,
    generatedAt,
    publishedAt,
    sky,
    goldenVows,
    neonNight,
    fieldNotes,
    firstSnow,
    sunkissed,
    clock,
    refreshCapped,
    previewDays,
    isPreview,
  ];
}
