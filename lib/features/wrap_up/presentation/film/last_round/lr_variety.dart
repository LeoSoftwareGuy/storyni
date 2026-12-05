import '../scene_variety.dart';
import 'last_round_story.dart';
import 'last_round_timeline.dart';

/// Never 3 scenes of one kind in a row (#473, #476). The Note goes where
/// it breaks a run up ([LastRoundTimeline.noteAfter]); when that's not
/// enough, a card-alone chapter of 3+ photos plays as a card and a moment
/// of its last 2 — taped prints or a pile, the one the film has used less
/// (#503, taped on a tie) — the latest such chapter in a run first. The
/// content side should already have done this; the player makes sure.
abstract final class LrVariety {
  static LastRoundStory vary(LastRoundStory story) {
    var s = story;
    for (var guard = 0; guard < LastRoundTimeline.maxChapters; guard++) {
      final runAt = _cardInRun(s);
      if (runAt == null) return s;
      final next = _varied(s, runAt);
      if (next == null) return s;
      s = next;
    }
    return s;
  }

  /// A chapter (from 0) whose card plays in a run of 3 cards and that can
  /// take a moment, the latest such; null when there's none.
  static int? _cardInRun(LastRoundStory s) {
    final moments = [for (final c in s.chapters) c.moments.length];
    final noteAt = s.note == null
        ? null
        : LastRoundTimeline.noteAfter(
            s.note!.afterChapter,
            moments,
            hasSpecials: s.hasSpecials,
          );
    // The cards in order, with breaks where a moment or the Note plays.
    final runs = <List<int>>[[]];
    for (var i = 0; i < s.chapters.length; i++) {
      runs.last.add(i);
      if (moments[i] > 0 || noteAt == i) runs.add([]);
    }
    for (final run in runs.reversed) {
      if (run.length < 3) continue;
      for (final i in [...run.reversed.skip(1), run.last]) {
        if (s.chapters[i].cardPhotos.length >= 3) return i;
      }
    }
    return null;
  }

  static LastRoundStory? _varied(LastRoundStory s, int i) {
    final c = s.chapters[i];
    final card = c.cardPhotos;
    if (card.length < 3 || c.moments.isNotEmpty) return null;
    final last2 = card.sublist(card.length - 2);
    final kind = SceneVariety.pick(
      const [
        LrMomentType.taped,
        LrMomentType.pile,
      ],
      [
        for (final other in s.chapters)
          for (final m in other.moments) m.type,
      ],
    ).type;
    final chapter = LrChapter(
      title: c.title,
      from: c.from,
      to: c.to,
      photos: c.photos,
      cardPhotos: card.sublist(0, card.length - 2),
      line: c.line,
      kind: c.kind,
      zooms: c.zooms,
      moments: [kind == LrMomentType.pile ? LrPile(last2) : LrTaped(last2)],
    );
    return LastRoundStory(
      title: s.title,
      date: s.date,
      chapters: [
        for (final (k, other) in s.chapters.indexed) k == i ? chapter : other,
      ],
      specials: s.specials,
      note: s.note,
      firstName: s.firstName,
      headline: s.headline,
      quote: s.quote,
      totals: s.totals,
      finalePhotoIds: s.finalePhotoIds,
    );
  }
}
