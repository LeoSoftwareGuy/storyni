import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/features/analytics/presentation/controllers/analytics_consent_controller.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';
import 'package:traviato/core/config/router/route_constants.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/core/widgets/app_bottom_nav_bar.dart';
import 'package:traviato/core/widgets/balloon/inline_balloon.dart';
import 'package:traviato/features/home/domain/entities/profile_stats_entity.dart';
import 'package:traviato/features/home/presentation/providers/profile_stats_provider.dart';
import 'package:traviato/features/journal/presentation/pages/journal_page.dart';
import 'package:traviato/features/journal/presentation/pages/note_page.dart';
import 'package:traviato/features/journal/presentation/providers/journal_note_providers.dart';
import 'package:traviato/features/journal/presentation/widgets/journal_action_buttons.dart';
import 'package:traviato/features/photo/domain/entities/photo_entity.dart';
import 'package:traviato/features/photo/presentation/providers/photo_providers.dart';
import 'package:traviato/features/quest/domain/entities/quest_entity.dart';
import 'package:traviato/features/quest/presentation/providers/quest_providers.dart';
import 'package:traviato/features/subscription/domain/entities/film_access_entity.dart';
import 'package:traviato/features/subscription/domain/entities/film_plan_entity.dart';
import 'package:traviato/features/subscription/presentation/controllers/second_memory_note_controller.dart';
import 'package:traviato/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:traviato/features/trip/domain/entities/trip_card_entity.dart';
import 'package:traviato/features/trip/presentation/journey/journey_choreography.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';
import 'package:traviato/features/wrap_up/domain/film_template.dart';
import 'package:traviato/features/wrap_up/presentation/controllers/film_build_controller.dart';
import 'package:traviato/features/wrap_up/presentation/providers/wrap_up_providers.dart';

import 'package:traviato/features/expense/presentation/providers/expense_providers.dart';

import '../../../analytics/fakes/fake_analytics_client.dart';
import '../../../storyni_director/fakes/fake_storyni_director_controller.dart';
import '../../../../helpers/glass_top_bar.dart';
import '../../../expense/fakes/fake_expense_repository.dart';
import '../../../wrap_up/fakes/fake_wrap_up_repository.dart';
import '../../../home/fakes/fake_profile_stats_repository.dart';
import '../../../photo/fakes/fake_photo_repository.dart';
import '../../../quest/fakes/fake_quest_repository.dart';
import '../../../subscription/fakes/fake_film_access_repository.dart';
import '../../../subscription/fakes/fake_subscription_repository.dart';
import '../../../trip/fakes/fake_trip_repository.dart';
import '../../../trip/presentation/journey/journey_test_host.dart';
import '../../fakes/fake_journal_note_repository.dart';

