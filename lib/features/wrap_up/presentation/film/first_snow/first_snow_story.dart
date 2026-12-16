import 'package:equatable/equatable.dart';

import '../../../domain/entities/wrap_up_first_snow.dart';
import 'fs_labels.dart';
import '../film_captions.dart';

/// A photo as First Snow shows it (#508): the user's caption (it always
/// wins over the clock time), its place, the time on the place's clock,
/// its day of the memory and its hero score.
class FsPhoto extends Equatable {
  const FsPhoto({
    required this.id,
    this.caption,
    this.place,
    this.takenAt,
    this.day = 1,
    this.quality = 0.5,
  });

  final String id;
  final String? caption;
  final String? place;

  /// Wall-clock time where it was taken.
  final DateTime? takenAt;

  /// 1-based day of the memory (its Journal day).
  final int day;

  /// 0–1: the hero score (1–5) on the engine's scale.
  final double quality;

  /// `HH:MM`, or empty without a time.
  String get clock {
    final at = takenAt;
    if (at == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(at.hour)}:${two(at.minute)}';
  }

  /// The engine's `capOrTime`: the caption, else the time.
  String get captionOrTime => caption ?? clock;

  FsPhoto withQuality(double q) => FsPhoto(
    id: id,
    caption: caption,
    place: place,
    takenAt: takenAt,
    day: day,
    quality: q,
  );

  @override
  List<Object?> get props => [id, caption, place, takenAt, day, quality];
}

/// One scene with its photos resolved and its words set.
class FsScene extends Equatable {
  const FsScene({
    required this.type,
    required this.beats,
    this.chapter,
    this.photos = const [],
    this.line,
    this.places = const [],
    this.tod = WrapUpFsTod.dusk,
    this.frozenIdx = 0,
    this.counter = '',
    this.montage = false,
    this.big,
    this.small,
  });

  final WrapUpFsSceneType type;

  /// Half beats allowed.
  final double beats;
  final int? chapter;
  final List<FsPhoto> photos;
  final String? line;

  /// Footprints: the previous place, then the chapter's.
  final List<String?> places;
  final WrapUpFsTod tod;
  final int frozenIdx;
  final String counter;
  final bool montage;

  /// A day transition's large words: "Day 3", or a one-day memory's
  /// chapter title.
  final String? big;

  /// Its small words: the chapter title under "Day 3".
  final String? small;

  FsScene copyWith({
    double? beats,
    WrapUpFsSceneType? type,
    List<FsPhoto>? photos,
    String? Function()? line,
    int? frozenIdx,
  }) => FsScene(
    type: type ?? this.type,
    beats: beats ?? this.beats,
    chapter: chapter,
    photos: photos ?? this.photos,
    line: line != null ? line() : this.line,
    places: places,
    tod: tod,
    frozenIdx: frozenIdx ?? this.frozenIdx,
    counter: counter,
    montage: montage,
    big: big,
    small: small,
  );

  @override
  List<Object?> get props => [
    type,
    beats,
    chapter,
    photos,
    line,
    places,
    tod,
    frozenIdx,
    counter,
    montage,
    big,
    small,
  ];
}

/// The First Snow film as it plays (#508): `content.first_snow` with its
/// photos resolved against the memory's and its fixed words set.
class FirstSnowStory extends Equatable {
  const FirstSnowStory({
    required this.seed,
    required this.title,
    required this.language,
    required this.variant,
    required this.scenes,
    required this.finalePhotos,
    this.bpm = 92,
    this.firstName,
    this.startDate,
    this.endDate,
    this.counts = const WrapUpFsCounts(),
    this.quests = const [],
  });

  /// Seeds nothing the design seeds by scene, kept for the debug tools.
  final String seed;
  final double bpm;
  final String title;
  final String? firstName;

  /// `en` or `ru`: the fixed labels and the dates.
  final String language;
  final DateTime? startDate;
  final DateTime? endDate;
  final WrapUpFsVariant variant;
  final WrapUpFsCounts counts;
  final List<WrapUpFsQuest> quests;
  final List<FsScene> scenes;

