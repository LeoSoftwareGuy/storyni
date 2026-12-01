import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_fit.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_scene_spec.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_story.dart';

import 'lr_test_film.dart';
import 'lr_test_fonts.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Measured as the phone lays it out: the Note wraps in the real fonts.
    await loadLastRoundFonts();
  });

  final shapes = <String, LastRoundStory>{
    'reference': LastRoundFixtures.reference,
    'ru': LastRoundFixtures.referenceRu,
    for (final chapters in [1, 3, 5])
      for (final photos in [15, 60])
        '$chapters ch, $photos photos': LastRoundFixtures.night(
          chapters: chapters,
          photoCount: photos,
          captions: true,
          mixed: chapters == 3,
        ),
    'no quests, no note': LastRoundFixtures.night(
      chapters: 3,
      photoCount: 30,
      specials: false,
      note: false,
    ),
  };

  test('the limit is 75 s, or 4 s a photo when less', () {
    expect(LrFit.limitFor(LastRoundFixtures.reference), 75);
    expect(
      LrFit.limitFor(LastRoundFixtures.night(chapters: 3, photoCount: 15)),
      60,
    );
  });

  test('every shape plays within its limit, never losing a chapter', () {
    for (final MapEntry(key: name, value: story) in shapes.entries) {
      final fitted = LrFit.toLimit(story);
      expect(
        LrFit.lengthOf(fitted),
        lessThanOrEqualTo(LrFit.limitFor(story) + 1e-6),
        reason: name,
      );
      expect(fitted.chapters.length, story.chapters.length, reason: name);
      expect(fitted.note, story.note, reason: name);
      final kinds = LastRoundCanvas.filmFor(
        fitted,
      ).timeline.scenes.map((s) => s.spec).toList();
      expect(kinds.whereType<LrFinaleSpec>(), hasLength(1), reason: name);
      expect(kinds.whereType<LrEndingSpec>(), hasLength(1), reason: name);
    }
  });

  test('a film within its limit is left as it is', () {
    final story = LastRoundFixtures.reference;
    expect(LrFit.toLimit(story), same(story));
  });

  test('trims start with the last chapter\'s second moment', () {
    final story = LastRoundFixtures.night(chapters: 3, photoCount: 60);
    final before = LrFit.lengthOf(story);
    final fitted = LrFit.toLimit(story, maxSeconds: before - 1);
    final last = story.chapters.last;
    if (last.moments.length > 1) {
      expect(fitted.chapters.last.moments.length, last.moments.length - 1);
      expect(fitted.chapters.first.moments, story.chapters.first.moments);
    }
    expect(LrFit.lengthOf(fitted), lessThan(before));
  });

  testWidgets('the player loops exactly what LrFit measures', (tester) async {
    for (final story in [
      LastRoundFixtures.reference,
      LastRoundFixtures.night(chapters: 5, photoCount: 60, captions: true),
    ]) {
      final fitted = LrFit.toLimit(story);
      await pumpLastRound(tester, story: fitted);
      final playback =
          tester.state(find.byType(LastRoundCanvas)) as LastRoundPlayback;
      expect(
        playback.playLength.inMicroseconds / 1e6,
        closeTo(LrFit.lengthOf(fitted), 1e-3),
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}
