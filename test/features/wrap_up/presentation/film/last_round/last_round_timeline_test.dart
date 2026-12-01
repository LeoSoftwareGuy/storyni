import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_scene_spec.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_timeline.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_beat.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_variety.dart';

import 'lr_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadLastRoundFonts);

  test('the reference night cuts where the reference render does', () {
    final t = LastRoundTimeline.forStory(LastRoundFixtures.reference);
    expect(t.cues, const [
      ('Ignition', 0.0),
      ('Specials', 4.0),
      ('Ch 1 card', 10.0),
      ('Ch 1 taped', 18.0),
      ('Ch 1 pile', 22.0),
      ('Ch 2 wall', 26.0),
      ('Ch 2 strip', 30.0),
      ('Ch 3 card', 36.0),
      ('Ch 3 lastOrders', 44.0),
      ('Note', 48.0),
      // The prototype gives the note 6 s; its last line, "OF THE YEAR.",
      // prints at lb 9 and needs 1.8 s to read (#399), so the Note holds
      // one beat longer.
      ('Finale', 54.5),
      ('Ending', 62.5),
    ]);
    expect(t.totalBeats, 137);
    expect(t.total, 68.5);
  });

  test('another tempo only rescales the film', () {
    final slow = LastRoundTimeline.forStory(
      LastRoundFixtures.reference,
      beat: const LrBeat(96),
    );
    // Words keep their reading time in seconds: at 96 bpm the Note needs
    // a beat less.
    expect(slow.totalBeats, 136);
    expect(slow.total, closeTo(136 * 60 / 96, 1e-9));
  });

  test('a card zooms at most 3 prints, one each, captioned first', () {
    final photos = LastRoundFixtures.photos('p', 12, from: 0, minutes: 60);
    expect(
      LastRoundTimeline.zoomTilesFor(photos, LrCardKind.chalkboard),
      [2, 6, 10],
    );
    final captioned = [
      ...photos.take(7),
      const LrPhoto(id: 'c', takenAt: '00:40', caption: 'Toast'),
      ...photos.skip(8),
    ];
    expect(
      LastRoundTimeline.zoomTilesFor(captioned, LrCardKind.chalkboard),
      contains(7),
    );
    // A chalkboard zooms only with 4 or more prints on its sheet; the
    // wall with any.
    final one = LastRoundFixtures.photos('o', 1, from: 0, minutes: 0);
    expect(LastRoundTimeline.zoomTilesFor(one, LrCardKind.chalkboard), isEmpty);
    expect(LastRoundTimeline.zoomTilesFor(one, LrCardKind.wall), [0]);
  });

  test('a captioned zoom holds until its caption is read', () {
    final photos = [
      const LrPhoto(
        id: 'a',
        takenAt: '20:00',
        caption: 'Zoe ordered a round for the whole bar',
      ),
      ...LastRoundFixtures.photos('b', 3, from: 20 * 60 + 5, minutes: 30),
    ];
    final story = LastRoundStory(
      title: 'T',
      date: DateTime(2026),
      chapters: [
        LrChapter(title: 'A', from: '20:00', to: '21:00', photos: photos),
      ],
    );
    final t = LastRoundTimeline.forStory(story);
    final card = t.scenes.firstWhere((s) => s.spec is LrCardSpec);
    final spec = card.spec as LrCardSpec;
    // 0.8 + 37/12 s ≈ 3.9 s = 7.8 beats; the label shows for 1.5 beats
    // without a hold.
    expect(spec.zoomHolds.first, 7);
    final timing = spec.timing;
    expect(
      t.beat.beatToSec(timing.zoomLength(0)),
      greaterThanOrEqualTo(0.8 + 37 / 12),
    );
  });

  test('no quests: no Specials; no note: no Note', () {
    final story = LastRoundFixtures.night(
      chapters: 3,
      photoCount: 30,
      specials: false,
      note: false,
    );
    final t = LastRoundTimeline.forStory(story);
    expect(t.scenes.map((s) => s.spec), isNot(contains(isA<LrSpecialsSpec>())));
    expect(t.scenes.map((s) => s.spec), isNot(contains(isA<LrNoteSpec>())));
    expect(t.noteLines, isNull);
  });

  test('no shape plays 3 scenes of one kind in a row', () {
    for (final chapters in [1, 3, 5]) {
      for (final photos in [15, 60]) {
        for (final note in [true, false]) {
          final story = LastRoundFixtures.night(
            chapters: chapters,
            photoCount: photos,
            note: note,
            captions: true,
            mixed: true,
          );
          final t = LastRoundTimeline.forStory(LrVariety.vary(story));
          expect(
            LastRoundTimeline.tripleRuns(t.kinds),
            0,
            reason: '$chapters chapters, $photos photos: ${t.cues}',
          );
        }
      }
    }
  });

  test('a run of cards gets taped prints from a card-alone chapter', () {
    final story = LastRoundFixtures.night(chapters: 5, photoCount: 15);
    final varied = LrVariety.vary(story);
    final taped = [
      for (final c in varied.chapters)
        if (c.moments.isNotEmpty) c,
    ];
    expect(taped, hasLength(1));
    expect(taped.single.moments.single, isA<LrTaped>());
    expect(taped.single.cardPhotos, hasLength(1));
    // Nothing changes when the film already varies.
    final reference = LastRoundFixtures.reference;
    expect(LrVariety.vary(reference), reference);
  });

  test('cards alone take the Note between them', () {
    // After Ch 1 or Ch 2 both break the cards up: the later one.
    expect(LastRoundTimeline.noteAfter(null, const [0, 0, 0]), 1);
    expect(LastRoundTimeline.noteAfter(1, const [0, 0, 0]), 1);
    expect(LastRoundTimeline.noteAfter(null, const [2, 1, 1]), 2);
  });
}
