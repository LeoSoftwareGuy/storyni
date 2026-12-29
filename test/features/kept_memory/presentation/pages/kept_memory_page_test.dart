import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:traviato/core/config/router/route_constants.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/widgets/glass/glass_text_button.dart';
import 'package:traviato/features/bonus/presentation/providers/bonus_task_providers.dart';
import 'package:traviato/features/journal/domain/entities/journal_note_entity.dart';
import 'package:traviato/features/journal/presentation/providers/journal_note_providers.dart';
import 'package:traviato/features/kept_memory/presentation/pages/kept_memory_page.dart';
import 'package:traviato/features/kept_memory/presentation/pages/kept_memory_viewer_page.dart';
import 'package:traviato/features/kept_memory/presentation/widgets/kept_memory_hero.dart';
import 'package:traviato/features/photo/domain/entities/photo_entity.dart';
import 'package:traviato/features/photo/presentation/providers/photo_providers.dart';
import 'package:traviato/features/quest/domain/entities/quest_entity.dart';
import 'package:traviato/features/quest/presentation/providers/quest_providers.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';
import 'package:traviato/features/trip/domain/entities/trip_card_entity.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_moment.dart';
import 'package:traviato/features/wrap_up/presentation/providers/wrap_up_providers.dart';

import '../../../../helpers/glass_top_bar.dart';
import '../../../../helpers/localized_app.dart';
import '../../../bonus/fakes/fake_bonus_task_repository.dart';
import '../../../journal/fakes/fake_journal_note_repository.dart';
import '../../../photo/fakes/fake_photo_repository.dart';
import '../../../quest/fakes/fake_quest_repository.dart';
import '../../../storyni_director/fakes/fake_storyni_director_controller.dart';
import '../../../trip/fakes/fake_trip_repository.dart';
import '../../../wrap_up/fakes/fake_wrap_up_repository.dart';

final _trip = _tripNamed('One long road');

TripCardEntity _tripNamed(String name) => buildTripCard(
  name: name,
  startDate: DateTime(2026, 8, 12),
  endDate: DateTime(2026, 8, 16),
  durationDays: 5,
  status: TripStatus.finished,
  stars: 46,
  wrapUpPublishedAt: DateTime(2026, 8, 17, 12),
);

// imageUrl stays null throughout: thumbs render their placeholder, so no
// test ever touches the network.
final _photos = [
  buildPhotoEntity(
    id: 'p1',
    dayDate: DateTime(2026, 8, 12),
    takenAt: DateTime(2026, 8, 12, 5, 48),
    caption: 'Up at five for it.',
  ),
  buildPhotoEntity(
    id: 'p2',
    dayDate: DateTime(2026, 8, 13),
    takenAt: DateTime(2026, 8, 13, 10),
  ),
  buildPhotoEntity(
    id: 'p3',
    dayDate: DateTime(2026, 8, 13),
    takenAt: DateTime(2026, 8, 13, 15),
  ),
];

final _notes = [
  buildJournalNoteEntity(
    dayDate: DateTime(2026, 8, 12),
    content: 'Before either of us was awake.',
    createdAt: DateTime(2026, 8, 12, 21, 4),
  ),
  // Day 3 has a note and no photos.
  buildJournalNoteEntity(
    id: 'n3',
    dayDate: DateTime(2026, 8, 14),
    content: 'Rain all day. Cards and soup.',
    createdAt: DateTime(2026, 8, 14, 20),
    // An old one-a-day note: no real time of its own (#402).
    legacy: true,
  ),
];

final _quests = [
  buildQuestEntity(
    dayDate: DateTime(2026, 8, 12),
    title: 'Sunrise at the loch',
    completedAt: DateTime(2026, 8, 12, 6),
  ),
  buildQuestEntity(
    id: 'q2',
    dayDate: DateTime(2026, 8, 13),
    title: 'Row across',
  ),
];