DateTime get _today {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

Future<void> _pump(
  WidgetTester tester, {
  required FakeTripRepository tripRepo,
  required FakePhotoRepository photoRepo,
  required FakeJournalNoteRepository noteRepo,
  FakeQuestRepository? questRepo,
  FakeProfileStatsRepository? profileStatsRepo,
  FakeSubscriptionRepository? subscriptionRepo,
  FakeExpenseRepository? expenseRepo,
  FilmTemplate Function(List<String> vibes)? filmFor,
  Failure? filmPreviewFailure,
  FakeFilmAccessRepository? filmAccessRepo,
  bool showsSecondMemoryNote = false,
  FakeWhoosh? whoosh,
  FakeWrapUpRepository? wrapUpRepo,
  FakeStoryniDirectorController? director,
  RecordingAnalytics? analytics,
}) async {
  // A tall phone, so a whole day's timeline is laid out (#401).
  tester.view
    ..physicalSize = const Size(390 * 3, 1600 * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/journal',
    routes: [
      GoRoute(
        path: '/journal',
        builder: (context, state) => const JournalPage(tripId: 't1'),
      ),
      GoRoute(
        path: '/back',
        builder: (context, state) => const Scaffold(body: Text('back')),
      ),
      GoRoute(
        path: '/memory/:tripId/wrap-up',
        name: RouteNames.tripWrapUp,
        builder: (context, state) => const Scaffold(body: Text('Wrap-up')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storyniDirectorControllerProvider.overrideWith(
          () => director ?? FakeStoryniDirectorController(),
        ),
        if (analytics != null)
          analyticsConsentControllerProvider.overrideWith(() => analytics),
        tripRepositoryProvider.overrideWithValue(tripRepo),
        photoRepositoryProvider.overrideWithValue(photoRepo),
        journalNoteRepositoryProvider.overrideWithValue(noteRepo),
        questRepositoryProvider.overrideWithValue(
          questRepo ?? FakeQuestRepository(),
        ),
        profileStatsRepositoryProvider.overrideWithValue(
          profileStatsRepo ?? FakeProfileStatsRepository(),
        ),
        subscriptionRepositoryProvider.overrideWithValue(
          subscriptionRepo ?? FakeSubscriptionRepository(),
        ),
        wrapUpRepositoryProvider.overrideWithValue(
          (wrapUpRepo ?? FakeWrapUpRepository())
            ..filmFor = filmFor ?? FakeWrapUpRepository().filmFor
            ..previewFailure = filmPreviewFailure,
        ),
        expenseRepositoryProvider.overrideWithValue(
          expenseRepo ?? FakeExpenseRepository(),
        ),
        filmAccessRepositoryProvider.overrideWithValue(
          filmAccessRepo ?? FakeFilmAccessRepository(),
        ),
        // Never the real audio plugin in a test.
        journeyChoreographyProvider.overrideWithValue(
          JourneyChoreography(whoosh: whoosh ?? FakeWhoosh()),
        ),
        secondMemoryNoteControllerProvider.overrideWith(
          () => _FixedSecondMemoryNote(showsSecondMemoryNote),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    ),
  );
}

/// The second-memory card's rules are tested on their controller; here it
/// is just on or off.
class _FixedSecondMemoryNote extends SecondMemoryNoteController {
  _FixedSecondMemoryNote(this._shows);

  final bool _shows;
  var dismissed = false;

  @override
  Future<bool> build() async => _shows && !dismissed;

  @override
  Future<void> dismiss() async {
    dismissed = true;
    state = const AsyncData(false);
  }
}

void main() {
  group('film entry in the capture bar (#577)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<void> pumpWith(
      WidgetTester tester, {
      required DateTime end,
      DateTime? keptAt,
      int photos = 15,
      FakeFilmAccessRepository? filmAccessRepo,
      bool showsSecondMemoryNote = false,
      FakeWhoosh? whoosh,
      FakeWrapUpRepository? wrapUpRepo,
      FakeStoryniDirectorController? director,
    }) async {
      final trip = buildTripCard(
        id: 't1',
        startDate: _today.subtract(const Duration(days: 1)),
        endDate: end,
        wrapUpPublishedAt: keptAt,
      );
      await _pump(
        tester,
        tripRepo: FakeTripRepository()
          ..tripCardResult = Right(trip)
          ..tripsResult = Right([trip]),
        photoRepo: FakePhotoRepository()
          ..photosResult = Right([
            for (var i = 0; i < photos; i++)
              buildPhotoEntity(
                id: 'p$i',
                dayDate: end.isAfter(_today) ? _today : end,
              ),
          ]),
        noteRepo: FakeJournalNoteRepository()
          ..notesForTripResult = Right([
            buildJournalNoteEntity(id: 'n1', dayDate: _today),
          ]),
        director: director,
        filmAccessRepo: filmAccessRepo,
        showsSecondMemoryNote: showsSecondMemoryNote,
        whoosh: whoosh,
        wrapUpRepo: wrapUpRepo,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a locked film after the first free one reads Preview (#600)', (
      tester,
    ) async {
      await pumpWith(
        tester,
        end: _today,
        filmAccessRepo: FakeFilmAccessRepository()
          ..accessResult = const Right(FilmAccessEntity(isFull: false))
          ..planResult = const Right(FilmPlanEntity(firstFilmUsed: true)),
      );
      expect(find.text('Preview'), findsOneWidget);
    });

    testWidgets('the first free film still reads Film (#600)', (tester) async {
      await pumpWith(
        tester,
        end: _today,
        filmAccessRepo: FakeFilmAccessRepository()
          ..accessResult = const Right(FilmAccessEntity(isFull: false)),
      );
      expect(find.text('Film'), findsOneWidget);
      expect(find.text('Preview'), findsNothing);
    });

    testWidgets('the second-memory card shows, Got it hides it (#600) '
        'with the whoosh (#611)', (tester) async {
      final whoosh = FakeWhoosh();
      await pumpWith(
        tester,
        end: _today,
        showsSecondMemoryNote: true,
        whoosh: whoosh,
      );
      expect(find.byKey(const Key('second-memory-note')), findsOneWidget);
      expect(
        find.text(
          'Your journal is always free. Next films unlock with a Film pass '
          'or Pro.',
        ),
        findsOneWidget,
      );
      // A tap on the card itself does nothing.
      await tester.tap(find.byKey(const Key('second-memory-note')));
      await tester.pump();
      expect(whoosh.plays, 0);
      await tester.tap(find.byKey(const Key('second-memory-note-got-it')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('second-memory-note')), findsNothing);
      expect(whoosh.plays, 1);
    });

    testWidgets('a planned memory has no Film action', (tester) async {
      await pumpWith(tester, end: _today.add(const Duration(days: 3)));

      expect(find.byKey(const Key('capture-photo')), findsOneWidget);
      expect(find.byKey(const Key('capture-film')), findsNothing);
    });

    testWidgets('a past memory opens its film', (tester) async {
      await pumpWith(tester, end: _today);

      expect(find.text('Film'), findsOneWidget);
      await tester.tap(find.byKey(const Key('capture-film')));
      await tester.pumpAndSettle();

      expect(find.text('Wrap-up'), findsOneWidget);
    });

    group('a film building with its screen closed (#618)', () {
      Future<void> startBuild(WidgetTester tester) async {
        final container = ProviderScope.containerOf(
          tester.element(find.byType(JournalPage)),
        );
        unawaited(
          container
              .read(filmBuildControllerProvider('t1').notifier)
              .wait(language: 'en'),
        );
        await tester.pump();
        await tester.pump();
      }

      testWidgets('Film reads "Making…", reopens, then "Film" when done', (
        tester,
      ) async {
        await pumpWith(
          tester,
          end: _today,
          wrapUpRepo: FakeWrapUpRepository()
            ..delay = const Duration(seconds: 2),
        );
        await startBuild(tester);
        expect(find.text('Making…'), findsOneWidget);
        expect(find.byType(InlineBalloon), findsOneWidget);

        await tester.pump(const Duration(seconds: 3));
        expect(find.text('Making…'), findsNothing);
        expect(find.text('Film'), findsOneWidget);
      });

      testWidgets('a tap while making reopens the film', (tester) async {
        await pumpWith(
          tester,
          end: _today,
          wrapUpRepo: FakeWrapUpRepository()
            ..delay = const Duration(seconds: 2),
        );
        await startBuild(tester);
        await tester.tap(find.byKey(const Key('capture-film')));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Wrap-up'), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
      });

      testWidgets('a failed build puts it back to "Film"', (tester) async {
        await pumpWith(
          tester,
          end: _today,
          wrapUpRepo: FakeWrapUpRepository()
            ..delay = const Duration(seconds: 2)
            ..getOrGenerateResult = const Left(NetworkFailure()),
        );
        await startBuild(tester);
        expect(find.text('Making…'), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        expect(find.text('Making…'), findsNothing);
        expect(find.text('Film'), findsOneWidget);
      });
    });

    group('with the Storyni Director off (#672)', () {
      final sheet = find.text('Your film needs the Storyni Director');
      FakeWrapUpRepository noFilm() =>
          FakeWrapUpRepository()..hasFilmResult = const Right(false);

      Future<void> tapFilm(WidgetTester tester) async {
        await tester.tap(find.byKey(const Key('capture-film')));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      testWidgets('a first film asks; Turn on then makes it', (tester) async {
        final director = FakeStoryniDirectorController(enabled: null);
        await pumpWith(
          tester,
          end: _today,
          wrapUpRepo: noFilm(),
          director: director,
        );
        await tester.pumpAndSettle();
        // The button itself never changes.
        expect(find.text('Film'), findsOneWidget);
        await tapFilm(tester);
        expect(sheet, findsOneWidget);
        expect(find.text('Wrap-up'), findsNothing);

        await tester.tap(find.byKey(const Key('director-turn-on')));
        await tester.pumpAndSettle();
        expect(director.answers, [true]);
        expect(find.text('Wrap-up'), findsOneWidget);
      });

      testWidgets('Cancel goes back to the journal, nothing answered', (
        tester,
      ) async {
        final director = FakeStoryniDirectorController(enabled: false);
        await pumpWith(
          tester,
          end: _today,
          wrapUpRepo: noFilm(),
          director: director,
        );
        await tester.pumpAndSettle();
        await tapFilm(tester);
        await tester.tap(find.byKey(const Key('director-cancel')));
        await tester.pumpAndSettle();
        expect(director.answers, isEmpty);
        expect(sheet, findsNothing);
        expect(find.byType(JournalPage), findsOneWidget);
        expect(find.text('Wrap-up'), findsNothing);
      });

      testWidgets('a film already made plays with no sheet', (tester) async {
        await pumpWith(
          tester,
          end: _today,
          director: FakeStoryniDirectorController(enabled: false),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('capture-film')));
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(find.text('Wrap-up'), findsOneWidget);
      });
    });

    testWidgets('a kept film says Watch again', (tester) async {
      await pumpWith(tester, end: _today, keptAt: DateTime(2026, 6, 1));

      expect(find.text('Watch again'), findsOneWidget);
    });

    testWidgets('under the content minimum, Film explains instead of '
        'opening', (tester) async {
      await pumpWith(tester, end: _today, photos: 3);

      await tester.tap(find.byKey(const Key('capture-film')));
      await tester.pumpAndSettle();

      expect(find.text('Wrap-up'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('edit memory icon (#575)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<void> pumpTrip(
      WidgetTester tester, {
      required TripStatus status,
      DateTime? keptAt,
      FakeExpenseRepository? expenseRepo,
    }) async {
      final trip = buildTripCard(
        id: 't1',
        name: 'Atlas high road',
        startDate: _today.subtract(const Duration(days: 12)),
        endDate: _today.subtract(const Duration(days: 4)),
        status: status,
        wrapUpPublishedAt: keptAt,
      );
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(trip)
        ..tripsResult = Right([trip]);
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: FakePhotoRepository(),
        noteRepo: FakeJournalNoteRepository(),
        expenseRepo: expenseRepo,
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'a past memory whose film isn\'t kept: ⋯ in the stars\' place opens '
      'the edit sheet with vibes and dates editable',
      (tester) async {
        await pumpTrip(tester, status: TripStatus.finished);

        expect(find.byKey(const Key('journal-stars-badge')), findsNothing);
        await tester.tap(find.byKey(const Key('journal-edit-memory')));
        await tester.pumpAndSettle();

        expect(find.text('Edit this memory'), findsOneWidget);
        expect(find.text('Rename'), findsOneWidget);
        expect(find.text('Romantic'), findsOneWidget); // the vibe chips
        expect(find.byKey(const Key('manage-kept-locked')), findsNothing);
        expect(
          find.byKey(const Key('memory-sheet-add-expense')),
          findsOneWidget,
        );
      },
    );

    testWidgets('Add expense in that sheet opens the expense sheet', (
      tester,
    ) async {
      final expenseRepo = FakeExpenseRepository()
        ..summariesResult = Right([
          buildExpenseSummaryEntity(tripId: 't1', tripName: 'Atlas high road'),
        ]);
      await pumpTrip(
        tester,
        status: TripStatus.finished,
        expenseRepo: expenseRepo,
      );
      tester.view.physicalSize = const Size(375, 800);
      tester.view.devicePixelRatio = 1;

      await tester.tap(find.byKey(const Key('journal-edit-memory')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('memory-sheet-add-expense')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('expense-save')), findsOneWidget);
    });

    testWidgets('an ongoing memory keeps the stars badge, no edit icon', (
      tester,
    ) async {
      await pumpTrip(tester, status: TripStatus.current);

      expect(find.byKey(const Key('journal-stars-badge')), findsOneWidget);
      expect(find.byKey(const Key('journal-edit-memory')), findsNothing);
    });

    testWidgets('a kept memory is unchanged: stars badge, no edit icon', (
      tester,
    ) async {
      await pumpTrip(
        tester,
        status: TripStatus.finished,
        keptAt: _today.subtract(const Duration(days: 1)),
      );

      expect(find.byKey(const Key('journal-stars-badge')), findsOneWidget);
      expect(find.byKey(const Key('journal-edit-memory')), findsNothing);
    });
  });

  testWidgets('renders day tabs and the current note', (tester) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          name: 'Cabin 2026',
          startDate: _today.subtract(const Duration(days: 1)),
          endDate: _today.add(const Duration(days: 1)),
        ),
      );
    final photoRepo = FakePhotoRepository()
      ..photosResult = Right([buildPhotoEntity(id: 'p1', dayDate: _today)]);
    final noteRepo = FakeJournalNoteRepository()
      ..notesForTripResult = Right([
        buildJournalNoteEntity(dayDate: _today, content: 'Great day.'),
      ]);
    await _pump(
      tester,
      tripRepo: tripRepo,
      photoRepo: photoRepo,
      noteRepo: noteRepo,
    );
    await tester.pumpAndSettle();

    expect(find.text('JOURNAL'), findsOneWidget);
    expect(find.textContaining('Cabin 2026'), findsOneWidget);
    expect(find.text('Great day.'), findsOneWidget);
    // The note starts in view mode — no editable field until it's tapped.
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('shows the blocking message for a memory with no dates', (
    tester,
  ) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(buildTripCard(id: 't1'));
    final photoRepo = FakePhotoRepository();
    final noteRepo = FakeJournalNoteRepository();
    await _pump(
      tester,
      tripRepo: tripRepo,
      photoRepo: photoRepo,
      noteRepo: noteRepo,
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Add dates to this memory to start your journal.'),
      findsOneWidget,
    );
  });

  group('timeline notes (#401)', () {
    final dayWithPhoto = Right<Failure, List<PhotoEntity>>([
      buildPhotoEntity(id: 'p1', dayDate: _today),
    ]);

    FakeTripRepository threeDayTrip() =>
        FakeTripRepository()
          ..tripCardResult = Right(
            buildTripCard(
              id: 't1',
              startDate: _today.subtract(const Duration(days: 1)),
              endDate: _today.add(const Duration(days: 1)),
            ),
          );

    Future<void> pumpDay(
      WidgetTester tester,
      FakeJournalNoteRepository noteRepo,
    ) async {
      await _pump(
        tester,
        tripRepo: threeDayTrip(),
        photoRepo: FakePhotoRepository()..photosResult = dayWithPhoto,
        noteRepo: noteRepo,
      );
      await tester.pumpAndSettle();
    }

    Future<void> openNewAndType(WidgetTester tester, String text) async {
      await tester.tap(find.byKey(const Key('capture-note')));
      await tester.pumpAndSettle(); // the full turn
      await tester.enterText(find.byKey(const Key('note-page-field')), text);
      await tester.pump();
    }

    Future<void> longPressNote(WidgetTester tester, String id) async {
      await tester.longPress(find.byKey(Key('timeline-note-$id')));
      await tester.pumpAndSettle();
    }

    FakeJournalNoteRepository repoWith(List<String> contents) {
      final notes = [
        for (var i = 0; i < contents.length; i++)
          buildJournalNoteEntity(
            id: 'n${i + 1}',
            dayDate: _today,
            content: contents[i],
            createdAt: _today.add(Duration(hours: 9 + i)),
          ),
      ];
      return FakeJournalNoteRepository()..notesForTripResult = Right(notes);
    }

    testWidgets('the capsule opens an empty NEW page for the day', (
      tester,
    ) async {
      await pumpDay(tester, repoWith(['Great day.']));

      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.byKey(const Key('capture-note')));
      // (The Journal stays laid out behind the page, so look inside it.)
      Finder onPage(Finder f) =>
          find.descendant(of: find.byType(NotePage), matching: f);
      final stampLike = [
        find.textContaining('NEW NOTE'),
        find.textContaining('DAY'),
        find.textContaining(RegExp(r'\d{1,2}:\d{2}')),
      ];

      // The book's cover keeps the trip name, but no day / date / time line.
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byKey(const Key('note-title-page')), findsOneWidget);
      expect(onPage(find.text('Weekend in the woods')), findsWidgets);
      for (final f in stampLike) {
        expect(onPage(f), findsNothing);
      }

      await tester.pumpAndSettle();
      final field = find.byKey(const Key('note-page-field'));
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      // The writing page: the title stays, the stamp is gone, keyboard up.
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expect(find.byKey(const Key('note-title-page')), findsNothing);
      expect(onPage(find.text('Weekend in the woods')), findsOneWidget);
      for (final f in stampLike) {
        expect(onPage(f), findsNothing);
      }
      expect(find.byKey(const Key('note-page-cancel')), findsOneWidget);
      expect(find.byKey(const Key('note-page-done')), findsOneWidget);
    });

    testWidgets('every Done saves a separate note, with the star toast '
        'after the book closes', (tester) async {
      final noteRepo = repoWith(['Great day.']);
      await pumpDay(tester, noteRepo);

      await openNewAndType(tester, '  What a trip.  ');
      await tester.tap(find.byKey(const Key('note-page-done')));
      await tester.pump(); // the close starts ticking
      await tester.pump(const Duration(milliseconds: 400)); // mid-close
      expect(noteRepo.createNoteCallCount, 0);
      expect(find.text('+1 ✦ · note saved'), findsNothing);

      await tester.pump(const Duration(milliseconds: 600)); // route popped
      await tester.pump();
      expect(noteRepo.createNoteCallCount, 1);
      expect(noteRepo.updateNoteCallCount, 0);
      expect(noteRepo.lastUpsertedContent, 'What a trip.');
      expect(noteRepo.lastCreatedDay, isNotNull);
      expect(find.text('+1 ✦ · note saved'), findsOneWidget);

      await tester.pump();
      expect(find.text('Great day.'), findsOneWidget);
      expect(find.text('What a trip.'), findsOneWidget);
      expect(find.text('JUST NOW'), findsOneWidget);

      await tester.pumpAndSettle(const Duration(seconds: 4));
      expect(find.text('JUST NOW'), findsNothing);
    });

    testWidgets('a 4th note of the day says "Note saved" with no star', (
      tester,
    ) async {
      final noteRepo = repoWith(['One.', 'Two.', 'Three.']);
      await pumpDay(tester, noteRepo);

      await openNewAndType(tester, 'Four.');
      await tester.tap(find.byKey(const Key('note-page-done')));
      await tester.pumpAndSettle();

      expect(noteRepo.createNoteCallCount, 1);
      expect(find.text('+1 ✦ · note saved'), findsNothing);
    });

    testWidgets('notes sit on the timeline in time order', (tester) async {
      await pumpDay(tester, repoWith(['Morning.', 'Evening.']));

      final morning = tester.getTopLeft(find.text('Morning.')).dy;
      final evening = tester.getTopLeft(find.text('Evening.')).dy;
      expect(morning, lessThan(evening));
      expect(find.textContaining('2 notes'), findsOneWidget);
      expect(find.textContaining('1 photo'), findsOneWidget);
    });

    testWidgets('long-press → Edit edits that note, with no star', (
      tester,
    ) async {
      final noteRepo = repoWith(['Great day.']);
      await pumpDay(tester, noteRepo);

      await longPressNote(tester, 'n1');
      await tester.tap(find.byKey(const Key('note-sheet-edit')));
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('note-page-field'));
      expect(tester.widget<TextField>(field).controller!.text, 'Great day.');
      expect(find.textContaining('· EDIT NOTE ·'), findsOneWidget);
      await tester.enterText(field, 'Great day. Fixed a typo.');
      await tester.tap(find.byKey(const Key('note-page-done')));
      await tester.pumpAndSettle();

      expect(noteRepo.createNoteCallCount, 0);
      expect(noteRepo.lastUpdatedNoteId, 'n1');
      expect(noteRepo.lastUpsertedContent, 'Great day. Fixed a typo.');
      expect(find.textContaining('note saved'), findsNothing);
      expect(find.text('Great day. Fixed a typo.'), findsOneWidget);
    });

    testWidgets('Done on an unchanged note saves nothing', (tester) async {
      final noteRepo = repoWith(['Great day.']);
      await pumpDay(tester, noteRepo);

      await longPressNote(tester, 'n1');
      await tester.tap(find.byKey(const Key('note-sheet-edit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-page-done')));
      await tester.pumpAndSettle();

      expect(noteRepo.upsertNoteCallCount, 0);
      expect(noteRepo.deleteNoteCallCount, 0);
    });

    testWidgets('clearing a note on its page and confirming deletes it '
        '(#276)', (tester) async {
      final noteRepo = repoWith(['Great day.', 'Then rain.']);
      await pumpDay(tester, noteRepo);

      await longPressNote(tester, 'n1');
      await tester.tap(find.byKey(const Key('note-sheet-edit')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('note-page-field')), '');
      await tester.tap(find.byKey(const Key('note-page-done')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-page-delete-note')));
      await tester.pumpAndSettle();

      expect(noteRepo.lastDeletedNoteId, 'n1');
      expect(noteRepo.upsertNoteCallCount, 0);
      expect(find.text('Great day.'), findsNothing);
      expect(find.text('Then rain.'), findsOneWidget);
    });

    testWidgets('long-press → Delete asks; Keep keeps it, Delete removes it', (
      tester,
    ) async {
      final noteRepo = repoWith(['Great day.']);
      await pumpDay(tester, noteRepo);

      await longPressNote(tester, 'n1');
      await tester.tap(find.byKey(const Key('note-sheet-delete')));
      await tester.pumpAndSettle();
      expect(find.textContaining('note?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('note-delete-keep')));
      await tester.pumpAndSettle();
      expect(noteRepo.deleteNoteCallCount, 0);
      expect(find.text('Great day.'), findsOneWidget);

      await longPressNote(tester, 'n1');
      await tester.tap(find.byKey(const Key('note-sheet-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-delete-confirm')));
      await tester.pumpAndSettle();

      expect(noteRepo.lastDeletedNoteId, 'n1');
      expect(find.text('Great day.'), findsNothing);
    });

    testWidgets('a deleted note folds away before it leaves (#407)', (
      tester,
    ) async {
      final noteRepo = repoWith(['Great day.', 'Then rain.']);
      await pumpDay(tester, noteRepo);

      await longPressNote(tester, 'n1');
      await tester.tap(find.byKey(const Key('note-sheet-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-delete-confirm')));
      await tester.pump(); // the sheet starts closing
      await tester.pump(const Duration(milliseconds: 300)); // sheet gone
      // Mid-fold: the delete is under way, the card is still leaving.
      expect(noteRepo.deleteNoteCallCount, 1);
      await tester.pump(const Duration(milliseconds: 100)); // fold done
      await tester.pump();

      expect(find.text('Great day.'), findsNothing);
      expect(find.text('Then rain.'), findsOneWidget);
      expect(find.text('Note deleted'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('on iOS a left swipe on a note offers Delete (#407)', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final noteRepo = repoWith(['Great day.']);
      await pumpDay(tester, noteRepo);

      await tester.drag(
        find.byKey(const Key('timeline-note-n1')),
        const Offset(-120, 0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-swipe-delete')));
      await tester.pumpAndSettle();
      expect(find.textContaining('note?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('note-delete-confirm')));
      await tester.pumpAndSettle();

      expect(noteRepo.lastDeletedNoteId, 'n1');
      expect(find.text('Great day.'), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('a failed delete puts the note back', (tester) async {
      final noteRepo = repoWith(['Great day.', 'Then rain.'])
        ..deleteNoteResult = const Left(NetworkFailure());
      await pumpDay(tester, noteRepo);

      await longPressNote(tester, 'n1');
      await tester.tap(find.byKey(const Key('note-sheet-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-delete-confirm')));
      await tester.pumpAndSettle();

      expect(noteRepo.deleteNoteCallCount, 1);
      expect(find.text('Great day.'), findsOneWidget);
    });

    testWidgets('an empty draft can\'t be saved: Done does nothing (#663)', (
      tester,
    ) async {
      final noteRepo = repoWith(['Great day.']);
      await pumpDay(tester, noteRepo);

      await openNewAndType(tester, '   ');
      await tester.tap(find.byKey(const Key('note-page-done')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('note-page-field')), findsOneWidget);
      expect(noteRepo.upsertNoteCallCount, 0);
      expect(find.textContaining('note saved'), findsNothing);
    });

    testWidgets('Cancel with text asks first; Discard saves nothing', (
      tester,
    ) async {
      final noteRepo = repoWith(['Great day.']);
      await pumpDay(tester, noteRepo);

      await openNewAndType(tester, 'Scribbled.');
      await tester.tap(find.byKey(const Key('note-page-cancel')));
      await tester.pumpAndSettle();
      expect(find.text('Discard your changes?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('note-page-discard')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('note-page-field')), findsNothing);
      expect(noteRepo.upsertNoteCallCount, 0);
    });

    testWidgets('a long note folds to 4 lines and "more" opens it', (
      tester,
    ) async {
      await pumpDay(tester, repoWith(['A long day. ' * 40]));

      expect(find.byKey(const Key('timeline-note-collapsed')), findsOneWidget);
      await tester.tap(find.byKey(const Key('timeline-note-more')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('timeline-note-collapsed')), findsNothing);
      expect(find.text('less'), findsOneWidget);
    });
  });

  group('photo notes (#402)', () {
    Future<FakeJournalNoteRepository> openPhoto(
      WidgetTester tester, {
      List<String> notesOnPhoto = const [],
    }) async {
      final noteRepo = FakeJournalNoteRepository()
        ..notesForTripResult = Right([
          for (var i = 0; i < notesOnPhoto.length; i++)
            buildJournalNoteEntity(
              id: 'pn$i',
              dayDate: _today,
              content: notesOnPhoto[i],
              photoId: 'p1',
              createdAt: _today.add(Duration(hours: 9, minutes: i)),
            ),
        ]);
      await _pump(
        tester,
        tripRepo: FakeTripRepository()
          ..tripCardResult = Right(
            buildTripCard(id: 't1', startDate: _today, endDate: _today),
          ),
        photoRepo: FakePhotoRepository()
          ..photosResult = Right([
            buildPhotoEntity(id: 'p1', dayDate: _today, caption: 'Canal'),
          ]),
        noteRepo: noteRepo,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('timeline-photo-p1')));
      await tester.pumpAndSettle();
      return noteRepo;
    }

    testWidgets('a photo without a note shows the empty note card (#577)', (
      tester,
    ) async {
      await openPhoto(tester);

      expect(find.byKey(const Key('photo-note-placeholder')), findsOneWidget);
    });

    testWidgets("the photo view shows the photo's note", (tester) async {
      await openPhoto(tester, notesOnPhoto: ['Ducks.']);

      expect(
        tester.widget<Text>(find.byKey(const Key('photo-note-text'))).data,
        'Ducks.',
      );
    });

    testWidgets('writing a note on the photo saves it there and it shows on '
        'the timeline', (tester) async {
      final noteRepo = await openPhoto(tester);

      await tester.tap(find.byKey(const Key('photo-note-card')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('photo-note-field')),
        'Boats everywhere.',
      );
      await tester.pump(); // enables Done
      await tester.tap(find.byKey(const Key('photo-note-done')));
      await tester.pumpAndSettle();

      expect(noteRepo.lastCreatedPhotoId, 'p1');
      expect(find.byKey(const Key('photo-note-text')), findsOneWidget);

      await tester.tap(find.byKey(const Key('photo-view-close')));
      await tester.pumpAndSettle();
      expect(find.text('Boats everywhere.'), findsOneWidget);
      expect(find.byKey(const Key('timeline-note-on-photo')), findsOneWidget);
    });
  });

  testWidgets('shows the day\'s photos on the timeline', (tester) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(id: 't1', startDate: _today, endDate: _today),
      );
    final photoRepo = FakePhotoRepository()
      ..photosResult = Right([
        buildPhotoEntity(id: 'p1', dayDate: _today),
        buildPhotoEntity(id: 'p2', dayDate: _today),
      ]);
    await _pump(
      tester,
      tripRepo: tripRepo,
      photoRepo: photoRepo,
      noteRepo: FakeJournalNoteRepository(),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('timeline-photo-p1')), findsOneWidget);
    expect(find.byKey(const Key('timeline-photo-p2')), findsOneWidget);
    expect(find.textContaining('2 photos'), findsOneWidget);
  });

  testWidgets(
    'a group of 5 photos: same-size tiles that scroll sideways (#533)',
    (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', startDate: _today, endDate: _today),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([
          for (var i = 0; i < 5; i++)
            buildPhotoEntity(id: 'p$i', dayDate: _today),
        ]);
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: FakeJournalNoteRepository(),
      );
      await tester.pumpAndSettle();

      // Every tile the same size (#533); the rest scroll to the right.
      expect(find.text('+2'), findsNothing);
      final first = tester.getSize(find.byKey(const Key('timeline-photo-p0')));
      final strip = find.byKey(const Key('timeline-photo-strip'));
      expect(strip, findsOneWidget);
      await tester.dragUntilVisible(
        find.byKey(const Key('timeline-photo-p4')),
        strip,
        const Offset(-200, 0),
      );
      expect(
        tester.getSize(find.byKey(const Key('timeline-photo-p4'))),
        first,
      );
    },
  );

  testWidgets(
    'tapping a photo opens the day-scoped viewer at that index (#117)',
    (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', startDate: _today, endDate: _today),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([
          buildPhotoEntity(id: 'p1', dayDate: _today),
          buildPhotoEntity(id: 'p2', dayDate: _today),
        ]);
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: FakeJournalNoteRepository(),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('timeline-photo-p2')));
      await tester.pumpAndSettle();

      expect(find.text('2 / 2'), findsOneWidget);
    },
  );

  testWidgets("the capsule's Photo opens the photo capture entry sheet", (
    tester,
  ) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(id: 't1', startDate: _today, endDate: _today),
      );
    final photoRepo = FakePhotoRepository()..photosResult = const Right([]);
    // A note keeps the day non-empty, so the timeline and capsule show.
    final noteRepo = FakeJournalNoteRepository()
      ..notesForTripResult = Right([buildJournalNoteEntity(dayDate: _today)]);
    await _pump(
      tester,
      tripRepo: tripRepo,
      photoRepo: photoRepo,
      noteRepo: noteRepo,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('capture-photo')));
    await tester.pumpAndSettle();

    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('Choose from gallery'), findsOneWidget);
  });

  testWidgets('the To Do sheet check-off toggles the quest', (tester) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: _today,
          endDate: _today,
        ),
      );
    final photoRepo = FakePhotoRepository();
    final noteRepo = FakeJournalNoteRepository();
    final quest = buildQuestEntity(
      id: 'q1',
      dayDate: _today,
      title: 'Pack the car',
    );
    final questRepo = FakeQuestRepository()..questsResult = Right([quest]);
    await _pump(
      tester,
      tripRepo: tripRepo,
      photoRepo: photoRepo,
      noteRepo: noteRepo,
      questRepo: questRepo,
    );
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.byKey(const Key('journal-to-do-action')),
      find.byKey(const Key('journal-content-list')),
      const Offset(0, -200),
    );
    await tester.tap(find.byKey(const Key('journal-to-do-action')));
    await tester.pumpAndSettle();

    expect(find.text('Pack the car'), findsOneWidget);

    await tester.tap(find.byKey(const Key('quest-check-q1')));
    await tester.pumpAndSettle();

    expect(questRepo.toggleCallCount, 1);
  });

  testWidgets(
    'the Film action navigates to Wrap-up once unlocked (#94, #103, #577)',
    (tester) async {
      // Trip has ended and meets the wrap-up content minimum (>=15 photos,
      // >=1 note, docs/design/M6_MONETIZATION_SPEC.md §3) — see
      // JournalState.wrapUpAvailability.
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', startDate: _today, endDate: _today),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([
          for (var i = 0; i < 15; i++)
            buildPhotoEntity(id: 'p$i', dayDate: _today),
        ]);
      final noteRepo = FakeJournalNoteRepository()
        ..notesForTripResult = Right([
          buildJournalNoteEntity(id: 'n1', dayDate: _today),
        ]);
      final analytics = RecordingAnalytics();
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: noteRepo,
        analytics: analytics,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('capture-film')));
      await tester.pumpAndSettle();

      expect(find.text('Wrap-up'), findsOneWidget);
      expect(analytics.tracked, [
        'film_button_tapped is_ready=true is_first_film=true',
      ]);
    },
  );

  testWidgets(
    'Film is hidden while the trip has not ended yet (#103, #577)',
    (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(
            id: 't1',
            startDate: _today,
            endDate: _today.add(const Duration(days: 2)),
          ),
        );
      final photoRepo = FakePhotoRepository()..photosResult = const Right([]);
      final noteRepo = FakeJournalNoteRepository();
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: noteRepo,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('capture-film')), findsNothing);
      expect(
        find.byKey(const Key('journal-view-wrap-up-action')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Film stays dimmed with helper copy once ended but under the content '
    'minimum (#103, #577)',
    (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', startDate: _today, endDate: _today),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([buildPhotoEntity(id: 'p1', dayDate: _today)]);
      final noteRepo = FakeJournalNoteRepository()
        ..notesForTripResult = Right([
          buildJournalNoteEntity(id: 'n1', dayDate: _today),
        ]);
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: noteRepo,
      );
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        find.byKey(const Key('wrap-up-explainer-card')),
        find.byKey(const Key('journal-content-list')),
        const Offset(0, -200),
      );

      // Film stays in the bar, dimmed (Leo, #577).
      expect(find.byKey(const Key('capture-film')), findsOneWidget);
      expect(
        find.byKey(const Key('journal-view-wrap-up-action')),
        findsNothing,
      );
      expect(
        find.text(
          'Your film needs a little more to work with. Add 14 more '
          'photos to unlock it.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the film style follows the stored route when there is one (#507)',
    (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(
            id: 't1',
            startDate: _today,
            endDate: _today,
            vibes: const ['Foodie'],
          ),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([buildPhotoEntity(id: 'p1', dayDate: _today)]);
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: FakeJournalNoteRepository(),
        // Routed by the photos, not the vibes: the server's answer (#628).
        filmFor: (_) => FilmTemplate.fieldNotes,
      );
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        find.byKey(const Key('journal-film-style')),
        find.byKey(const Key('journal-content-list')),
        const Offset(0, -200),
      );
      expect(find.text('Film style: Field Notes'), findsOneWidget);
    },
  );

  testWidgets(
    'shows the film style the vibes chose under View wrap-up (#433)',
    (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(
            id: 't1',
            startDate: _today,
            endDate: _today,
            vibes: const ['Foodie', 'Nightlife'],
          ),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([buildPhotoEntity(id: 'p1', dayDate: _today)]);
      final noteRepo = FakeJournalNoteRepository();
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: noteRepo,
      );
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        find.byKey(const Key('journal-film-style')),
        find.byKey(const Key('journal-content-list')),
        const Offset(0, -200),
      );
      expect(find.text('Film style: Neon Night'), findsOneWidget);
    },
  );

  testWidgets(
    'offline, the film style line hides rather than guess (#628)',
    (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(
            id: 't1',
            startDate: _today,
            endDate: _today,
            vibes: const ['Nightlife'],
          ),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([buildPhotoEntity(id: 'p1', dayDate: _today)]);
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: FakeJournalNoteRepository(),
        filmPreviewFailure: const NetworkFailure(),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-film-style')), findsNothing);
      expect(find.textContaining('Film style'), findsNothing);
    },
  );

  testWidgets(
    "the header's stars badge shows the account's real total, not 0 (#105)",
    (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(
            id: 't1',
            startDate: _today.subtract(const Duration(days: 1)),
            endDate: _today.add(const Duration(days: 1)),
          ),
        );
      final photoRepo = FakePhotoRepository()..photosResult = const Right([]);
      final noteRepo = FakeJournalNoteRepository();
      final profileStatsRepo = FakeProfileStatsRepository()
        ..statsResult = const Right(
          ProfileStatsEntity(
            memories: 1,
            places: 0,
            countries: 0,
            days: 0,
            stars: 42,
            photos: 0,
            notes: 0,
          ),
        );
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: noteRepo,
        profileStatsRepo: profileStatsRepo,
      );
      await tester.pumpAndSettle();

      expect(find.text('42'), findsOneWidget);
    },
  );

  // docs/design/M6_MONETIZATION_SPEC.md §8 test matrix (#140).
  testWidgets(
    'Pro, 3 photos, 1 note → still locked — paying never bypasses the '
    'content gate (§0)',
    (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', startDate: _today, endDate: _today),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([
          for (var i = 0; i < 3; i++)
            buildPhotoEntity(id: 'p$i', dayDate: _today),
        ]);
      final noteRepo = FakeJournalNoteRepository()
        ..notesForTripResult = Right([
          buildJournalNoteEntity(id: 'n1', dayDate: _today),
        ]);
      final subscriptionRepo = FakeSubscriptionRepository()
        ..entitlementResult = Right(buildProEntitlement());
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: noteRepo,
        subscriptionRepo: subscriptionRepo,
      );
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        find.byKey(const Key('wrap-up-explainer-card')),
        find.byKey(const Key('journal-content-list')),
        const Offset(0, -200),
      );

      expect(
        find.byKey(const Key('journal-view-wrap-up-action')),
        findsNothing,
      );
      expect(find.byKey(const Key('wrap-up-explainer-card')), findsOneWidget);
      expect(find.textContaining('Nothing to buy'), findsNothing);
    },
  );

  group('day title (#186)', () {
    Future<void> pumpWithPhoto(
      WidgetTester tester, {
      required DateTime start,
      required DateTime end,
    }) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(
            id: 't1',
            name: 'Cabin 2026',
            startDate: start,
            endDate: end,
          ),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([buildPhotoEntity(id: 'p1', dayDate: _today)]);
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: FakeJournalNoteRepository(),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a single-day memory shows the name with no "Day 1 —"', (
      tester,
    ) async {
      await pumpWithPhoto(tester, start: _today, end: _today);

      expect(find.text('Cabin 2026'), findsOneWidget);
      expect(find.textContaining('Day 1 —'), findsNothing);
    });

    testWidgets('a multi-day memory keeps the "Day N —" prefix', (
      tester,
    ) async {
      await pumpWithPhoto(
        tester,
        start: _today.subtract(const Duration(days: 1)),
        end: _today.add(const Duration(days: 1)),
      );

      expect(find.text('Day 2 — Cabin 2026'), findsOneWidget);
    });
  });

  testWidgets('an empty day shows the notebook page and no capsule', (
    tester,
  ) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(id: 't1', startDate: _today, endDate: _today),
      );
    await _pump(
      tester,
      tripRepo: tripRepo,
      photoRepo: FakePhotoRepository()..photosResult = const Right([]),
      noteRepo: FakeJournalNoteRepository(),
    );
    await tester.pumpAndSettle();

    final weekday = DateFormat.EEEE('en').format(_today);
    expect(find.byKey(const Key('timeline-empty-day')), findsOneWidget);
    expect(find.text('Nothing written for $weekday yet'), findsOneWidget);
    expect(find.byKey(const Key('capture-capsule')), findsNothing);
    expect(find.byKey(const Key('journal-day-timeline')), findsNothing);
  });

  testWidgets(
    'an empty day looks identical for a Pro user — no upsell on the page',
    (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', startDate: _today, endDate: _today),
        );
      final subscriptionRepo = FakeSubscriptionRepository()
        ..entitlementResult = Right(buildProEntitlement());
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: FakePhotoRepository()..photosResult = const Right([]),
        noteRepo: FakeJournalNoteRepository(),
        subscriptionRepo: subscriptionRepo,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('timeline-empty-day')), findsOneWidget);
      expect(find.textContaining('Upgrade'), findsNothing);
      expect(find.textContaining(r'$'), findsNothing);
    },
  );

  testWidgets('a day with a photo shows the timeline and capsule', (
    tester,
  ) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(id: 't1', startDate: _today, endDate: _today),
      );
    await _pump(
      tester,
      tripRepo: tripRepo,
      photoRepo: FakePhotoRepository()
        ..photosResult = Right([buildPhotoEntity(id: 'p1', dayDate: _today)]),
      noteRepo: FakeJournalNoteRepository(),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('timeline-empty-day')), findsNothing);
    expect(find.byKey(const Key('journal-day-timeline')), findsOneWidget);
    expect(find.byKey(const Key('capture-capsule')), findsOneWidget);
  });

  testWidgets('the Journal has no bottom bar; the capsule sits at the '
      'bottom on its own (#410)', (tester) async {
    await _pump(
      tester,
      tripRepo: FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', startDate: _today, endDate: _today),
        ),
      photoRepo: FakePhotoRepository()
        ..photosResult = Right([buildPhotoEntity(id: 'p1', dayDate: _today)]),
      noteRepo: FakeJournalNoteRepository(),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppBottomNavBar), findsNothing);
    final screen = tester.getSize(find.byType(JournalPage));
    final capsule = tester.getRect(find.byKey(const Key('capture-capsule')));
    expect(screen.height - capsule.bottom, lessThan(40));
  });

  testWidgets('the last row scrolls clear of the capsule (#410)', (
    tester,
  ) async {
    await _pump(
      tester,
      tripRepo: FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', startDate: _today, endDate: _today),
        ),
      photoRepo: FakePhotoRepository()
        ..photosResult = Right([buildPhotoEntity(id: 'p1', dayDate: _today)]),
      noteRepo: FakeJournalNoteRepository(),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('journal-content-list')),
      const Offset(0, -3000),
    );
    await tester.pumpAndSettle();

    final capsule = tester.getRect(find.byKey(const Key('capture-capsule')));
    final last = tester.getRect(find.byType(JournalActionButtons));
    expect(last.bottom, lessThan(capsule.top));
  });

  testWidgets('the empty day\'s Write the first note opens the note page', (
    tester,
  ) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(id: 't1', startDate: _today, endDate: _today),
      );
    final noteRepo = FakeJournalNoteRepository();
    await _pump(
      tester,
      tripRepo: tripRepo,
      photoRepo: FakePhotoRepository()..photosResult = const Right([]),
      noteRepo: noteRepo,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('timeline-empty-write')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('note-page-field')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('note-page-field')),
      'First line.',
    );
    await tester.pump(); // enables Done
    await tester.tap(find.byKey(const Key('note-page-done')));
    await tester.pumpAndSettle();

    expect(noteRepo.createNoteCallCount, 1);
    expect(find.text('First line.'), findsOneWidget);
    expect(find.byKey(const Key('timeline-empty-day')), findsNothing);
  });

  group('deleting a photo (#165)', () {
    Future<FakePhotoRepository> openViewerOnFirstPhoto(
      WidgetTester tester, {
      Either<Failure, void>? deleteResult,
      FakeProfileStatsRepository? profileStatsRepo,
    }) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', startDate: _today, endDate: _today),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([
          buildPhotoEntity(id: 'p1', dayDate: _today),
          buildPhotoEntity(id: 'p2', dayDate: _today),
        ])
        ..deletePhotoResult = deleteResult;
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: FakeJournalNoteRepository(),
        profileStatsRepo: profileStatsRepo,
      );
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.byKey(const Key('timeline-photo-p1')),
        find.byKey(const Key('journal-content-list')),
        const Offset(0, -200),
      );
      await tester.tap(find.byKey(const Key('timeline-photo-p1')));
      await tester.pumpAndSettle();
      return photoRepo;
    }

    Future<void> deleteFromViewer(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('photo-view-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('photo-delete-confirm')));
      await tester.pumpAndSettle();
    }

    Future<void> closeViewer(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('photo-view-close')));
      await tester.pumpAndSettle();
    }

    testWidgets('removes it from the timeline and the count immediately', (
      tester,
    ) async {
      final photoRepo = await openViewerOnFirstPhoto(tester);

      await deleteFromViewer(tester);
      await closeViewer(tester);

      expect(photoRepo.deletedPhotoIds, ['p1']);
      expect(find.byKey(const Key('timeline-photo-p1')), findsNothing);
      expect(find.byKey(const Key('timeline-photo-p2')), findsOneWidget);
      expect(find.textContaining('1 photo'), findsOneWidget);
    });

    testWidgets('refetches the star total, since the photo ✦2 is taken '
        'back', (tester) async {
      final statsRepo = FakeProfileStatsRepository();
      await openViewerOnFirstPhoto(tester, profileStatsRepo: statsRepo);
      final before = statsRepo.getStatsCallCount;

      await deleteFromViewer(tester);

      expect(statsRepo.getStatsCallCount, greaterThan(before));
    });

    testWidgets('a failed delete puts it back on the timeline', (tester) async {
      await openViewerOnFirstPhoto(
        tester,
        deleteResult: const Left(NetworkFailure()),
      );

      await deleteFromViewer(tester);
      await closeViewer(tester);

      expect(find.byKey(const Key('timeline-photo-p1')), findsOneWidget);
      expect(find.textContaining('2 photos'), findsOneWidget);
    });
  });

  group('a photo added to another day (#483)', () {
    Future<FakePhotoRepository> pumpDay(WidgetTester tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', startDate: _today, endDate: _today),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([
          buildPhotoEntity(
            id: 'p1',
            dayDate: _today,
            takenAt: DateTime(_today.year, _today.month, _today.day, 9),
          ),
          // Taken a year before, added to today.
          buildPhotoEntity(
            id: 'old',
            dayDate: _today,
            takenAt: DateTime(_today.year - 1, _today.month, _today.day, 15),
          ),
        ]);
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: FakeJournalNoteRepository(),
      );
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.byKey(const Key('timeline-photo-old')),
        find.byKey(const Key('journal-content-list')),
        const Offset(0, -200),
      );
      return photoRepo;
    }

    testWidgets('shows "added later" at the end of the day, no date', (
      tester,
    ) async {
      await pumpDay(tester);

      // No LATER divider (#533): the row's own rail label says it.
      expect(find.text('LATER'), findsNothing);
      expect(find.text('ADDED LATER'), findsOneWidget);
      expect(find.text('3:00 PM'), findsNothing);
      final later = tester.getTopLeft(find.text('ADDED LATER')).dy;
      final morning = tester.getTopLeft(find.text('9:00 AM')).dy;
      expect(later, greaterThan(morning));
    });
  });

  group('long-press on a timeline photo (#424)', () {
    Future<FakePhotoRepository> pumpDay(
      WidgetTester tester, {
      Either<Failure, void>? deleteResult,
    }) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', startDate: _today, endDate: _today),
        );
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([
          buildPhotoEntity(id: 'p1', dayDate: _today, caption: 'Canal boat'),
          buildPhotoEntity(id: 'p2', dayDate: _today),
        ])
        ..deletePhotoResult = deleteResult;
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: photoRepo,
        noteRepo: FakeJournalNoteRepository(),
      );
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.byKey(const Key('timeline-photo-p1')),
        find.byKey(const Key('journal-content-list')),
        const Offset(0, -200),
      );
      return photoRepo;
    }

    Future<void> longPressP1(WidgetTester tester) async {
      await tester.longPress(find.byKey(const Key('timeline-photo-p1')));
      await tester.pumpAndSettle();
    }

    testWidgets('opens the photo sheet with a preview, not the photo', (
      tester,
    ) async {
      await pumpDay(tester);

      await longPressP1(tester);

      expect(find.byKey(const Key('photo-sheet-preview')), findsOneWidget);
      expect(find.byKey(const Key('photo-sheet-delete')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('photo-sheet-preview')),
          matching: find.text('Canal boat'),
        ),
        findsOneWidget,
      );
      // The release didn't also open the viewer.
      expect(find.byKey(const Key('photo-view-close')), findsNothing);
    });

    testWidgets('Delete photo asks with the photo view\'s confirmation sheet '
        '(#577)', (tester) async {
      await pumpDay(tester);

      await longPressP1(tester);
      await tester.tap(find.byKey(const Key('photo-sheet-delete')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('photo-delete-sheet')), findsOneWidget);
      expect(find.byKey(const Key('photo-delete-body')), findsOneWidget);
      expect(find.byKey(const Key('photo-delete-keep')), findsOneWidget);
    });

    testWidgets('Delete photo → confirm folds it away, updates the count '
        'and shows a toast', (tester) async {
      final photoRepo = await pumpDay(tester);

      await longPressP1(tester);
      await tester.tap(find.byKey(const Key('photo-sheet-delete')));
      await tester.pumpAndSettle();
      expect(find.text('Delete this photo?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('photo-delete-confirm')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('fold-away')), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Photo deleted'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(photoRepo.deletedPhotoIds, ['p1']);
      expect(find.byKey(const Key('timeline-photo-p1')), findsNothing);
      expect(find.byKey(const Key('timeline-photo-p2')), findsOneWidget);
      expect(find.textContaining('1 photo'), findsOneWidget);
    });

    testWidgets('Keep on the confirm leaves the photo', (tester) async {
      final photoRepo = await pumpDay(tester);

      await longPressP1(tester);
      await tester.tap(find.byKey(const Key('photo-sheet-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('photo-delete-keep')));
      await tester.pumpAndSettle();

      expect(photoRepo.deletedPhotoIds, isEmpty);
      expect(find.byKey(const Key('timeline-photo-p1')), findsOneWidget);
    });

    testWidgets('Cancel closes the sheet and deletes nothing', (
      tester,
    ) async {
      final photoRepo = await pumpDay(tester);

      await longPressP1(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('photo-sheet-preview')), findsNothing);
      expect(photoRepo.deletedPhotoIds, isEmpty);
    });

    testWidgets('a failed delete puts it back', (tester) async {
      await pumpDay(tester, deleteResult: const Left(NetworkFailure()));

      await longPressP1(tester);
      await tester.tap(find.byKey(const Key('photo-sheet-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('photo-delete-confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('timeline-photo-p1')), findsOneWidget);
      expect(find.textContaining('2 photos'), findsOneWidget);
    });

    testWidgets('a tap still opens the photo', (tester) async {
      await pumpDay(tester);

      await tester.tap(find.byKey(const Key('timeline-photo-p1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('photo-view-close')), findsOneWidget);
    });
  });

  group('To Do visibility (#164)', () {
    Future<void> pumpWith(
      WidgetTester tester, {
      required DateTime startDate,
      required DateTime endDate,
      required DateTime createdAt,
      List<QuestEntity> quests = const [],
    }) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(
            id: 't1',
            startDate: startDate,
            endDate: endDate,
            createdAt: createdAt,
          ),
        );
      await _pump(
        tester,
        tripRepo: tripRepo,
        photoRepo: FakePhotoRepository(),
        noteRepo: FakeJournalNoteRepository(),
        questRepo: FakeQuestRepository()..questsResult = Right(quests),
      );
      await tester.pumpAndSettle();
    }

    final toDo = find.byKey(
      const Key('journal-to-do-action'),
      skipOffstage: false,
    );

    testWidgets('is hidden for a memory logged after its trip ended', (
      tester,
    ) async {
      await pumpWith(
        tester,
        startDate: _today.subtract(const Duration(days: 20)),
        endDate: _today.subtract(const Duration(days: 15)),
        createdAt: _today.subtract(const Duration(days: 2)),
      );
      expect(toDo, findsNothing);
    });

    testWidgets('stays for a past-created memory that already has quests', (
      tester,
    ) async {
      final start = _today.subtract(const Duration(days: 20));
      await pumpWith(
        tester,
        startDate: start,
        endDate: _today.subtract(const Duration(days: 15)),
        createdAt: _today.subtract(const Duration(days: 2)),
        quests: [buildQuestEntity(dayDate: start)],
      );
      expect(toDo, findsOneWidget);
    });

    testWidgets('is shown for a memory created mid-trip (regression)', (
      tester,
    ) async {
      await pumpWith(
        tester,
        startDate: _today.subtract(const Duration(days: 2)),
        endDate: _today.add(const Duration(days: 2)),
        createdAt: _today,
      );
      expect(toDo, findsOneWidget);
    });

    testWidgets('is shown for an upcoming memory (regression)', (tester) async {
      await pumpWith(
        tester,
        startDate: _today.add(const Duration(days: 5)),
        endDate: _today.add(const Duration(days: 9)),
        createdAt: _today,
      );
      expect(toDo, findsOneWidget);
    });
  });

  testWidgets('Back is pinned over the day, and there while loading and on '
      'an error (#663)', (tester) async {
    Future<void> pump(Either<Failure, TripCardEntity> trip) async {
      await _pump(
        tester,
        tripRepo: FakeTripRepository()..tripCardResult = trip,
        photoRepo: FakePhotoRepository(),
        noteRepo: FakeJournalNoteRepository()
          ..notesForTripResult = Right([
            for (var i = 0; i < 12; i++)
              buildJournalNoteEntity(
                id: 'n$i',
                dayDate: _today,
                content: 'Note $i',
              ),
          ]),
      );
      tester.view
        ..physicalSize = const Size(375, 667)
        ..devicePixelRatio = 1;
    }

    await pump(
      Right(buildTripCard(id: 't1', startDate: _today, endDate: _today)),
    );
    await tester.pump(Duration.zero);
    expectBackInPlace(tester);
    await tester.pumpAndSettle();
    await expectPinnedTopBar(tester);

    await tester.pumpWidget(const SizedBox());
    await pump(const Left(NetworkFailure()));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byKey(const Key('journal-stars-badge')), findsNothing);
    expectBackInPlace(tester);
  });
}