  /// Every film photo the app can show, in time order: the snowflake.
  final List<FsPhoto> finalePhotos;

  FsLabels get labels => FsLabels.of(language);

  String get dateLabel => labels.dates(startDate, endDate);
  String get countsLabel => labels.counts(counts);
  String get signature => labels.signature(firstName, startDate);

  FirstSnowStory withScenes(
    List<FsScene> scenes, {
    List<WrapUpFsQuest>? quests,
  }) => FirstSnowStory(
    seed: seed,
    bpm: bpm,
    title: title,
    firstName: firstName,
    language: language,
    startDate: startDate,
    endDate: endDate,
    variant: variant,
    counts: counts,
    quests: quests ?? this.quests,
    scenes: scenes,
    finalePhotos: finalePhotos,
  );

  @override
  List<Object?> get props => [
    seed,
    bpm,
    title,
    firstName,
    language,
    startDate,
    endDate,
    variant,
    counts,
    quests,
    scenes,
    finalePhotos,
  ];
}

/// The fewest photos each photo scene draws.
const fsMinPhotos = {
  WrapUpFsSceneType.hero: 1,
  WrapUpFsSceneType.frozen: 1,
  WrapUpFsSceneType.pair: 2,
  WrapUpFsSceneType.scattered: 4,
  WrapUpFsSceneType.icicle: 3,
  WrapUpFsSceneType.strip: 1,
  WrapUpFsSceneType.window: 1,
  WrapUpFsSceneType.warm: 1,
  WrapUpFsSceneType.note: 1,
};

/// The most photos each scene's layout holds.
const fsMaxPhotos = {
  WrapUpFsSceneType.hero: 1,
  WrapUpFsSceneType.frozen: 1,
  WrapUpFsSceneType.pair: 2,
  WrapUpFsSceneType.scattered: 6,
  WrapUpFsSceneType.icicle: 5,
  WrapUpFsSceneType.strip: 15,
  WrapUpFsSceneType.window: 6,
  WrapUpFsSceneType.warm: 4,
  WrapUpFsSceneType.note: 1,
};

/// The scene that shows [n] photos when [type] no longer can: a scattered
/// set of 3 hangs on the icicle line, 2 become a pair, 1 freezes.
WrapUpFsSceneType fsTypeFor(WrapUpFsSceneType type, int n) {
  if (n >= (fsMinPhotos[type] ?? 0)) return type;
  return switch (n) {
    >= 3 => WrapUpFsSceneType.icicle,
    2 => WrapUpFsSceneType.pair,
    _ => WrapUpFsSceneType.frozen,
  };
}