Future<void> _pump(
  WidgetTester tester, {
  List<PhotoEntity>? photos,
  List<JournalNoteEntity>? notes,
  List<QuestEntity> quests = const [],
  Failure? tripFailure,
  FakeWrapUpRepository? wrapUpRepo,
  TripCardEntity? trip,
  Size size = const Size(420, 3000),
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/memory/t1',
    routes: [
      GoRoute(
        path: '/memory/:tripId',
        name: RouteNames.keptMemory,
        builder: (context, state) =>
            KeptMemoryPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/memory/:tripId/wrap-up',
        name: RouteNames.tripWrapUp,
        builder: (context, state) => Scaffold(
          body: Text('Film from=${state.uri.queryParameters['from']}'),
        ),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        tripRepositoryProvider.overrideWithValue(
          FakeTripRepository()
            ..tripCardResult = tripFailure == null
                ? Right(trip ?? _trip)
                : Left(tripFailure),
        ),
        photoRepositoryProvider.overrideWithValue(
          FakePhotoRepository()..photosResult = Right(photos ?? _photos),
        ),
        journalNoteRepositoryProvider.overrideWithValue(
          FakeJournalNoteRepository()
            ..notesForTripResult = Right(notes ?? _notes),
        ),
        questRepositoryProvider.overrideWithValue(
          FakeQuestRepository()..questsResult = Right(quests),
        ),
        bonusTaskRepositoryProvider.overrideWithValue(
          FakeBonusTaskRepository(),
        ),
        storyniDirectorControllerProvider.overrideWith(
          FakeStoryniDirectorController.new,
        ),
        wrapUpRepositoryProvider.overrideWithValue(
          wrapUpRepo ?? FakeWrapUpRepository(),
        ),
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: localizedRouterApp(locale: locale, routerConfig: router),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the hero, every day chapter and every note', (
    tester,
  ) async {
    await _pump(tester, quests: _quests);

    expect(find.text('One long road'), findsOneWidget);
    expect(find.text('KEPT FOREVER · 12–16 AUG 2026'), findsOneWidget);
    // Counts match the content below.
    expect(find.text('5 DAYS · 3 PHOTOS · 2 NOTES · ✦46'), findsOneWidget);
    expect(find.text('DAY 1 · WED 12 AUG'), findsOneWidget);
    expect(find.text('DAY 2 · THU 13 AUG'), findsOneWidget);
    expect(find.text('1 PHOTO ›'), findsOneWidget);
    expect(find.text('2 PHOTOS ›'), findsOneWidget);
    // Notes in full, exactly as written, with their time.
    expect(find.text('“Before either of us was awake.”'), findsOneWidget);
    // The phone's clock: 12-hour in tests.
    expect(find.text('9:04 PM'), findsOneWidget);
    expect(find.text('EARLIER NOTE'), findsOneWidget);
    expect(find.text('8:00 PM'), findsNothing);
    expect(find.text('KEPT FOREVER · SINCE 17 AUG 2026'), findsOneWidget);
    // The film's length, once its schedule is known.
    expect(
      find.descendant(
        of: find.byKey(const Key('kept-memory-play-film')),
        matching: find.textContaining(RegExp(r'^\d+:\d\d$')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a day with notes only has no strip and no photos link', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('DAY 3 · FRI 14 AUG'), findsOneWidget);
    expect(find.text('“Rain all day. Cards and soup.”'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('kept-memory-day-photos-3')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('kept-memory-day-photos-1')), findsOne);
  });

  testWidgets('the plan is collapsed, then lists every quest read-only', (
    tester,
  ) async {
    await _pump(tester, quests: _quests);

    expect(find.text('The plan'), findsOneWidget);
    expect(find.text('1 OF 2 DONE'), findsOneWidget);
    expect(find.text('Sunrise at the loch'), findsNothing);

    await tester.tap(find.byKey(const Key('kept-memory-plan-toggle')));
    await tester.pumpAndSettle();

    expect(find.text('Sunrise at the loch'), findsOneWidget);
    expect(find.text('Row across'), findsOneWidget);
    expect(find.text('D2'), findsOneWidget);
  });

  testWidgets('without a plan, the plan card is left out', (tester) async {
    await _pump(tester);

    expect(find.text('The plan'), findsNothing);
  });

  testWidgets('tapping a thumb opens the viewer on that photo', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('kept-memory-thumb-p3')));
    await tester.pumpAndSettle();

    expect(find.byType(KeptMemoryViewerPage), findsOneWidget);
    expect(find.text('DAY 2 · 3 / 3'), findsOneWidget);
  });

  testWidgets('a day\'s photos link opens the viewer at its first photo', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('kept-memory-day-photos-2')));
    await tester.pumpAndSettle();

    expect(find.text('DAY 2 · 2 / 3'), findsOneWidget);
  });

  testWidgets('Play the film opens it so it leads back here', (tester) async {
    await _pump(tester);

    await tester.tap(find.byKey(const Key('kept-memory-play-film')));
    await tester.pumpAndSettle();

    expect(find.text('Film from=memory'), findsOneWidget);
  });

  testWidgets('with no photos, the slideshow is off', (tester) async {
    await _pump(tester, photos: const []);

    final slideshow = tester.widget<GlassTextButton>(
      find.byKey(const Key('kept-memory-slideshow')),
    );
    expect(slideshow.onPressed, isNull);
    expect(find.text('5 DAYS · 2 NOTES · ✦46'), findsOneWidget);
  });

  testWidgets('shows a retry scaffold when the memory fails to load', (
    tester,
  ) async {
    await _pump(
      tester,
      tripFailure: const NetworkFailure(),
    );

    expect(find.text('Retry'), findsOneWidget);
    expectBackInPlace(tester);
  });

  testWidgets('a kept film whose photos changed offers a rebuild (#294)', (
    tester,
  ) async {
    await _pump(
      tester,
      wrapUpRepo: FakeWrapUpRepository()
        ..getOrGenerateResult = Right(
          buildWrapUpEntity(
            generatedAt: DateTime.utc(2026, 8, 17),
            publishedAt: DateTime.utc(2026, 8, 17, 12),
            // p9 was deleted after the film was kept.
            moments: const [WrapUpMoment(photoId: 'p9')],
          ),
        ),
    );

    expect(find.text('Photos changed · Rebuild film'), findsOneWidget);
  });

  testWidgets('an up-to-date kept film offers no rebuild', (tester) async {
    await _pump(tester);

    expect(find.byKey(const Key('film-out-of-date-chip')), findsNothing);
  });

  testWidgets('⋯ opens the edit sheet: name and cover, vibes and dates '
      'locked; closing it reloads the page and the film (#484)', (
    tester,
  ) async {
    final wrapUpRepo = FakeWrapUpRepository();
    await _pump(tester, wrapUpRepo: wrapUpRepo);
    final filmLoads = wrapUpRepo.getOrGenerateCallCount;

    await tester.tap(find.byKey(const Key('kept-memory-more')));
    await tester.pumpAndSettle();

    expect(find.text('Edit this memory'), findsOneWidget);
    expect(find.text('Rename'), findsOneWidget);
    expect(find.byKey(const Key('manage-kept-locked')), findsOneWidget);
    expect(find.byKey(const Key('memory-sheet-add-expense')), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // The film is fetched again, so it plays under a new name.
    expect(wrapUpRepo.getOrGenerateCallCount, greaterThan(filmLoads));
  });

  group('glass top bar over the hero (#663)', () {
    const se = Size(375, 667);
    double opacityOf(WidgetTester tester, String key) =>
        tester.widget<AnimatedOpacity>(find.byKey(Key(key))).opacity;

    testWidgets('the hero is 46 % of the screen; the fade and the name in the '
        'bar wait until it has scrolled away', (tester) async {
      await _pump(tester, size: se);
      final hero = tester.getSize(find.byType(KeptMemoryHero)).height;
      expect(hero, closeTo(667 * .46, .01));
      expectBackInPlace(tester);
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      Future<void> scrollPast(double past) async {
        position.jumpTo(hero - 80 + past);
        await tester.pump();
      }

      await scrollPast(-1);
      expect(opacityOf(tester, 'glass-scroll-fade'), 0);
      expect(opacityOf(tester, 'glass-bar-title'), 0);
      await scrollPast(24);
      expect(opacityOf(tester, 'glass-scroll-fade'), 1);
      expect(opacityOf(tester, 'glass-bar-title'), closeTo(4 / 30, .001));
      await scrollPast(50);
      expect(opacityOf(tester, 'glass-bar-title'), 1);
      expect(find.text('ONE LONG ROAD'), findsOneWidget);
      expectBackInPlace(tester);
      position.jumpTo(0);
      await tester.pump();
      expect(opacityOf(tester, 'glass-bar-title'), 0);
    });

    testWidgets('a long name in Russian with the largest text: the hero grows '
        'and nothing overlaps', (tester) async {
      const name = 'Мамин юбилей и длинная дорога домой через всю Карелию';
      await _pump(
        tester,
        size: se,
        locale: const Locale('ru'),
        textScale: 1.35,
        trip: _tripNamed(name),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(KeptMemoryHero)).height,
        greaterThan(667 * .46),
      );
      expect(tester.getTopLeft(find.text(name)).dy, greaterThan(50));
    });

    testWidgets('Play the film and Slideshow are 56 high, side by side', (
      tester,
    ) async {
      await _pump(tester, size: se);
      final play = tester.getRect(
        find.byKey(const Key('kept-memory-play-film')),
      );
      final slideshow = tester.getRect(
        find.byKey(const Key('kept-memory-slideshow')),
      );
      expect(play.height, 56);
      expect(slideshow.height, 56);
      expect(slideshow.left - play.right, 10);
      expect(play.left, 22);
      expect(slideshow.right, 375 - 22);
      expect(find.text('▶'), findsNothing);
    });
  });
}
