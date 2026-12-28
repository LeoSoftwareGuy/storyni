import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/widgets/glass/glass_text_button.dart';
import 'package:traviato/features/wrap_up/domain/film_template.dart';
import 'package:traviato/features/trip/presentation/widgets/create/range_calendar.dart';
import 'package:traviato/core/places/place_index_provider.dart';
import 'package:traviato/features/journal/domain/entities/journal_note_entity.dart';
import 'package:traviato/features/journal/presentation/providers/journal_note_providers.dart';
import 'package:traviato/features/photo/domain/entities/photo_entity.dart';
import 'package:traviato/features/photo/presentation/providers/photo_providers.dart';
import 'package:traviato/features/quest/presentation/providers/quest_providers.dart';
import 'package:traviato/features/quest/presentation/widgets/manage_memory_sheet.dart';
import 'package:traviato/features/trip/domain/entities/trip_card_entity.dart';
import 'package:traviato/features/trip/domain/entities/trip_place.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';
import 'package:traviato/features/trip/presentation/widgets/cover_thumbnail_strip.dart';
import 'package:traviato/features/wrap_up/presentation/providers/wrap_up_providers.dart';

import '../../../../core/places/place_fixture.dart';
import '../../../../helpers/localized_app.dart';
import '../../../journal/fakes/fake_journal_note_repository.dart';
import '../../../photo/fakes/fake_photo_repository.dart';
import '../../../trip/fakes/fake_trip_repository.dart';
import '../../../wrap_up/fakes/fake_wrap_up_repository.dart';
import '../../fakes/fake_quest_repository.dart';

/// A past memory, 22–26 Aug 2026 (today is later), Sky Story by its vibes.
TripCardEntity _past({
  DateTime? keptAt,
  List<String> vibes = const ['Chill'],
  String? destination,
}) => buildTripCard(
  id: 't1',
  name: 'Arabic retreat',
  destination: destination,
  startDate: DateTime(2026, 8, 22),
  endDate: DateTime(2026, 8, 26),
  status: TripStatus.finished,
  vibes: vibes,
  wrapUpPublishedAt: keptAt,
);

