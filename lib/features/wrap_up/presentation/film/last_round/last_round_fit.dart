import 'dart:math' as math;

import '../../../domain/wrap_up_limits.dart';
import 'last_round_canvas.dart';
import 'last_round_story.dart';
import 'last_round_timeline.dart';
import 'lr_beat.dart';
import 'lr_track.dart';

/// Last Round held to its limit (#476): the film as the player plays it
/// ([LastRoundCanvas.filmFor] on the music's clock) never runs past
/// [limitFor] — 75 s, or 4 s a film photo when that is less.
///
/// [lengthOf] lays the film out as the device does (the Note is wrapped
/// with the real fonts), so on the phone it measures what plays; tests
/// load the bundled fonts to match.
///
/// The content side (the companion issue) trims first and owns the order;
/// this is the player's safety net, one step at a time, the last chapter
/// first:
/// 1. a chapter's second moment goes;
/// 2. the Specials scene goes;
/// 3. a chapter's last moment goes;
/// 4. a card's captions stay off its prints, so its zooms need no extra
///    hold (a captioned print shows nothing then, never its time);
/// 5. a card's zooms 3 → 2, then 2 → 1 (never none).
/// Never a chapter, the Note, the Finale or the Ending. A dropped moment's
/// photos join the Finale's balloon.
abstract final class LrFit {
  /// The longest [story] may play.
  static double limitFor(LastRoundStory story) => math.min(
    WrapUpLimits.longestFilmSeconds.toDouble(),
    4.0 * story.allPhotos.length,
  );

  /// How long [story] plays on [beat], as the player lays it out.
  static double lengthOf(
    LastRoundStory story, {
    LrBeat beat = LastRoundTrack.beat,
  }) => LastRoundCanvas.filmFor(story, beat: beat).timeline.total;

  /// [story] trimmed until it plays within [limitFor] (or [maxSeconds]).
  static LastRoundStory toLimit(
    LastRoundStory story, {
    LrBeat beat = LastRoundTrack.beat,
    double? maxSeconds,
  }) {
    final limit = maxSeconds ?? limitFor(story);
    var s = story;
    for (var guard = 0; guard < 100; guard++) {
      if (lengthOf(s, beat: beat) <= limit + 1e-6) return s;
      final next = _step(s);
      if (next == null) return s;
      s = next;
    }
    return s;
  }

  static LastRoundStory? _step(LastRoundStory s) {
    final last = s.chapters.length - 1;
    for (var i = last; i >= 0; i--) {
      final c = s.chapters[i];
      if (c.moments.length > 1) return _dropMoment(s, i, c.moments.length - 1);
    }
    if (s.hasSpecials) return _copy(s, specials: const []);
    for (var i = last; i >= 0; i--) {
      if (s.chapters[i].moments.isNotEmpty) return _dropMoment(s, i, 0);
    }
    for (var i = last; i >= 0; i--) {
      final c = s.chapters[i];
      final quiet = [
        for (final p in c.cardPhotos)
          if (p.caption?.trim().isNotEmpty ?? false)
            LrPhoto(id: p.id, takenAt: p.takenAt, captionHidden: true)
          else
            p,
      ];
      if (quiet.any((p) => p.captionHidden) &&
          !c.cardPhotos.any((p) => p.captionHidden)) {
        return _withChapter(s, i, _chapter(c, cardPhotos: quiet));
      }
    }
    for (final most in const [2, 1]) {
      for (var i = last; i >= 0; i--) {
        final c = s.chapters[i];
        if ((c.zooms ?? LastRoundTimeline.maxZooms) > most &&
            c.cardPhotos.length > most) {
          return _withChapter(s, i, _chapter(c, zooms: most));
        }
      }
    }
    return null;
  }

  static LastRoundStory _dropMoment(LastRoundStory s, int i, int j) {
    final c = s.chapters[i];
    final dropped = [for (final p in c.moments[j].photos) p.id];
    final next = _withChapter(
      s,
      i,
      _chapter(c, moments: [...c.moments]..removeAt(j)),
    );
    return s.finalePhotoIds.isEmpty
        ? next
        : _copy(next, finale: {...s.finalePhotoIds, ...dropped}.toList());
  }

  static LrChapter _chapter(
    LrChapter c, {
    List<LrMoment>? moments,
    List<LrPhoto>? cardPhotos,
    int? zooms,
  }) => LrChapter(
    title: c.title,
    from: c.from,
    to: c.to,
    photos: c.photos,
    cardPhotos: cardPhotos ?? c.cardPhotos,
    line: c.line,
    kind: c.kind,
    zooms: zooms ?? c.zooms,
    moments: moments ?? c.moments,
  );

  static LastRoundStory _withChapter(LastRoundStory s, int i, LrChapter c) =>
      _copy(
        s,
        chapters: [for (final (k, o) in s.chapters.indexed) k == i ? c : o],
      );

  static LastRoundStory _copy(
    LastRoundStory s, {
    List<LrChapter>? chapters,
    List<LrSpecial>? specials,
    List<String>? finale,
  }) => LastRoundStory(
    title: s.title,
    date: s.date,
    chapters: chapters ?? s.chapters,
    specials: specials ?? s.specials,
    note: s.note,
    firstName: s.firstName,
    headline: s.headline,
    quote: s.quote,
    totals: s.totals,
    finalePhotoIds: finale ?? s.finalePhotoIds,
  );
}
