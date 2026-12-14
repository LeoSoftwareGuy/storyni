import '../../../domain/entities/wrap_up_sunkissed.dart';
import 'sk_print.dart';
import 'sk_story.dart';
import 'sk_tokens.dart';

/// The film the player draws from the server's cut (`content.sunkissed`,
/// #551): the scenes as sent — their beats, photos, carried photo and
/// transition — with the words the server wrote (the memory's name, the
/// dates, the quests, the note line, a photo's caption else its place).
/// Photos [available] to the app only: a scene's missing photo is dropped,
/// and a carried photo that is gone carries nothing. No scene is ever
/// dropped, so the film's timeline is the server's.
SkPlan skPlanFromWrapUp(
  WrapUpSunkissed film, {
  required Set<String> available,
}) {
  final beat = 60 / film.bpm;
  final ru = film.language == 'ru';
  // "Day 3" / "Days 4–6" (#559), in the film's language.
  String? label(List<int> days) => days.isEmpty
      ? null
      : days.length == 1 || days.first == days.last
      ? '${ru ? 'День' : 'Day'} ${days.first}'
      : '${ru ? 'Дни' : 'Days'} ${days.first}–${days.last}';
  SkPhoto photo(String id, [String? caption]) {
    final p = film.photos[id];
    return SkPhoto(
      id: id,
      orientation: switch (p?.orientation) {
        'portrait' => SkOrientation.portrait,
        'square' => SkOrientation.square,
        _ => SkOrientation.landscape,
      },
      caption: caption ?? p?.caption ?? p?.place,
      place: p?.place,
      hour: p?.hour,
    );
  }

  final out = <SkSceneSpec>[];
  var start = 0.0;
  for (var i = 0; i < film.scenes.length; i++) {
    final s = film.scenes[i];
    final next = i + 1 < film.scenes.length ? film.scenes[i + 1] : null;
    final ids = [
      for (final id in s.photoIds)
        if (available.contains(id)) id,
    ];
    final dur = s.beats * beat;
    final type = SkSceneType.values.byName(s.type);
    out.add(
      SkSceneSpec(
        type: type,
        start: start,
        dur: dur,
        // A caption the scene's slot chose (#559) over the photo's own.
        photos: [for (final id in ids) photo(id, s.captions[id])],
        day: s.day,
        questItems: type == SkSceneType.quest ? film.quests : const [],
        // A note page's own line (#557: up to two pages), else the film's
        // one note line (content before #557).
        note: type == SkSceneType.note ? s.note ?? film.note ?? '' : '',
        line: s.line,
        label: label(s.days),
        title: s.title,
        lines: s.lines,
        wordsBy: s.wordsBy,
        carryIn: s.carryIn != null && ids.contains(s.carryIn)
            ? s.carryIn
            : null,
        balloon: s.balloon,
        balloonCarry: s.balloonCarry,
        balloonCarryOut: next?.balloonCarry ?? false,
        transitionIn: switch (s.transition) {
          'flare' => SkTransitionKind.flare,
          'flash' => SkTransitionKind.flash,
          'splash' => SkTransitionKind.splash,
          _ => SkTransitionKind.leak,
        },
      ),
    );
    start += dur;
  }
  return SkPlan(
    scenes: out,
    trip: SkTrip(title: film.title, dates: film.dates),
    wordsBy: film.wordsBy,
  );
}

/// The film's tempo (86 bpm, [SkFrame.beat]): the clock its track runs on.
const skBpm = 86.0;
