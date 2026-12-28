import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:traviato/core/widgets/balloon/inline_balloon.dart';
import 'package:traviato/core/widgets/glass/glass_film_button.dart';
import 'package:traviato/core/widgets/glass/glass_glyph.dart';
import 'package:traviato/core/widgets/glass/glass_scope.dart';
import 'package:traviato/core/widgets/glass/glass_surface.dart';
import 'package:traviato/features/journal/presentation/widgets/timeline/journal_capture_bar.dart';

import '../../../../../helpers/localized_app.dart';

Future<void> _pump(
  WidgetTester tester, {
  VoidCallback? onPhotoTap,
  VoidCallback? onNoteTap,
  VoidCallback? onFilmTap,
  bool isFilmKept = false,
  bool isFilmDimmed = false,
  bool isFilmPreview = false,
  bool isFilmMaking = false,
  Locale locale = const Locale('en'),
  double textScale = 1,
  double safeBottom = 0,
  bool blur = true,
}) {
  return tester.pumpWidget(
    localizedApp(
      locale: locale,
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(textScale),
                padding: EdgeInsets.only(bottom: safeBottom),
              ),
              child: GlassScope(
                blur: blur,
                child: JournalCaptureBar(
                  onPhotoTap: onPhotoTap ?? () {},
                  onNoteTap: onNoteTap ?? () {},
                  onFilmTap: onFilmTap,
                  isFilmKept: isFilmKept,
                  isFilmDimmed: isFilmDimmed,
                  isFilmPreview: isFilmPreview,
                  isFilmMaking: isFilmMaking,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Rect _capsule(WidgetTester tester) =>
    tester.getRect(find.byKey(const Key('capture-capsule')));

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('Film entry (#577)', () {
    testWidgets('no Film action without a callback (a planned memory)', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byKey(const Key('capture-film')), findsNothing);
      expect(find.text('Film'), findsNothing);
    });

    testWidgets('Film opens the film and the bar widens around it', (
      tester,
    ) async {
      var taps = 0;
      await _pump(tester);
      final withoutFilm = _capsule(tester).width;
      expect(withoutFilm, 164);
      await _pump(tester, onFilmTap: () => taps++);
      await tester.pumpAndSettle();

      expect(find.text('Film'), findsOneWidget);
      expect(
        _capsule(tester).width,
        withoutFilm +
            4 +
            tester.getSize(find.byKey(const Key('capture-film'))).width,
      );
      await tester.tap(find.byKey(const Key('capture-film')));
      expect(taps, 1);
    });

    testWidgets('a film that is not ready stays, dimmed', (tester) async {
      await _pump(tester, onFilmTap: () {}, isFilmDimmed: true);

      expect(find.byKey(const Key('capture-film')), findsOneWidget);
      expect(
        tester
            .widget<Opacity>(find.byKey(const Key('capture-film-opacity')))
            .opacity,
        lessThan(1),
      );
    });

    testWidgets('a preview reads "Preview", same amber pill (#600)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await _pump(tester, onFilmTap: () => taps++, isFilmPreview: true);

      expect(find.text('Preview'), findsOneWidget);
      expect(find.text('Film'), findsNothing);
      expect(find.bySemanticsLabel('Preview film'), findsOneWidget);
      await tester.tap(find.byKey(const Key('capture-film')));
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('a kept film never reads Preview', (tester) async {
      await _pump(
        tester,
        onFilmTap: () {},
        isFilmKept: true,
        isFilmPreview: true,
      );
      expect(find.text('Watch again'), findsOneWidget);
      expect(find.text('Preview'), findsNothing);
    });

    testWidgets('Russian: «Предпоказ»', (tester) async {
      await _pump(
        tester,
        onFilmTap: () {},
        isFilmPreview: true,
        locale: const Locale('ru'),
      );
      expect(find.text('Предпоказ'), findsOneWidget);
    });

    testWidgets('a kept film reads "Watch again"', (tester) async {
      await _pump(tester, onFilmTap: () {}, isFilmKept: true);

      expect(find.text('Watch again'), findsOneWidget);
      expect(find.text('Film'), findsNothing);
      expect(
        tester.widget<GlassFilmButton>(find.byType(GlassFilmButton)).kind,
        GlassFilmButtonKind.replay,
      );
    });

    group('a film building in the background (#618)', () {
      testWidgets('reads "Making…" beside a small balloon and reopens', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        var taps = 0;
        await _pump(
          tester,
          onFilmTap: () => taps++,
          isFilmMaking: true,
          isFilmPreview: true,
        );

        expect(find.text('Making…'), findsOneWidget);
        expect(find.text('Preview'), findsNothing);
        expect(find.byType(InlineBalloon), findsOneWidget);
        expect(find.bySemanticsLabel('Making your film'), findsOneWidget);
        // Never dimmed, and the same 56 pt pill.
        expect(
          tester
              .widget<Opacity>(find.byKey(const Key('capture-film-opacity')))
              .opacity,
          1,
        );
        expect(
          tester.getSize(find.byKey(const Key('capture-film'))).height,
          56,
        );
        await tester.tap(find.byKey(const Key('capture-film')));
        expect(taps, 1);
        handle.dispose();
        await tester.pumpWidget(const SizedBox());
      });

      for (final locale in [const Locale('en'), const Locale('ru')]) {
        testWidgets('fits an iPhone SE, ${locale.languageCode}', (
          tester,
        ) async {
          setScreenSize(tester, width: 320, height: 568);
          await _pump(
            tester,
            onFilmTap: () {},
            isFilmMaking: true,
            locale: locale,
          );
          expect(tester.takeException(), isNull);
          expect(
            find.text(locale.languageCode == 'ru' ? 'Собираем…' : 'Making…'),
            findsOneWidget,
          );
          await tester.pumpWidget(const SizedBox());
        });
      }
    });

    testWidgets('Photo and Note still work beside it', (tester) async {
      var photo = 0;
      var note = 0;
      await _pump(
        tester,
        onPhotoTap: () => photo++,
        onNoteTap: () => note++,
        onFilmTap: () {},
      );

      await tester.tap(find.byKey(const Key('capture-photo')));
      await tester.tap(find.byKey(const Key('capture-note')));
      expect((photo, note), (1, 1));
    });
  });

  testWidgets('shows the Photo and Note labels with no star count', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Photo'), findsOneWidget);
    expect(find.text('Note'), findsOneWidget);
    expect(find.textContaining('✦'), findsNothing);
  });

  testWidgets('Photo and Note are 72 × 56, icons over labels', (tester) async {
    await _pump(tester);

    for (final key in ['capture-photo', 'capture-note']) {
      expect(tester.getSize(find.byKey(Key(key))), const Size(72, 56));
    }
    expect(find.byType(GlassGlyph), findsNWidgets(2));
    expect(_capsule(tester).height, JournalCaptureBar.height);
  });

  testWidgets('each half calls its own action', (tester) async {
    var photoTaps = 0;
    var noteTaps = 0;
    await _pump(
      tester,
      onPhotoTap: () => photoTaps++,
      onNoteTap: () => noteTaps++,
    );

    await tester.tap(find.byKey(const Key('capture-photo')));
    await tester.tap(find.byKey(const Key('capture-note')));

    expect(photoTaps, 1);
    expect(noteTaps, 1);
  });

  testWidgets('the buttons carry their screen-reader labels', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);

    expect(find.bySemanticsLabel('Add a photo'), findsOneWidget);
    expect(find.bySemanticsLabel('Add a note'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('reads in Russian', (tester) async {
    await _pump(tester, locale: const Locale('ru'));

    expect(find.text('Фото'), findsOneWidget);
    expect(find.text('Заметка'), findsOneWidget);
  });

  group('glass capsule (#663)', () {
    testWidgets('one blur; none without glass support', (tester) async {
      Iterable<bool> blurs() => tester
          .widgetList<GlassSurface>(find.byType(GlassSurface))
          .map((s) => s.blurred);
      await _pump(tester, onFilmTap: () {});
      expect(blurs(), [true, false]);
      await _pump(tester, onFilmTap: () {}, blur: false);
      expect(blurs(), [false, false]);
    });

    testWidgets('16 over the edge, 26 over a home indicator', (tester) async {
      await _pump(tester);
      final bottom = tester.getSize(find.byType(Scaffold)).height;
      expect(_capsule(tester).bottom, bottom - 16);
      await _pump(tester, safeBottom: 34);
      expect(_capsule(tester).bottom, bottom - 26);
    });

    testWidgets('too wide: Photo and Note keep icons and their names only', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      // The test font is wider than Roboto, so this label never fits.
      setScreenSize(tester, width: 375, height: 667);
      await _pump(tester, onFilmTap: () {}, isFilmKept: true, textScale: 1.35);

      expect(find.text('Photo'), findsNothing);
      expect(find.text('Note'), findsNothing);
      expect(find.text('Watch again'), findsOneWidget);
      expect(find.bySemanticsLabel('Add a photo'), findsOneWidget);
      expect(find.bySemanticsLabel('Add a note'), findsOneWidget);
      handle.dispose();
    });

    for (final (name, size) in [
      ('zoomed iPhone SE', const Size(320, 568)),
      ('iPhone SE', const Size(375, 667)),
      ('Pro Max', const Size(440, 956)),
    ]) {
      for (final locale in [const Locale('en'), const Locale('ru')]) {
        testWidgets('$name, ${locale.languageCode}: every state fits', (
          tester,
        ) async {
          setScreenSize(tester, width: size.width, height: size.height);
          for (final textScale in [1.0, 1.35]) {
            for (final (kept, making) in [
              (false, false),
              (true, false),
              (false, true),
            ]) {
              await _pump(
                tester,
                locale: locale,
                onFilmTap: () {},
                isFilmKept: kept,
                isFilmMaking: making,
                textScale: textScale,
              );
              await tester.pump(const Duration(milliseconds: 300));

              expect(tester.takeException(), isNull);
              final capsule = _capsule(tester);
              expect(capsule.left, greaterThanOrEqualTo(15.9));
              expect(capsule.right, lessThanOrEqualTo(size.width - 15.9));
              expect(capsule.center.dx, closeTo(size.width / 2, .5));
            }
          }
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  });
}
