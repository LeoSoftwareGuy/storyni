import 'package:equatable/equatable.dart';

import '../../../domain/entities/wrap_up_field_notes.dart';
import '../film_captions.dart';

/// A photo as the Field Notes film shows it (#494): the user's caption (it
/// always wins over the clock time), its place, the time on the place's
/// clock, its day of the memory and its hero score.
class FnPhoto extends Equatable {
  const FnPhoto({
    required this.id,
    this.caption,
    this.place,
    this.takenAt,
    this.day = 1,
    this.quality = 0.5,
    this.kind,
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

  /// The placeholder's look (fixtures only): lake, mountain, city…
  final String? kind;

  /// The engine's `hm`: `HH:MM`, or empty without a time.
  String get clock {
    final at = takenAt;
    if (at == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(at.hour)}:${two(at.minute)}';
  }

  @override
  List<Object?> get props => [id, caption, place, takenAt, day, quality, kind];
}

/// One scene with its photos resolved.
class FnScene extends Equatable {
  const FnScene({
    required this.type,
    required this.tod,
    required this.beats,
    this.group,
    this.photos = const [],
    this.title,
    this.line,
    this.must = false,
  });

  final WrapUpFnSceneType type;
  final WrapUpFnTod tod;
  final int beats;
  final int? group;
  final List<FnPhoto> photos;
  final String? title;
  final String? line;
  final bool must;

  FnScene copyWith({
    int? beats,
    List<FnPhoto>? photos,
    WrapUpFnSceneType? type,
  }) => FnScene(
    type: type ?? this.type,
    tod: tod,
    beats: beats ?? this.beats,
    group: group,
    photos: photos ?? this.photos,
    title: title,
    line: line,
    must: must,
  );

  @override
  List<Object?> get props => [
    type,
    tod,
    beats,
    group,
    photos,
    title,
    line,
    must,
  ];
}

/// The Field Notes film as it plays (#494): `content.field_notes` (#495)
/// with its photos resolved against the memory's.
class FieldNotesStory extends Equatable {
  const FieldNotesStory({
    required this.seed,
    required this.title,
    required this.language,
    required this.variant,
    required this.cover,
    required this.scenes,
    required this.finalePhotos,
    this.bpm = 96,
    this.firstName,
    this.startDate,
    this.endDate,
    this.counts = const WrapUpFnCounts(),
    this.groups = const [],
    this.quests = const [],
  });

  /// Seeds the film's randomness (the engine's `memory.id`).
  final String seed;
  final double bpm;
  final String title;
  final String? firstName;

  /// `en` or `ru`: the fixed labels and the dates.
  final String language;
  final DateTime? startDate;
  final DateTime? endDate;
  final WrapUpFnVariant variant;
  final FnPhoto cover;
  final WrapUpFnCounts counts;
  final List<WrapUpFnGroup> groups;
  final List<WrapUpFnQuest> quests;
  final List<FnScene> scenes;

  /// Every film photo the app can show, in time order.
  final List<FnPhoto> finalePhotos;

  FieldNotesStory withScenes(List<FnScene> scenes) => FieldNotesStory(
    seed: seed,
    bpm: bpm,
    title: title,
    firstName: firstName,
    language: language,
    startDate: startDate,
    endDate: endDate,
    variant: variant,
    cover: cover,
    counts: counts,
    groups: groups,
    quests: quests,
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
    cover,
    counts,
    groups,
    quests,
    scenes,
    finalePhotos,
  ];
}

/// Scenes that show photos and play nothing without them.
const _needsPhotos = {
  WrapUpFnSceneType.chapter,
  WrapUpFnSceneType.hero,
  WrapUpFnSceneType.lake,
  WrapUpFnSceneType.specimen,
  WrapUpFnSceneType.filmstrip,
  WrapUpFnSceneType.note,
  WrapUpFnSceneType.campfire,
  WrapUpFnSceneType.roll,
};

/// The Field Notes film for [fn] (#494) over [photos], the memory's photos
/// the app can show. A gone photo leaves its scene; a scene left without
/// photos is dropped (day pages, the plan and the ends always stay), and a
/// gone cover gives way to the first photo left. Null without any photo,
/// so Sky Story plays.
FieldNotesStory? fieldNotesFromWrapUp(
  WrapUpFieldNotes fn, {
  required Map<String, FnPhoto> photos,
  required String seed,
  DateTime? startDate,
  DateTime? endDate,
}) {
  FnPhoto? withScore(String id) {
    final p = photos[id];
    if (p == null) return null;
    final score = fn.photoScores[id];
    return score == null
        ? p
        : FnPhoto(
            id: p.id,
            caption: p.caption,
            place: p.place,
            takenAt: p.takenAt,
            day: p.day,
            quality: ((score - 1) / 4).clamp(0, 1).toDouble(),
            kind: p.kind,
          );
  }

  final finale = [for (final id in fn.finalePhotoIds) ?withScore(id)];
  if (finale.isEmpty) return null;
  final cover = withScore(fn.coverPhotoId) ?? finale.first;
  final scenes = <FnScene>[];
  for (final s in fn.scenes) {
    // Each caption once per scene (#561).
    final own = onceACaption(
      [for (final id in s.photoIds) ?withScore(id)],
      caption: (p) => p.caption,
      place: (p) => p.place,
      withCaption: (p, c) => FnPhoto(
        id: p.id,
        caption: c,
        place: p.place,
        takenAt: p.takenAt,
        day: p.day,
        quality: p.quality,
        kind: p.kind,
      ),
    );
    if (_needsPhotos.contains(s.type) && own.isEmpty) continue;
    scenes.add(
      FnScene(
        type: s.type,
        tod: s.tod,
        beats: s.beats,
        group: s.group,
        photos: switch (s.type) {
          WrapUpFnSceneType.opening || WrapUpFnSceneType.closing => [cover],
          WrapUpFnSceneType.finale => finale,
          _ => own,
        },
        title: s.title,
        line: s.line,
        must: s.must,
      ),
    );
  }
  return FieldNotesStory(
    seed: seed,
    bpm: fn.bpm,
    title: fn.title,
    firstName: fn.firstName,
    language: fn.language,
    startDate: startDate ?? fn.startDate,
    endDate: endDate ?? fn.endDate,
    variant: fn.variant,
    cover: cover,
    counts: fn.counts,
    groups: fn.groups,
    quests: fnPlanOrder(fn.quests),
    scenes: scenes,
    finalePhotos: finale,
  );
}

/// The plan's order (#494): timed quests by day and time, then the
/// untimed ones in the order they came (the user's). A quest without a day
/// counts as day 0, so the engine's day-less quests go by time alone.
List<WrapUpFnQuest> fnPlanOrder(List<WrapUpFnQuest> quests) {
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
int fnDayOf(DateTime? dayDate, DateTime? start) {
  if (dayDate == null || start == null) return 1;
  final a = DateTime.utc(dayDate.year, dayDate.month, dayDate.day);
  final b = DateTime.utc(start.year, start.month, start.day);
  return a.difference(b).inDays + 1;
}