Future<void> _open(
  WidgetTester tester, {
  required FakeTripRepository tripRepo,
  List<PhotoEntity> photos = const [],
  List<JournalNoteEntity> notes = const [],
  VoidCallback? onAddExpense,
  Locale locale = const Locale('en'),
  FilmTemplate Function(List<String> vibes)? filmFor,
  Failure? filmPreviewFailure,
}) async {
  setScreenSize(tester, width: 390, height: 2000);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tripRepositoryProvider.overrideWithValue(tripRepo),
        placeIndexProvider.overrideWith((ref) => testPlaceIndex()),
        questRepositoryProvider.overrideWithValue(
          FakeQuestRepository()..questsResult = const Right([]),
        ),
        photoRepositoryProvider.overrideWithValue(
          FakePhotoRepository()..photosResult = Right(photos),
        ),
        journalNoteRepositoryProvider.overrideWithValue(
          FakeJournalNoteRepository()..notesForTripResult = Right(notes),
        ),
        wrapUpRepositoryProvider.overrideWithValue(
          FakeWrapUpRepository()
            ..filmFor = filmFor ?? FakeWrapUpRepository().filmFor
            ..previewFailure = filmPreviewFailure,
        ),
      ],
      child: localizedApp(
        locale: locale,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => ManageMemorySheet.show(
                context,
                tripId: 't1',
                onAddExpense: onAddExpense,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

/// Opens the dates card, picks [day]…26 and taps the sheet's Save.
Future<void> _pickStart(WidgetTester tester, String day) async {
  await tester.tap(find.byKey(const Key('manage-dates-card')));
  await tester.pumpAndSettle();
  final calendar = find.byType(RangeCalendar);
  await tester.tap(
    find.descendant(of: calendar, matching: find.text(day)).first,
  );
  await tester.pump();
  await tester.tap(
    find.descendant(of: calendar, matching: find.text('26')).first,
  );
  await tester.pump();
  await tester.tap(find.byKey(const Key('edit-dates-save')));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Past the vibes' 300 ms pause before the server is asked (#628).
Future<void> _waitForFilmStyle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pumpAndSettle();
}

void main() {
  group('a past memory (#484)', () {
    testWidgets('the name fills in once the memory loads', (tester) async {
      final tripRepo = FakeTripRepository()..tripCardResult = Right(_past());
      await _open(tester, tripRepo: tripRepo);

      expect(find.widgetWithText(TextFormField, 'Arabic retreat'), findsOne);
    });

    testWidgets('dates that leave photos or notes out are not saved', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()..tripCardResult = Right(_past());
      await _open(
        tester,
        tripRepo: tripRepo,
        photos: [
          buildPhotoEntity(id: 'p1', dayDate: DateTime(2026, 8, 22)),
          buildPhotoEntity(id: 'p2', dayDate: DateTime(2026, 8, 23)),
        ],
        notes: [
          buildJournalNoteEntity(id: 'n1', dayDate: DateTime(2026, 8, 22)),
        ],
      );

      await _pickStart(tester, '24');

      expect(
        find.text(
          '2 photos and 1 note would fall outside these dates '
          '(22 Aug, 23 Aug). Pick dates that include them.',
        ),
        findsOneWidget,
      );
      expect(tripRepo.previewTripDatesCallCount, 0);
      expect(tripRepo.setTripDatesCallCount, 0);
      final save = tester.widget<GlassTextButton>(
        find.byKey(const Key('edit-dates-save')),
      );
      expect(save.onPressed, isNull); // until the dates change
    });

    testWidgets('dates that keep everything inside save', (tester) async {
      final tripRepo = FakeTripRepository()..tripCardResult = Right(_past());
      await _open(
        tester,
        tripRepo: tripRepo,
        photos: [buildPhotoEntity(id: 'p1', dayDate: DateTime(2026, 8, 25))],
      );

      await _pickStart(tester, '24');

      expect(find.byKey(const Key('manage-dates-blocked')), findsNothing);
      expect(tripRepo.setTripDatesCallCount, 1);
      expect(tripRepo.lastSetStartDate, DateTime(2026, 8, 24));
    });

    testWidgets('vibes: the film-style change is shown, then saved', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()..tripCardResult = Right(_past());
      await _open(tester, tripRepo: tripRepo);

      expect(find.byKey(const Key('manage-save-vibes')), findsNothing);
      await _tap(tester, find.text('Nightlife'));
      await _waitForFilmStyle(tester);

      expect(find.text('Film style: Sky Story → Neon Night'), findsOneWidget);
      await _tap(tester, find.byKey(const Key('manage-save-vibes')));

      expect(tripRepo.lastUpdateVibes, ['Chill', 'Nightlife']);
    });

    testWidgets('vibes: both films are the server\'s answer (#628)', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()..tripCardResult = Right(_past());
      await _open(
        tester,
        tripRepo: tripRepo,
        // A warm trip: Sunkissed by its photos, whatever the vibes, until
        // one with a rule (Nightlife) wins.
        filmFor: (vibes) => vibes.contains('Nightlife')
            ? FilmTemplate.neonNight
            : FilmTemplate.sunkissed,
      );

      await _tap(tester, find.text('Nightlife'));
      await _waitForFilmStyle(tester);
      expect(find.text('Film style: Sunkissed → Neon Night'), findsOneWidget);
    });

    testWidgets('a warm trip\'s vibe edit keeps Sunkissed: no line (#628)', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()..tripCardResult = Right(_past());
      await _open(
        tester,
        tripRepo: tripRepo,
        filmFor: (_) => FilmTemplate.sunkissed,
      );

      await _tap(tester, find.text('Foodie'));
      await _waitForFilmStyle(tester);
      expect(find.byKey(const Key('manage-film-style-change')), findsNothing);
      expect(find.textContaining('Sky Story'), findsNothing);
    });

    testWidgets('offline: no film-style line, vibes still save (#628)', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()..tripCardResult = Right(_past());
      await _open(
        tester,
        tripRepo: tripRepo,
        filmPreviewFailure: const NetworkFailure(),
      );

      await _tap(tester, find.text('Nightlife'));
      await _waitForFilmStyle(tester);
      expect(find.byKey(const Key('manage-film-style-change')), findsNothing);
      await _tap(tester, find.byKey(const Key('manage-save-vibes')));
      expect(tripRepo.lastUpdateVibes, ['Chill', 'Nightlife']);
    });

    testWidgets('a vibe change that keeps the film says nothing about it', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()..tripCardResult = Right(_past());
      await _open(tester, tripRepo: tripRepo);

      await _tap(tester, find.text('Foodie'));
      await _waitForFilmStyle(tester);

      expect(find.byKey(const Key('manage-film-style-change')), findsNothing);
      expect(find.byKey(const Key('manage-save-vibes')), findsOneWidget);
    });

    testWidgets('no "From this memory" row: covers are bundled or uploaded '
        '(#499)', (tester) async {
      final tripRepo = FakeTripRepository()..tripCardResult = Right(_past());
      await _open(
        tester,
        tripRepo: tripRepo,
        photos: [
          buildPhotoEntity(
            id: 'p1',
            storagePath: 'u1/t1/p1.jpg',
            imageUrl: 'https://example.test/p1.jpg',
          ),
        ],
      );

      expect(find.text('From this memory'), findsNothing);
      expect(find.byKey(const Key('cover-photo-p1')), findsNothing);
      expect(find.byType(CoverThumbnailStrip), findsOneWidget);
    });

    testWidgets('Add expense closes the sheet and hands over', (tester) async {
      var added = 0;
      final tripRepo = FakeTripRepository()..tripCardResult = Right(_past());
      await _open(tester, tripRepo: tripRepo, onAddExpense: () => added++);

      await _tap(tester, find.byKey(const Key('memory-sheet-add-expense')));

      expect(added, 1);
      expect(find.text('Edit this memory'), findsNothing);
    });
  });

  group('a memory whose film was kept (#484)', () {
    testWidgets('name and cover only; vibes and dates locked with the reason', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          _past(keptAt: DateTime(2026, 9, 1), vibes: const ['Romantic']),
        );
      await _open(tester, tripRepo: tripRepo);

      expect(find.byKey(const Key('manage-kept-locked')), findsOneWidget);
      expect(find.text('22 Aug 2026 – 26 Aug 2026'), findsOneWidget);
      expect(
        find.text(
          'The film style is part of the kept film, so the vibes and dates '
          'stay as they are.',
        ),
        findsOneWidget,
      );
      expect(find.text('Save dates'), findsNothing);
      expect(find.text('Nightlife'), findsNothing); // no vibe chips
      expect(find.text('Cover'.toUpperCase()), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Arabic retreat'),
        'Oman retreat',
      );
      await _tap(tester, find.text('Rename'));
      expect(tripRepo.lastUpdateName, 'Oman retreat');
    });
  });

  group('where (#487)', () {
    Finder where() => find.descendant(
      of: find.byKey(const Key('manage-where')),
      matching: find.byType(TextFormField),
    );
    Finder save() => find.descendant(
      of: find.byKey(const Key('manage-where')),
      matching: find.text('Save'),
    );

    testWidgets("shows the memory's text; a pick saves its place", (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(_past(destination: 'Worcester'));
      await _open(tester, tripRepo: tripRepo);
      expect(find.widgetWithText(TextFormField, 'Worcester'), findsOne);

      await tester.tap(where());
      await tester.enterText(where(), 'Worcester, eng');
      await tester.pump();
      await _tap(tester, find.byKey(const Key('place-suggestion-0')));
      expect(
        find.widgetWithText(TextFormField, 'Worcester, United Kingdom'),
        findsOne,
      );
      await _tap(tester, save());

      expect(tripRepo.lastUpdateDestination, 'Worcester, United Kingdom');
      expect(
        tripRepo.lastUpdatePlace,
        const TripPlace(
          countryCode: 'GB',
          city: 'Worcester',
          lat: 52.189,
          lng: -2.22,
        ),
      );
    });

    testWidgets('free text saves with no place', (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(_past(destination: 'Tallinn, Estonia'));
      await _open(tester, tripRepo: tripRepo);

      await tester.enterText(where(), "Grandma's cabin");
      await _tap(tester, save());

      expect(tripRepo.lastUpdateDestination, "Grandma's cabin");
      expect(tripRepo.lastUpdatePlace, isNull);
    });

    testWidgets('unchanged text saves nothing', (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(_past(destination: 'Home'));
      await _open(tester, tripRepo: tripRepo);

      await _tap(tester, save());

      expect(tripRepo.updateTripPlaceCallCount, 0);
    });

    testWidgets('a kept memory can change its place too', (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(_past(keptAt: DateTime(2026, 9, 1)));
      await _open(tester, tripRepo: tripRepo);

      await tester.enterText(where(), 'Tallinn, Estonia');
      await _tap(tester, save());

      expect(tripRepo.lastUpdatePlace?.countryCode, 'EE');
    });
  });

  testWidgets('delete warns with Russian plurals', (tester) async {
    final tripRepo = FakeTripRepository()..tripCardResult = Right(_past());
    await _open(
      tester,
      tripRepo: tripRepo,
      locale: const Locale('ru'),
      photos: [for (var i = 0; i < 5; i++) buildPhotoEntity(id: 'p$i')],
      notes: [for (var i = 0; i < 3; i++) buildJournalNoteEntity(id: 'n$i')],
    );

    await _tap(tester, find.text('Удалить событие').last);

    expect(find.text('Да! Удалить навсегда'), findsOneWidget);
    expect(
      find.textContaining('Будут удалены 5 фото и 3 дня заметок.'),
      findsOneWidget,
    );
    expect(find.text('Стиль фильма: Sky Story → Neon Night'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
