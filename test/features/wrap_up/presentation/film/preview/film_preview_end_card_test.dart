import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/entities/film_preview_days.dart';
import 'package:traviato/features/wrap_up/presentation/film/preview/film_preview_end_card.dart';
import 'package:traviato/l10n/app_localizations.dart';

import '../../../../../helpers/localized_app.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ru = lookupAppLocalizations(const Locale('ru'));
  const sixDays = FilmPreviewDays(chapters: 4, fromDay: 2, lastDay: 6);

  group('the data line (FILM_PASSES.md §4)', () {
    test('days still to come, then the remaining time', () {
      expect(
        filmPreviewDataLine(en, sixDays, 52.4),
        'Days 2–6 · 52 more seconds',
      );
      expect(
        filmPreviewDataLine(ru, sixDays, 52.4),
        'Дни 2–6 · ещё 52 секунды',
      );
    });

    test('one day to come', () {
      const one = FilmPreviewDays(chapters: 2, fromDay: 2, lastDay: 2);
      expect(filmPreviewDataLine(en, one, 30), 'Day 2 · 30 more seconds');
      expect(filmPreviewDataLine(ru, one, 30), 'День 2 · ещё 30 секунд');
    });

    test('a single-day memory has no days part, capitalised', () {
      const single = FilmPreviewDays(chapters: 2, fromDay: 1, lastDay: 1);
      expect(filmPreviewDataLine(en, single, 52), '52 more seconds');
      expect(filmPreviewDataLine(ru, single, 52), 'Ещё 52 секунды');
      // A film of one chapter, and an old film with no preview data.
      const oneChapter = FilmPreviewDays(
        chapters: 1,
        fromDay: null,
        lastDay: 5,
      );
      expect(filmPreviewDataLine(en, oneChapter, 52), '52 more seconds');
      expect(filmPreviewDataLine(en, null, 52), '52 more seconds');
    });

    test('RU plurals: 1 секунда, 2–4 секунды, 5+ секунд', () {
      expect(filmPreviewDataLine(ru, sixDays, 21), 'Дни 2–6 · ещё 21 секунда');
      expect(filmPreviewDataLine(ru, sixDays, 3), 'Дни 2–6 · ещё 3 секунды');
      expect(filmPreviewDataLine(ru, sixDays, 11), 'Дни 2–6 · ещё 11 секунд');
    });

    test('from 60 s: minutes and seconds', () {
      expect(
        filmPreviewDataLine(en, sixDays, 72),
        'Days 2–6 · 1 min 12 s more',
      );
      expect(filmPreviewDataLine(ru, sixDays, 72), 'Дни 2–6 · ещё 1 мин 12 с');
    });
  });

  group('the card (FILM_PASSES.md §3, §4, §9)', () {
    Future<void> pump(WidgetTester tester, Size size, {bool passes = false}) {
      setScreenSize(tester, width: size.width, height: size.height);
      return tester.pumpWidget(
        localizedApp(
          locale: const Locale('en'),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: FilmPreviewEndCard(
                dataLine: 'Days 2–6 · 52 more seconds',
                hasPasses: passes,
                onUsePass: () {},
                onNotNow: () {},
                onUnlockOptions: () {},
              ),
            ),
          ),
        ),
      );
    }

    double headlineSize(WidgetTester tester) =>
        tester.widget<Text>(find.text('Watch the whole film')).style!.fontSize!;

    testWidgets('glass card, Fraunces 27, 34 from the bottom', (tester) async {
      await pump(tester, const Size(393, 852));
      await tester.pump(const Duration(seconds: 1));
      expect(headlineSize(tester), 27);
      expect(FilmPreviewEndCard.bottomFor(const Size(393, 852)), 34);
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.text('Unlock your full film'), findsOneWidget);
    });

    testWidgets('on an SE: 24 and 22', (tester) async {
      await pump(tester, const Size(375, 667), passes: true);
      await tester.pump(const Duration(seconds: 1));
      expect(headlineSize(tester), 24);
      expect(FilmPreviewEndCard.bottomFor(const Size(375, 667)), 22);
      expect(find.text('Use 1 Film pass'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