/// The First Snow film for [fs] (#508) over [photos], the memory's photos
/// the app can show. A gone photo leaves its scene; a scene left with too
/// few photos for its layout takes one that fits (2 → pair, 1 → frozen),
/// and one left without any is dropped (transitions, the list and the
/// ends always stay). Null without any photo, so Sky Story plays.
FirstSnowStory? firstSnowFromWrapUp(
  WrapUpFirstSnow fs, {
  required Map<String, FsPhoto> photos,
  required String seed,
  DateTime? startDate,
  DateTime? endDate,
}) {
  FsPhoto? withScore(String id) {
    final p = photos[id];
    if (p == null) return null;
    final score = fs.photoScores[id];
    return score == null
        ? p
        : p.withQuality(((score - 1) / 4).clamp(0, 1).toDouble());
  }

  final finale = [for (final id in fs.finalePhotoIds) ?withScore(id)];
  if (finale.isEmpty) return null;
  final labels = FsLabels.of(fs.language);
  final scenes = <FsScene>[];
  for (final s in fs.scenes) {
    // Each caption once per scene (#561).
    var own = onceACaption(
      [for (final id in s.photoIds) ?withScore(id)],
      caption: (p) => p.caption,
      place: (p) => p.place,
      withCaption: (p, c) => FsPhoto(
        id: p.id,
        caption: c,
        place: p.place,
        takenAt: p.takenAt,
        day: p.day,
        quality: p.quality,
      ),
    );
    final needsPhotos = fsMinPhotos.containsKey(s.type);
    if (needsPhotos && own.isEmpty) continue;
    if (s.type == WrapUpFsSceneType.note && s.line == null) continue;
    final max = fsMaxPhotos[s.type];
    if (max != null && own.length > max) own = own.take(max).toList();
    final type = needsPhotos && s.type != WrapUpFsSceneType.note
        ? fsTypeFor(s.type, own.length)
        : s.type;
    final chapter = s.chapter == null || s.chapter! >= fs.chapters.length
        ? null
        : fs.chapters[s.chapter!];
    final range = chapter == null
        ? null
        : labels.dayRange(chapter.firstDay, chapter.lastDay);
    // A part of a split day says when (#561): "Day 1 · morning".
    final dayLabel = range == null || chapter?.dayPart == null
        ? range
        : chapter!.dayPart!.after(range, ru: fs.language == 'ru');
    final title = chapter?.title;
    final (big, small) = switch (type) {
      WrapUpFsSceneType.footprints => (dayLabel, title),
      WrapUpFsSceneType.snowday =>
        fs.multiDay || title == null
            ? (dayLabel, fs.multiDay ? title : null)
            : (title, null),
      _ => (null, null),
    };
    var frozen = s.frozenIdx ?? 0;
    if (type == WrapUpFsSceneType.pair) {
      // The kept print with the better score freezes when its own is gone.
      if (frozen >= own.length || own.length != s.photoIds.length) {
        frozen = own[0].quality >= own[1].quality ? 0 : 1;
      }
    }
    scenes.add(
      FsScene(
        type: type,
        beats: s.beats,
        chapter: s.chapter,
        photos: switch (type) {
          WrapUpFsSceneType.finale => finale,
          _ => own,
        },
        line: s.line,
        places: s.places,
        tod: s.tod ?? WrapUpFsTod.dusk,
        frozenIdx: frozen,
        counter: s.counter ?? '',
        montage: s.montage,
        big: big,
        small: small,
      ),
    );
  }
  return FirstSnowStory(
    seed: seed,
    bpm: fs.bpm,
    title: fs.title,
    firstName: fs.firstName,
    language: fs.language,
    startDate: startDate ?? fs.startDate,
    endDate: endDate ?? fs.endDate,
    variant: fs.variant,
    counts: fs.counts,
    quests: fsPlanOrder(fs.quests),
    scenes: scenes,
    finalePhotos: finale,
  );
}

/// The list's order: timed quests by day and time, then the untimed ones
/// in the user's order (the server sends them so; kept for old content).
List<WrapUpFsQuest> fsPlanOrder(List<WrapUpFsQuest> quests) {
  final indexed = quests.indexed.toList()
    ..sort((a, b) {
      final (ia, qa) = a;
      final (ib, qb) = b;
      final ta = qa.time;
      final tb = qb.time;
      if ((ta == null) != (tb == null)) return ta == null ? 1 : -1;
      if (ta != null && tb != null) {
        final byDay = (qa.day ?? 0).compareTo(qb.day ?? 0);
        if (byDay != 0) return byDay;
        final byTime = ta.compareTo(tb);
        if (byTime != 0) return byTime;
      }
      return ia.compareTo(ib);
    });
  return [for (final (_, q) in indexed) q];
}

/// The 1-based day [dayDate] is of a memory starting [start].
int fsDayOf(DateTime? dayDate, DateTime? start) {
  if (dayDate == null || start == null) return 1;
  final a = DateTime.utc(dayDate.year, dayDate.month, dayDate.day);
  final b = DateTime.utc(start.year, start.month, start.day);
  return a.difference(b).inDays + 1;
}
