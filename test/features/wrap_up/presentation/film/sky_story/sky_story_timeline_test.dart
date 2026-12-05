import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_scene_spec.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_timeline.dart';

SkyStory _story(List<int> extrasPerPage) => SkyStory(
  title: 'Memory',
  startDate: DateTime(2026, 6, 1),
  endDate: DateTime(2026, 6, 10),
  pages: [
    for (final (i, extras) in extrasPerPage.indexed)
      SkyPage(
        firstDay: i + 1,
        date: DateTime(2026, 6, 1 + i),
        photoCount: extras + 1,
        hero: SkyPhoto(id: 'h$i'),
        extras: [for (var k = 0; k < extras; k++) SkyPhoto(id: 'e$i$k')],
      ),
  ],
);

List<SkyPageLayout> _specLayouts(SkyStory story) => [
  for (final scene in SkyStoryTimeline.forStory(story).scenes)
    if (scene.spec case final SkyChapterSpec chapter) chapter.layout,
];

void main() {
  test('every page count lands within 40–75 s, one page aside', () {
    expect(
      [
        for (var n = 1; n <= SkyStoryTimeline.maxChapters; n++)
          SkyStoryTimeline.forChapters(n).total,
      ],
      [32.5, 41.5, 54.0, 66.5, 75.0],
    );
  });

  test('the 3-page reference keeps its boundaries', () {
    final ends = [
      for (final scene in SkyStoryTimeline.forChapters(3).scenes) scene.end,
    ];
    expect(ends, [5, 7, 16.5, 19.5, 29, 31.5, 43, 46, 54]);
  });

  test('a taped page with too few photos to fill its grid is a fan', () {
    expect(SkyPageLayout.forPage(1, 3, extras: 4), SkyPageLayout.taped);
    expect(SkyPageLayout.forPage(1, 3, extras: 2), SkyPageLayout.taped);
    expect(SkyPageLayout.forPage(1, 3, extras: 1), SkyPageLayout.fan);
    expect(SkyPageLayout.forPage(2, 3, extras: 0), SkyPageLayout.flyOut);
  });

  test('the timeline plays each page in its own layout', () {
    expect(_specLayouts(_story([3, 4, 3])), [
      SkyPageLayout.fan,
      SkyPageLayout.taped,
      SkyPageLayout.flyOut,
    ]);
    // Page 2 has one photo besides its hero: a fan, not taped; page 3
    // then takes the layout not used yet (#503), page 4 not the one before.
    final sparse = _story([3, 1, 3, 2, 0]);
    expect(sparse.layouts, [
      SkyPageLayout.fan,
      SkyPageLayout.fan,
      SkyPageLayout.taped,
      SkyPageLayout.fan,
      SkyPageLayout.flyOut,
    ]);
    expect(sparse.layoutWhy[2], contains('fits taped/fan'));
    expect(_specLayouts(sparse), sparse.layouts);
  });

  group('pace (#422)', () {
    SkyPage page({int extras = 4, String? note, String? caption}) => SkyPage(
      firstDay: 1,
      date: DateTime(2026, 6, 1),
      photoCount: extras + 1,
      hero: SkyPhoto(id: 'h', caption: caption),
      extras: [for (var k = 0; k < extras; k++) SkyPhoto(id: 'e$k')],
      note: note,
    );

    test('a page with time to spare deals its photos over half of it', () {
      final pace = SkyStoryTimeline.paceFor(
        page(),
        SkyPageLayout.fan,
        13,
        isLast: false,
      )!;
      // 4 photos then the hero, from 0.9 s before the page: at most
      // maxDealGap apart, so the hero lands at −0.9 + 5 × 1.2 = 5.1 s.
      expect(pace.dealGap, SkyStoryTimeline.maxDealGap);
      expect(pace.heroAt, closeTo(5.1, 1e-9));
      // A shorter page spreads them over half of it.
      final short = SkyStoryTimeline.paceFor(
        page(),
        SkyPageLayout.fan,
        9.5,
        isLast: false,
      )!;
      expect(short.heroAt, closeTo(4.75, 1e-9));
      expect(short.dealGap, closeTo(5.65 / 5, 1e-9));
    });

    test("the hero lands in time for its caption to be read", () {
      final pace = SkyStoryTimeline.paceFor(
        page(caption: 'a' * 96), // 8.8 s to read
        SkyPageLayout.fan,
        9.5,
        isLast: false,
      );
      // 9.5 − 0.25 − 8.8 = 0.45 s: hardly later than the reference's 0.35.
      expect(pace!.heroAt, closeTo(0.45, 1e-9));
    });

    test('a fly-out page keeps its orbit', () {
      expect(
        SkyStoryTimeline.paceFor(
          page(),
          SkyPageLayout.flyOut,
          13,
          isLast: false,
        ),
        isNull,
      );
    });

    test(
      'forStory puts the pace on the page specs; the length is unchanged',
      () {
        final story = SkyStory(
          title: 'Memory',
          startDate: DateTime(2026, 6, 1),
          endDate: DateTime(2026, 6, 3),
          pages: [
            page(note: 'a' * 130),
            page(),
            page(),
          ],
        );
        final timeline = SkyStoryTimeline.forStory(story);
        final specs = [
          for (final s in timeline.scenes)
            if (s.spec case final SkyChapterSpec c) c,
        ];
        expect(specs.first.dealGap, isNotNull);
        expect(specs.first.heroAt, greaterThan(0.35));
        final lengths = [
          for (final s in timeline.scenes)
            if (s.spec is SkyChapterSpec) s.duration,
        ];
        expect(lengths.skip(1), [
          SkyStoryTimeline.chapterDur,
          SkyStoryTimeline.lastChapterDur,
        ]);
      },
    );
  });
}
