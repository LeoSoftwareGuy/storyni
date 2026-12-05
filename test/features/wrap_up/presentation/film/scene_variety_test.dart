import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_variety.dart';
import 'package:traviato/features/wrap_up/presentation/film/scene_variety.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story.dart';

enum _Kind { a, b, c }

void main() {
  group('SceneVariety.pick (#503)', () {
    test('the least used fitting type plays; a tie goes to the preference', () {
      expect(SceneVariety.pick(_Kind.values, const <_Kind>[]).type, _Kind.a);
      expect(SceneVariety.pick(_Kind.values, const [_Kind.a]).type, _Kind.b);
      expect(
        SceneVariety.pick(_Kind.values, const [_Kind.a, _Kind.b]).type,
        _Kind.c,
      );
      // Only what fits: c is unused but doesn't fit.
      expect(
        SceneVariety.pick(const [_Kind.a, _Kind.b], const [_Kind.a]).type,
        _Kind.b,
      );
    });

    test('a type repeats only when every fitting type is used', () {
      final shown = <_Kind>[];
      for (var i = 0; i < 6; i++) {
        shown.add(SceneVariety.pick(_Kind.values, shown).type);
      }
      expect(shown, [_Kind.a, _Kind.b, _Kind.c, _Kind.a, _Kind.b, _Kind.c]);
    });

    test('never the scene before while another type fits', () {
      final pick = SceneVariety.pick(
        const [_Kind.a, _Kind.b],
        const [_Kind.b, _Kind.b, _Kind.a],
        prev: _Kind.a,
      );
      expect(pick.type, _Kind.b);
      expect(pick.why, contains('not a twice in a row'));
      // Only one type fits: it repeats.
      expect(
        SceneVariety.pick(const [_Kind.a], const [_Kind.a], prev: _Kind.a).type,
        _Kind.a,
      );
    });

    test('says what fitted and why', () {
      final pick = SceneVariety.pick(_Kind.values, const [_Kind.a]);
      expect(pick.fits, _Kind.values);
      expect(
        pick.why,
        'fits a/b/c (used: a 1, b 0, c 0) → b: '
        "least used; the template's preference on a tie",
      );
      expect(
        SceneVariety.pick(const [_Kind.c], const <_Kind>[]).why,
        'only c fits',
      );
    });
  });

  test('Sky Story: pages between take each fitting layout before repeating '
      '(#503)', () {
    final layouts = [
      for (final p in SkyPageLayout.forPages(const [3, 1, 3, 3, 0])) p.type,
    ];
    expect(layouts, [
      SkyPageLayout.fan,
      SkyPageLayout.fan,
      SkyPageLayout.taped,
      SkyPageLayout.fan,
      SkyPageLayout.flyOut,
    ]);
    // The reference: fan, taped, fly-out.
    expect(
      [
        for (final p in SkyPageLayout.forPages(const [3, 4, 3])) p.type,
      ],
      [
        SkyPageLayout.fan,
        SkyPageLayout.taped,
        SkyPageLayout.flyOut,
      ],
    );
  });

  group('Last Round (#503)', () {
    LrChapter chapter(String id, int cards, {List<LrMoment>? moments}) {
      final ps = LastRoundFixtures.photos(
        id,
        cards + 4,
        from: 18 * 60,
        minutes: 50,
      );
      return LrChapter(
        title: id,
        from: '18:00',
        to: '19:00',
        photos: ps,
        cardPhotos: ps.sublist(0, cards),
        moments: moments ?? const [],
      );
    }

    LastRoundStory story(List<LrChapter> chapters) => LastRoundStory(
      title: 'Bar crawl',
      date: DateTime(2026, 11, 13),
      chapters: chapters,
    );

    test('a chapter between takes the wall before a second chalkboard', () {
      // Chapter 2 has too few photos for a wall; chapter 3 then takes it.
      final s = story([
        chapter('a', 6),
        chapter('b', 3),
        chapter('c', 6),
        chapter('d', 6),
      ]);
      expect(
        [for (var i = 0; i < 4; i++) s.cardKindOf(i)],
        const [
          LrCardKind.chalkboard,
          LrCardKind.chalkboard,
          LrCardKind.wall,
          LrCardKind.chalkboard,
        ],
      );
      expect(s.cardKinds[2].why, contains('fits wall/chalkboard'));
    });

    test('the moment that breaks a run of cards is the one used less', () {
      // The film already plays taped prints: the run breaks with a pile.
      final ps = LastRoundFixtures.photos('t', 2, from: 17 * 60, minutes: 5);
      final s = story([
        chapter('a', 3, moments: [LrTaped(ps)]),
        chapter('b', 3),
        chapter('c', 3),
        chapter('d', 3),
      ]);
      final varied = LrVariety.vary(s);
      final added = [
        for (final c in varied.chapters.skip(1))
          for (final m in c.moments) m,
      ];
      expect(added, hasLength(1));
      expect(added.single, isA<LrPile>());
    });
  });
}
