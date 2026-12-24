import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/app_bottom_nav_bar.dart';
import 'package:traviato/core/widgets/balloon/inline_balloon.dart';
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
}) {
  return tester.pumpWidget(
    localizedApp(
      locale: locale,
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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
  );
}

void main() {
  group('Film entry (#577)', () {
    testWidgets('no Film action without a callback (a planned memory)', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byKey(const Key('capture-film')), findsNothing);
      expect(find.text('Film'), findsNothing);
    });

    testWidgets('Film opens the film and the bar widens to 316', (
      tester,
    ) async {
      var taps = 0;
      await _pump(tester, onFilmTap: () => taps++);
      await tester.pumpAndSettle();

      expect(find.text('Film'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('capture-capsule'))).width,
        closeTo(JournalCaptureBar.maxWidthWithFilm, 1),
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
        expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
        expect(find.bySemanticsLabel('Making your film'), findsOneWidget);
        // Never dimmed, and the same 52 pt pill.
        expect(
          tester
              .widget<Opacity>(find.byKey(const Key('capture-film-opacity')))
              .opacity,
          1,
        );
        expect(
          tester.getSize(find.byKey(const Key('capture-film'))).height,
          52,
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

  testWidgets('wears the Home nav surface and tabs, no balloon (#424)', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.byType(AppBottomBarSurface), findsOneWidget);
    expect(find.byType(AppBottomBarTab), findsNWidgets(2));
    expect(find.byKey(const Key('journal-balloon-fill-left')), findsNothing);
    for (final icon in [Icons.photo_camera_outlined, Icons.edit_note_rounded]) {
      expect(tester.widget<Icon>(find.byIcon(icon)).size, 28);
    }
  });

  testWidgets('the two halves are equal and at least 48 tall', (tester) async {
    await _pump(tester);

    final photo = tester.getSize(find.byKey(const Key('capture-photo')));
    final note = tester.getSize(find.byKey(const Key('capture-note')));
    expect(photo.width, closeTo(note.width, .5));
    expect(photo.height, greaterThanOrEqualTo(48));
    expect(
      tester.getSize(find.byType(JournalCaptureBar)).height,
      closeTo(JournalCaptureBar.height, 4),
    );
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

  group('glass capsule (#483)', () {
    testWidgets('frosted, narrower than the Home nav, centred', (
      tester,
    ) async {
      await _pump(tester);

      final surface = tester.widget<AppBottomBarSurface>(
        find.byType(AppBottomBarSurface),
      );
      expect(surface.glass, isTrue);
      expect(find.byType(BackdropFilter), findsOneWidget);
      final capsule = tester.getRect(find.byKey(const Key('capture-capsule')));
      final screen = tester.getSize(find.byType(Scaffold));
      expect(capsule.width, lessThanOrEqualTo(JournalCaptureBar.maxWidth));
      expect(capsule.center.dx, closeTo(screen.width / 2, .5));
    });

    for (final (name, size) in [
      ('iPhone SE', const Size(320, 568)),
      ('Pro Max', const Size(440, 956)),
    ]) {
      for (final locale in [const Locale('en'), const Locale('ru')]) {
        testWidgets('$name, ${locale.languageCode}: fits, targets ≥ 44', (
          tester,
        ) async {
          setScreenSize(tester, width: size.width, height: size.height);
          await _pump(tester, locale: locale);

          expect(tester.takeException(), isNull);
          for (final key in ['capture-photo', 'capture-note']) {
            final target = tester.getSize(find.byKey(Key(key)));
            expect(target.width, greaterThanOrEqualTo(44));
            expect(target.height, greaterThanOrEqualTo(44));
          }
          final capsule = tester.getRect(
            find.byKey(const Key('capture-capsule')),
          );
          expect(capsule.left, greaterThanOrEqualTo(16));
          expect(capsule.right, lessThanOrEqualTo(size.width - 16));
        });
      }
    }
  });
}
