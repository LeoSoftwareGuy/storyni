import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:traviato/features/trip/presentation/widgets/create/edit_dates_sheet.dart';
import 'package:traviato/features/trip/presentation/widgets/create/range_calendar.dart';
import 'package:traviato/core/config/router/route_constants.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/core/widgets/app_bottom_nav_bar.dart';
import 'package:traviato/features/journal/presentation/providers/journal_note_providers.dart';
import 'package:traviato/features/photo/presentation/providers/photo_providers.dart';
import 'package:traviato/features/quest/presentation/pages/plan_page.dart';
import 'package:traviato/features/quest/presentation/providers/quest_providers.dart';
import 'package:traviato/features/quest/presentation/widgets/plan_images.dart';
import 'package:traviato/features/trip/domain/entities/trip_dates_change_entity.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';

import '../../../../helpers/glass_top_bar.dart';
import '../../../journal/fakes/fake_journal_note_repository.dart';
import '../../../photo/fakes/fake_photo_repository.dart';
import '../../../trip/fakes/fake_trip_repository.dart';
import '../../fakes/fake_quest_repository.dart';

DateTime get _today {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

Future<void> _pump(
  WidgetTester tester, {
  required FakeTripRepository tripRepo,
  required FakeQuestRepository questRepo,
  FakePhotoRepository? photoRepo,
  FakeJournalNoteRepository? noteRepo,
}) async {
  final router = GoRouter(
    initialLocation: '/plan',
    routes: [
      GoRoute(
        path: '/plan',
        builder: (context, state) => const PlanPage(tripId: 't1'),
      ),
      GoRoute(
        path: '/back',
        builder: (context, state) => const Scaffold(body: Text('back')),
      ),
      GoRoute(
        path: '/memory/:tripId/checklist',
        name: RouteNames.tripChecklist,
        builder: (context, state) =>
            const Scaffold(body: Text('checklist page')),
      ),
      GoRoute(
        path: '/home',
        name: RouteNames.home,
        builder: (context, state) => const Scaffold(body: Text('home page')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tripRepositoryProvider.overrideWithValue(tripRepo),
        questRepositoryProvider.overrideWithValue(questRepo),
        photoRepositoryProvider.overrideWithValue(
          photoRepo ?? FakePhotoRepository(),
        ),
        journalNoteRepositoryProvider.overrideWithValue(
          noteRepo ?? FakeJournalNoteRepository(),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    ),
  );
}

void main() {
  testWidgets('renders the timeline for the current day', (tester) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: _today.subtract(const Duration(days: 30)),
          endDate: _today.add(const Duration(days: 30)),
        ),
      );
    final questRepo = FakeQuestRepository()
      ..questsResult = Right([
        buildQuestEntity(
          id: 'q1',
          dayDate: _today,
          title: 'Pack the car',
          placeText: 'Cooler, blankets, hiking boots',
          time: const Duration(hours: 8),
        ),
      ]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    expect(find.text('Pack the car'), findsOneWidget);
    expect(find.text('Cooler, blankets, hiking boots'), findsOneWidget);
    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('1 quest planned · 61 days total'), findsOneWidget);
  });

  testWidgets('has one edit entry (the ⋯ icon) and no bottom navbar (#578)', (
    tester,
  ) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: _today.subtract(const Duration(days: 1)),
          endDate: _today.add(const Duration(days: 1)),
        ),
      );
    final questRepo = FakeQuestRepository()..questsResult = const Right([]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    expect(find.text('Edit'), findsNothing);
    expect(find.byKey(const Key('plan-manage-action')), findsOneWidget);
    expect(find.byType(AppBottomNavBar), findsNothing);
    expect(find.text('Home'), findsNothing);
    expect(find.text('Expenses'), findsNothing);
  });

  testWidgets('shows the empty-day state with no quests', (tester) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: _today.subtract(const Duration(days: 1)),
          endDate: _today.add(const Duration(days: 1)),
        ),
      );
    final questRepo = FakeQuestRepository()..questsResult = const Right([]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    expect(find.text('+ Add a quest to Day 2'), findsOneWidget);
  });

  testWidgets('shows the blocking message for a memory with no dates', (
    tester,
  ) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(buildTripCard(id: 't1'));
    final questRepo = FakeQuestRepository();
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    expect(
      find.text('Add dates to this memory to start planning your days.'),
      findsOneWidget,
    );
  });

  testWidgets('add-quest sheet validates the required name', (tester) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: _today.subtract(const Duration(days: 1)),
          endDate: _today.add(const Duration(days: 1)),
        ),
      );
    final questRepo = FakeQuestRepository()..questsResult = const Right([]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Add a quest to Day 2'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Give this plan a name.'), findsOneWidget);
    expect(questRepo.addQuestCallCount, 0);
  });

  testWidgets('the quest time opens the sky dial and saves what it picks', (
    tester,
  ) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: _today.subtract(const Duration(days: 1)),
          endDate: _today.add(const Duration(days: 1)),
        ),
      );
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final questRepo = FakeQuestRepository()..questsResult = const Right([]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Add a quest to Day 2'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Sunset walk');
    await tester.tap(find.text('No time set'));
    // The dial's sky loops forever, so step time instead of settling.
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('QUEST TIME'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^Noon')));
    // The dial glides to the pick before Done reads it.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('Done'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('12:00'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await tester.pumpAndSettle();
    expect(questRepo.lastAddTime, const Duration(hours: 12));
    handle.dispose();
  });

  testWidgets('tapping the check circle toggles completion', (tester) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: _today.subtract(const Duration(days: 1)),
          endDate: _today.add(const Duration(days: 1)),
        ),
      );
    final quest = buildQuestEntity(
      id: 'q1',
      dayDate: _today,
      title: 'Pack the car',
    );
    final questRepo = FakeQuestRepository()..questsResult = Right([quest]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quest-check-q1')));
    await tester.pumpAndSettle();

    expect(questRepo.toggleCallCount, 1);
  });

  testWidgets('checking a quest shows the star toast', (tester) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: _today.subtract(const Duration(days: 1)),
          endDate: _today.add(const Duration(days: 1)),
        ),
      );
    final quest = buildQuestEntity(
      id: 'q1',
      dayDate: _today,
      title: 'Pack the car',
    );
    final questRepo = FakeQuestRepository()..questsResult = Right([quest]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quest-check-q1')));
    await tester.pump();

    expect(find.text('+1 ✦ · quest done'), findsOneWidget);
  });

  testWidgets('unchecking a quest does not show the star toast', (
    tester,
  ) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: _today.subtract(const Duration(days: 1)),
          endDate: _today.add(const Duration(days: 1)),
        ),
      );
    final quest = buildQuestEntity(
      id: 'q1',
      dayDate: _today,
      title: 'Pack the car',
      completedAt: DateTime(2026, 1, 2),
    );
    final questRepo = FakeQuestRepository()..questsResult = Right([quest]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quest-check-q1')));
    await tester.pump();

    expect(find.text('+1 ✦ · quest done'), findsNothing);
  });

  testWidgets('the app-bar checklist action navigates to the checklist '
      'route', (tester) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: _today.subtract(const Duration(days: 1)),
          endDate: _today.add(const Duration(days: 1)),
        ),
      );
    final questRepo = FakeQuestRepository()..questsResult = const Right([]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('plan-checklist-action')));
    await tester.pumpAndSettle();

    expect(find.text('checklist page'), findsOneWidget);
  });

  testWidgets('a single-day memory drops the Day 1 framing (#186)', (
    tester,
  ) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(id: 't1', startDate: _today, endDate: _today),
      );
    final questRepo = FakeQuestRepository()..questsResult = const Right([]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    expect(find.text('Day 1 of 1'), findsNothing);
    expect(find.text('Day 1'), findsNothing);
    expect(find.text('0 quests planned · 1 day total'), findsOneWidget);
    expect(
      find.text(DateFormat('EEEE, d MMM').format(_today)),
      findsOneWidget,
    );
    expect(find.text('+ Add a quest'), findsOneWidget);
  });

  testWidgets('renders the cover banner with dates, place, and the day pill', (
    tester,
  ) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          destination: 'Cortina d\'Ampezzo',
          startDate: _today,
          endDate: _today.add(const Duration(days: 4)),
        ),
      );
    final questRepo = FakeQuestRepository()..questsResult = const Right([]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    expect(find.text('Cortina d\'Ampezzo'), findsOneWidget);
    expect(find.text('Day 1 of 5'), findsOneWidget);

    // High filter quality on the upscaled banner asset (issue #82) — not a
    // substitute for real resolution, but the best the renderer can do.
    final banner = tester.widget<Image>(
      find.byWidgetPredicate(
        (w) => w is Image && w.image is AssetImage,
      ),
    );
    expect((banner.image as AssetImage).assetName, PlanImages.banner);
    expect(banner.filterQuality, FilterQuality.high);
  });

  testWidgets(
    'the cover banner always uses the fixed balloons-wide asset, not the '
    'trip cover',
    (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(id: 't1', coverImagePath: 'asset:hero'),
        );
      final questRepo = FakeQuestRepository()..questsResult = const Right([]);
      await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
      await tester.pumpAndSettle();

      final bannerFinder = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == PlanImages.banner,
      );
      expect(bannerFinder, findsOneWidget);
    },
  );

  testWidgets('tapping a pager segment jumps to that day', (tester) async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: _today.subtract(const Duration(days: 2)),
          endDate: _today.add(const Duration(days: 2)),
        ),
      );
    final questRepo = FakeQuestRepository()..questsResult = const Right([]);
    await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
    await tester.pumpAndSettle();

    // Today is Day 3 of the 5-day range.
    expect(find.text('Day 3'), findsOneWidget);

    await tester.tap(find.byKey(const Key('day-segment-1')));
    await tester.pumpAndSettle();

    expect(find.text('Day 1'), findsOneWidget);
  });

  group('manage memory sheet', () {
    testWidgets('opens with the current name, dates, and delete resting', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(
            id: 't1',
            name: 'Dolomites, slowly',
            startDate: DateTime(2026, 8, 22),
            endDate: DateTime(2026, 8, 26),
          ),
        );
      final questRepo = FakeQuestRepository()..questsResult = const Right([]);
      await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('plan-manage-action')));
      await tester.pumpAndSettle();

      expect(find.text('Edit this memory'), findsOneWidget);
      expect(find.text('Dolomites, slowly'), findsWidgets);
      expect(find.byKey(const Key('manage-dates-card')), findsOneWidget);
      expect(find.text('Aug 22 – Aug 26, 2026'), findsOneWidget);
      expect(find.text('Delete this memory'), findsOneWidget);
      expect(find.text('Yes! Delete it forever'), findsNothing);
    });

    testWidgets('renaming calls the repository with the new name', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(buildTripCard(id: 't1', name: 'Old name'))
        ..updateTripResult = Right(
          buildTripEntity(id: 't1', name: 'New name'),
        );
      final questRepo = FakeQuestRepository()..questsResult = const Right([]);
      await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('plan-manage-action')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'New name');
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();

      expect(tripRepo.updateTripCallCount, 1);
      expect(tripRepo.lastUpdateName, 'New name');
    });

    group('edit dates (#271)', () {
      FakeTripRepository tripRepoFor22nd() =>
          FakeTripRepository()
            ..tripCardResult = Right(
              buildTripCard(
                id: 't1',
                startDate: DateTime(2026, 8, 22),
                endDate: DateTime(2026, 8, 26),
              ),
            );

      Future<void> openManageAndPickStart(
        WidgetTester tester,
        FakeTripRepository tripRepo, {
        String day = '24',
        bool save = true,
      }) async {
        final questRepo = FakeQuestRepository()..questsResult = const Right([]);
        await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('plan-manage-action')));
        await tester.pumpAndSettle();
        await pickStart(tester, day: day, save: save);
      }

      testWidgets(
        'picking dates in the sheet saves nothing until its Save',
        (tester) async {
          final tripRepo = tripRepoFor22nd();
          await openManageAndPickStart(tester, tripRepo, save: false);

          expect(tripRepo.setTripDatesCallCount, 0);
          expect(tripRepo.previewTripDatesCallCount, 0);
          expect(find.text('Aug 24 – Aug 26, 2026'), findsOneWidget);
          expect(find.text('Save dates'), findsNothing); // no second step
        },
      );

      testWidgets(
        'with nothing outside the new range Save saves and closes the sheet',
        (tester) async {
          final tripRepo = tripRepoFor22nd();
          await openManageAndPickStart(tester, tripRepo);

          expect(tripRepo.previewTripDatesCallCount, 1);
          expect(tripRepo.setTripDatesCallCount, 1);
          expect(tripRepo.lastSetStartDate, DateTime(2026, 8, 24));
          expect(tripRepo.lastSetEndDate, DateTime(2026, 8, 26));
          expect(find.byType(EditDatesSheet), findsNothing);
        },
      );

      testWidgets(
        'content outside the range arms "Delete and save" in the sheet with '
        'the counts; only the second tap saves',
        (tester) async {
          final tripRepo = tripRepoFor22nd()
            ..previewTripDatesResult = const Right(
              TripDatesChangeEntity(
                quests: 4,
                notes: 6,
                photos: 23,
                bonusTasks: 0,
              ),
            );
          await openManageAndPickStart(tester, tripRepo);

          expect(tripRepo.setTripDatesCallCount, 0);
          expect(find.byType(EditDatesSheet), findsOneWidget);
          expect(
            find.text(
              'Outside 24 Aug 2026 – 26 Aug 2026: 6 notes, 23 photos, '
              "4 quests. They'll be deleted. This can't be undone.",
            ),
            findsOneWidget,
          );

          await tester.tap(find.byKey(const Key('edit-dates-delete-and-save')));
          await tester.pumpAndSettle();

          expect(tripRepo.previewTripDatesCallCount, 1); // not re-asked
          expect(tripRepo.setTripDatesCallCount, 1);
          expect(find.byType(EditDatesSheet), findsNothing);
        },
      );

      testWidgets('changing the dates again disarms the warning', (
        tester,
      ) async {
        final tripRepo = tripRepoFor22nd()
          ..previewTripDatesResult = const Right(
            TripDatesChangeEntity(
              quests: 0,
              notes: 1,
              photos: 0,
              bonusTasks: 0,
            ),
          );
        await openManageAndPickStart(tester, tripRepo);
        expect(find.text('Delete and save'), findsOneWidget);

        await pickStart(
          tester,
          day: '9',
          endDay: '10',
          open: false,
          save: false,
        );

        expect(find.text('Delete and save'), findsNothing);
        expect(tripRepo.setTripDatesCallCount, 0);
      });
    });

    testWidgets('delete arms on first tap, showing real photo/note counts', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(buildTripCard(id: 't1'));
      final questRepo = FakeQuestRepository()..questsResult = const Right([]);
      final photoRepo = FakePhotoRepository()
        ..photosResult = Right([
          buildPhotoEntity(id: 'p1'),
          buildPhotoEntity(id: 'p2'),
        ]);
      final noteRepo = FakeJournalNoteRepository()
        ..notesForTripResult = Right([buildJournalNoteEntity(id: 'n1')]);
      await _pump(
        tester,
        tripRepo: tripRepo,
        questRepo: questRepo,
        photoRepo: photoRepo,
        noteRepo: noteRepo,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('plan-manage-action')));
      await tester.pumpAndSettle();

      // The sheet scrolls since it gained Where (#487).
      await tester.ensureVisible(find.text('Delete this memory'));
      await tester.tap(find.text('Delete this memory'));
      await tester.pumpAndSettle();

      expect(find.text('Yes! Delete it forever'), findsOneWidget);
      expect(
        find.textContaining('This removes 2 photos and 1 day of notes'),
        findsOneWidget,
      );
      expect(tripRepo.deleteTripCallCount, 0);
    });

    testWidgets('confirming delete deletes the trip and navigates Home', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(buildTripCard(id: 't1'))
        ..deleteTripResult = const Right(null);
      final questRepo = FakeQuestRepository()..questsResult = const Right([]);
      await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('plan-manage-action')));
      await tester.pumpAndSettle();

      // The sheet scrolls since it gained Where (#487).
      await tester.ensureVisible(find.text('Delete this memory'));
      await tester.tap(find.text('Delete this memory'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Yes! Delete it forever'));
      await tester.tap(find.text('Yes! Delete it forever'));
      await tester.pumpAndSettle();

      expect(tripRepo.deleteTripCallCount, 1);
      expect(find.text('home page'), findsOneWidget);
    });

    testWidgets('closing the sheet disarms delete', (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(buildTripCard(id: 't1'));
      final questRepo = FakeQuestRepository()..questsResult = const Right([]);
      await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('plan-manage-action')));
      await tester.pumpAndSettle();
      // The sheet scrolls since it gained Where (#487).
      await tester.ensureVisible(find.text('Delete this memory'));
      await tester.tap(find.text('Delete this memory'));
      await tester.pumpAndSettle();
      expect(find.text('Yes! Delete it forever'), findsOneWidget);

      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('plan-manage-action')));
      await tester.pumpAndSettle();

      expect(find.text('Delete this memory'), findsOneWidget);
      expect(find.text('Yes! Delete it forever'), findsNothing);
    });
  });

  group('past-created memory (#164)', () {
    testWidgets('offers no add-quest row', (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(
            id: 't1',
            startDate: _today.subtract(const Duration(days: 20)),
            endDate: _today.subtract(const Duration(days: 15)),
            createdAt: _today.subtract(const Duration(days: 2)),
          ),
        );
      final questRepo = FakeQuestRepository()..questsResult = const Right([]);
      await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
      await tester.pumpAndSettle();

      expect(find.textContaining('+ Add a quest'), findsNothing);
    });

    testWidgets('a memory created mid-trip still offers the add-quest row', (
      tester,
    ) async {
      final tripRepo = FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(
            id: 't1',
            startDate: _today.subtract(const Duration(days: 2)),
            endDate: _today.add(const Duration(days: 2)),
            createdAt: _today,
          ),
        );
      final questRepo = FakeQuestRepository()..questsResult = const Right([]);
      await _pump(tester, tripRepo: tripRepo, questRepo: questRepo);
      await tester.pumpAndSettle();

      expect(find.textContaining('+ Add a quest'), findsOneWidget);
    });
  });
}

/// Opens the Manage sheet's dates card and picks [day]…[endDay] in the
/// month shown (tap, tap); with [save], taps the sheet's Save too
/// (#271, #514).
Future<void> pickStart(
  WidgetTester tester, {
  required String day,
  String endDay = '26',
  bool open = true,
  bool save = true,
}) async {
  if (open) {
    await tester.tap(find.byKey(const Key('manage-dates-card')));
    await tester.pumpAndSettle();
  }
  final calendar = find.byType(RangeCalendar);
  await tester.tap(
    find.descendant(of: calendar, matching: find.text(day)).first,
  );
  await tester.pump();
  await tester.tap(
    find.descendant(of: calendar, matching: find.text(endDay)).first,
  );
  await tester.pump();
  if (save) {
    await tester.tap(find.byKey(const Key('edit-dates-save')));
    await tester.pumpAndSettle();
  }
}

Future<void> tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(ElevatedButton, label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();

  testWidgets('the top bar is pinned with two 44 pt buttons; on an error '
      'only Back stays (#663)', (tester) async {
    tester.view
      ..physicalSize = const Size(375, 667)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      tripRepo: FakeTripRepository()
        ..tripCardResult = Right(
          buildTripCard(
            id: 't1',
            startDate: _today,
            endDate: _today.add(const Duration(days: 2)),
          ),
        ),
      questRepo: FakeQuestRepository(),
    );
    await tester.pumpAndSettle();
    final checklist = tester.getRect(
      find.byKey(const Key('plan-checklist-action')),
    );
    final more = tester.getRect(find.byKey(const Key('plan-manage-action')));
    expect(checklist.size, const Size(44, 44));
    expect(more.size, const Size(44, 44));
    expect(more.right, 375 - 16);
    expect(more.left - checklist.right, 8);
    await expectPinnedTopBar(tester, dy: 24);

    await tester.pumpWidget(const SizedBox());
    await _pump(
      tester,
      tripRepo: FakeTripRepository()
        ..tripCardResult = const Left(NetworkFailure()),
      questRepo: FakeQuestRepository(),
    );
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byKey(const Key('plan-manage-action')), findsNothing);
    expectBackInPlace(tester);
  });
}
