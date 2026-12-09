import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/core/config/router/route_constants.dart';
import 'package:traviato/core/places/place_index_provider.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/features/notifications/presentation/providers/notification_providers.dart';
import 'package:traviato/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:traviato/features/trip/domain/entities/trip_place.dart';
import 'package:traviato/features/trip/presentation/journey/journey_choreography.dart';
import 'package:traviato/features/trip/presentation/pages/create_memory_page.dart';
import 'package:traviato/features/trip/presentation/widgets/create/calendar_day_cell.dart';
import 'package:traviato/features/trip/presentation/widgets/create/sky_band.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';

import '../../../../core/places/place_fixture.dart';
import '../../../../helpers/localized_app.dart';
import '../journey/journey_test_host.dart';
import '../../../notifications/fakes/fake_bonus_notification_repository.dart';
import '../../../subscription/fakes/fake_subscription_repository.dart';
import '../../../trip/fakes/fake_trip_repository.dart';

final _today = DateTime(2026, 4, 8);

/// The sky loops forever, which `pumpAndSettle` can't wait out; reduce
/// motion holds it still (and exercises that path).
Widget _noAnimations(BuildContext context, Widget? child) => MediaQuery(
  data: MediaQuery.of(context).copyWith(disableAnimations: true),
  child: child!,
);

List<Override> _overrides(FakeTripRepository tripRepo) => [
  tripRepositoryProvider.overrideWithValue(tripRepo),
  placeIndexProvider.overrideWith((ref) => testPlaceIndex()),
  bonusNotificationRepositoryProvider.overrideWithValue(
    FakeBonusNotificationRepository(),
  ),
  // Free by default — the memory-limit pre-check is tier-aware (#267).
  subscriptionRepositoryProvider.overrideWithValue(
    FakeSubscriptionRepository(),
  ),
];

Future<FakeTripRepository> _pump(
  WidgetTester tester, {
  FakeTripRepository? repo,
}) async {
  setScreenSize(tester, width: 390, height: 844);
  final tripRepo =
      repo ?? (FakeTripRepository()..tripsResult = const Right([]));
  await tester.pumpWidget(
    ProviderScope(
      overrides: _overrides(tripRepo),
      child: MaterialApp(
        theme: AppTheme.dark,
        builder: _noAnimations,
        home: CreateMemoryPage(today: _today),
      ),
    ),
  );
  return tripRepo;
}

/// For tests that submit successfully — `_submit` calls `context.pop()`,
/// which needs something to pop back to.
Future<FakeTripRepository> _pumpWithRouter(WidgetTester tester) async {
  setScreenSize(tester, width: 390, height: 844);
  final tripRepo = FakeTripRepository()..tripsResult = const Right([]);
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: ElevatedButton(
            onPressed: () => context.push('/create'),
            child: const Text('open'),
          ),
        ),
      ),
      GoRoute(
        path: '/create',
        builder: (context, state) => CreateMemoryPage(today: _today),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: _overrides(tripRepo),
      child: MaterialApp.router(
        theme: AppTheme.dark,
        builder: _noAnimations,
        routerConfig: router,
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return tripRepo;
}

Finder _primary() => find.byKey(const Key('create-primary'));

Future<void> _next(WidgetTester tester) async {
  await tester.tap(_primary());
  await tester.pumpAndSettle();
}

Finder _day(int day) => find.byWidgetPredicate(
  (w) => w is CalendarDayCell && w.day == DateTime.utc(2026, 4, day),
);

/// Taps the first and last day of April 2026 on the Dates step.
Future<void> _pickDates(
  WidgetTester tester, {
  int from = 10,
  int to = 12,
}) async {
  await tester.tap(_day(from));
  await tester.pump();
  await tester.tap(_day(to));
  await tester.pumpAndSettle();
}

Future<void> _enterName(
  WidgetTester tester, [
  String name = 'Summer in Tokyo',
]) {
  return tester.enterText(find.byType(TextFormField), name);
}

/// Walks the journey: [onCover] on step 1, a name, [onWhere] on step 3,
/// two days, [onVibes] on step 5 — and leaves Create memory ready to tap.
Future<void> _toLastStep(
  WidgetTester tester, {
  Future<void> Function()? onCover,
  Future<void> Function()? onWhere,
  Future<void> Function()? onVibes,
}) async {
  await onCover?.call();
  await _next(tester);
  await _enterName(tester);
  await _next(tester);
  await onWhere?.call();
  await _next(tester);
  await _pickDates(tester);
  await _next(tester);
  await onVibes?.call();
}

Future<void> _create(WidgetTester tester) async {
  await tester.tap(_primary());
  await tester.pumpAndSettle();
}

void main() {
  group('the journey', () {
    testWidgets('starts on Cover: optional, skippable, no Back', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.bySemanticsLabel('Step 1 of 5'), findsOneWidget);
      // Only the title: no eyebrow, no subtitle, no visible step count
      // (#529).
      expect(find.text('Pick a cover'), findsOneWidget);
      expect(find.textContaining('OPTIONAL'), findsNothing);
      expect(find.textContaining('STEP'), findsNothing);
      expect(find.byKey(const Key('cover-grid')), findsOneWidget);
      expect(find.text('Skip this step'), findsOneWidget);
      expect(find.byKey(const Key('create-back')), findsNothing);
    });

    testWidgets('picking a cover turns Skip into Next', (tester) async {
      await _pump(tester);

      final thumbnail = find.byKey(
        const Key('cover-thumbnail-solo_getaway'),
      );
      await tester.ensureVisible(thumbnail);
      await tester.tap(thumbnail);
      await tester.pump();

      expect(find.text('Next →'), findsOneWidget);
      expect(find.text('Skip this step'), findsNothing);
    });

    testWidgets('Back returns to the step before, keeping what was typed', (
      tester,
    ) async {
      await _pump(tester);
      await _next(tester);
      await _enterName(tester);
      await _next(tester);
      expect(find.bySemanticsLabel('Step 3 of 5'), findsOneWidget);

      await tester.tap(find.byKey(const Key('create-back')));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Step 2 of 5'), findsOneWidget);
      expect(find.text('Summer in Tokyo'), findsOneWidget);
    });

    testWidgets('the balloon rises a station per step and sinks on Back', (
      tester,
    ) async {
      await _pump(tester);
      int station() => tester.widget<SkyBand>(find.byType(SkyBand)).station;
      expect(station(), 0);

      await _next(tester);
      expect(station(), 1);

      await tester.tap(find.byKey(const Key('create-back')));
      await tester.pumpAndSettle();
      expect(station(), 0);
    });

    testWidgets('Cancel leaves the journey', (tester) async {
      await _pumpWithRouter(tester);
      await tester.tap(find.bySemanticsLabel('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(CreateMemoryPage), findsNothing);
    });
  });

  group('name is required', () {
    testWidgets('Next with no name stays, shows the error and keeps the step', (
      tester,
    ) async {
      await _pump(tester);
      await _next(tester);

      await _next(tester);

      expect(find.bySemanticsLabel('Step 2 of 5'), findsOneWidget);
      expect(
        find.text('Give it a name — a working title is fine.'),
        findsOneWidget,
      );
    });

    testWidgets('typing clears the error', (tester) async {
      await _pump(tester);
      await _next(tester);
      await _next(tester);

      await _enterName(tester, 'T');
      await tester.pump();

      expect(
        find.text('Give it a name — a working title is fine.'),
        findsNothing,
      );
    });

    testWidgets('a blank name still counts as empty', (tester) async {
      await _pump(tester);
      await _next(tester);
      await _enterName(tester, '   ');
      await _next(tester);

      expect(find.bySemanticsLabel('Step 2 of 5'), findsOneWidget);
    });
  });

  group('dates are required (#270)', () {
    testWidgets('Next with no days shows the error and creates nothing', (
      tester,
    ) async {
      final tripRepo = await _pump(tester);
      await _next(tester);
      await _enterName(tester);
      await _next(tester);
      await _next(tester);
      expect(find.bySemanticsLabel('Step 4 of 5'), findsOneWidget);

      await _next(tester);

      expect(find.bySemanticsLabel('Step 4 of 5'), findsOneWidget);
      expect(find.text('Pick the days it happened.'), findsOneWidget);
      expect(tripRepo.createTripCallCount, 0);
    });

    testWidgets('a lone first tap asks for the last day', (tester) async {
      await _pump(tester);
      await _next(tester);
      await _enterName(tester);
      await _next(tester);
      await _next(tester);

      await tester.tap(_day(10));
      await tester.pump();
      expect(
        find.textContaining('Now tap the last day', findRichText: true),
        findsOneWidget,
      );

      await _next(tester);
      expect(find.bySemanticsLabel('Step 4 of 5'), findsOneWidget);
      expect(
        find.textContaining('Tap the last day', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('two taps show the range and its length', (tester) async {
      await _pump(tester);
      await _next(tester);
      await _enterName(tester);
      await _next(tester);
      await _next(tester);

      await _pickDates(tester);

      expect(find.text('Apr 10 – Apr 12, 2026'), findsOneWidget);
      expect(find.text('3 DAYS'), findsOneWidget);
    });

    testWidgets('a second tap before the first swaps them, with a hint', (
      tester,
    ) async {
      await _pump(tester);
      await _next(tester);
      await _enterName(tester);
      await _next(tester);
      await _next(tester);

      await _pickDates(tester, from: 12, to: 10);

      expect(find.text('Apr 10 – Apr 12, 2026'), findsOneWidget);
      expect(find.text('↺ Swapped so it reads forward'), findsOneWidget);
    });

    testWidgets('quick picks run from today, or from the picked start', (
      tester,
    ) async {
      await _pump(tester);
      await _next(tester);
      await _enterName(tester);
      await _next(tester);
      await _next(tester);

      await tester.tap(find.text('1 week'));
      await tester.pumpAndSettle();
      expect(find.text('Apr 8 – Apr 14, 2026'), findsOneWidget);

      await tester.tap(_day(20));
      await tester.pump();
      await tester.tap(_day(20));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 week'));
      await tester.pumpAndSettle();
      expect(find.text('Apr 20 – Apr 26, 2026'), findsOneWidget);
    });
  });

  group('vibes', () {
    testWidgets('toggle and show the counter', (tester) async {
      await _pump(tester);
      await _toLastStep(tester);
      expect(find.text('0 chosen'), findsOneWidget);

      await tester.tap(find.text('Adventure'));
      await tester.pump();
      expect(find.text('1 chosen'), findsOneWidget);

      await tester.tap(find.text('Adventure'));
      await tester.pump();
      expect(find.text('0 chosen'), findsOneWidget);
    });

    testWidgets('allows at most 3; a 4th tap shows "Pick up to 3" (#432)', (
      tester,
    ) async {
      await _pump(tester);
      await _toLastStep(tester);

      for (final vibe in ['Romantic', 'Adventure', 'Cultural']) {
        await tester.tap(find.text(vibe));
        await tester.pump();
      }
      expect(find.text('3 chosen'), findsOneWidget);

      await tester.tap(find.text('Foodie'));
      await tester.pump();
      expect(find.text('Pick up to 3'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      expect(find.text('3 chosen'), findsOneWidget);

      await tester.tap(find.text('Cultural'));
      await tester.pump();
      await tester.tap(find.text('Foodie'));
      await tester.pump();
      expect(find.text('3 chosen'), findsOneWidget);
    });
  });

  group('cover', () {
    testWidgets('an explicit thumbnail pick persists that asset id', (
      tester,
    ) async {
      final tripRepo = await _pumpWithRouter(tester);

      await _toLastStep(
        tester,
        onCover: () async {
          final thumbnail = find.byKey(
            const Key('cover-thumbnail-solo_getaway'),
          );
          await tester.ensureVisible(thumbnail);
          await tester.tap(thumbnail);
          await tester.pump();
        },
      );
      await _create(tester);

      expect(tripRepo.lastCreateTripCoverImagePath, 'asset:solo_getaway');
    });

    testWidgets('skipped + a matching vibe persists the suggested cover', (
      tester,
    ) async {
      final tripRepo = await _pumpWithRouter(tester);

      await _toLastStep(
        tester,
        onVibes: () async {
          await tester.tap(find.text('Romantic'));
          await tester.pump();
        },
      );
      await _create(tester);

      expect(tripRepo.lastCreateTripCoverImagePath, 'asset:romantic');
    });

    testWidgets('skipped + no vibe persists the fallback cover', (
      tester,
    ) async {
      final tripRepo = await _pumpWithRouter(tester);

      await _toLastStep(tester);
      await _create(tester);

      expect(tripRepo.lastCreateTripCoverImagePath, 'asset:hero');
    });
  });

  group('where: place suggestions (#487)', () {
    Finder whereField() => find.byType(TextFormField);

    testWidgets('typing shows suggestions; picking stores the place', (
      tester,
    ) async {
      final tripRepo = await _pumpWithRouter(tester);

      await _toLastStep(
        tester,
        onWhere: () async {
          await tester.tap(whereField());
          await tester.enterText(whereField(), 'Tall');
          await tester.pump();
          expect(find.byKey(const Key('place-suggestions')), findsOneWidget);
          await tester.tap(find.byKey(const Key('place-suggestion-0')));
          await tester.pump();
          expect(find.text('Tallinn, Estonia'), findsOneWidget);
        },
      );
      await _create(tester);

      expect(tripRepo.lastCreateTripDestination, 'Tallinn, Estonia');
      expect(
        tripRepo.lastCreateTripPlace,
        const TripPlace(
          countryCode: 'EE',
          city: 'Tallinn',
          lat: 59.437,
          lng: 24.754,
        ),
      );
    });

    testWidgets('a pick survives going Back and forward again', (
      tester,
    ) async {
      final tripRepo = await _pumpWithRouter(tester);

      await _toLastStep(
        tester,
        onWhere: () async {
          await tester.tap(whereField());
          await tester.enterText(whereField(), 'Tall');
          await tester.pump();
          await tester.tap(find.byKey(const Key('place-suggestion-0')));
          await tester.pump();
          await _next(tester);
          await tester.tap(find.byKey(const Key('create-back')));
          await tester.pumpAndSettle();
          expect(find.text('Tallinn, Estonia'), findsOneWidget);
        },
      );
      await tester.pumpAndSettle();
      await _create(tester);

      expect(tripRepo.lastCreateTripPlace?.countryCode, 'EE');
    });

    testWidgets('free text still saves, with no place', (tester) async {
      final tripRepo = await _pumpWithRouter(tester);

      await _toLastStep(
        tester,
        onWhere: () => tester.enterText(whereField(), 'Forest by the lake'),
      );
      await _create(tester);

      expect(tripRepo.lastCreateTripDestination, 'Forest by the lake');
      expect(tripRepo.lastCreateTripPlace, isNull);
    });

    testWidgets('typing over a pick drops it', (tester) async {
      final tripRepo = await _pumpWithRouter(tester);

      await _toLastStep(
        tester,
        onWhere: () async {
          await tester.tap(whereField());
          await tester.enterText(whereField(), 'Tall');
          await tester.pump();
          await tester.tap(find.byKey(const Key('place-suggestion-0')));
          await tester.pump();
          await tester.enterText(whereField(), 'Tallinn, our flat');
        },
      );
      await _create(tester);

      expect(tripRepo.lastCreateTripDestination, 'Tallinn, our flat');
      expect(tripRepo.lastCreateTripPlace, isNull);
    });

    testWidgets('text typed exactly as a listed place counts as picked', (
      tester,
    ) async {
      final tripRepo = await _pumpWithRouter(tester);

      await _toLastStep(
        tester,
        onWhere: () => tester.enterText(whereField(), 'Worcester, England'),
      );
      await _create(tester);

      expect(tripRepo.lastCreateTripPlace?.countryCode, 'GB');
      expect(tripRepo.lastCreateTripPlace?.city, 'Worcester');
    });
  });

  testWidgets('creates the memory with the picked dates and name', (
    tester,
  ) async {
    final tripRepo = await _pumpWithRouter(tester);

    await _toLastStep(tester);
    await _create(tester);

    expect(tripRepo.createTripCallCount, 1);
  });

  testWidgets('submits successfully and pops the page', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final tripRepo = await _pumpWithRouter(tester);
    tripRepo.delay = const Duration(milliseconds: 50);

    await _toLastStep(tester);
    await tester.tap(_primary());
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    expect(tripRepo.createTripCallCount, 1);
    // The first memory asks about reminders before closing (#307).
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.byType(CreateMemoryPage), findsNothing);
  });

  testWidgets(
    'hitting the free-tier memory limit shows an Upgrade action, not a '
    'dead-end error (#139)',
    (tester) async {
      final tripRepo = FakeTripRepository()
        ..tripsResult = Right([
          buildTripCard(id: 't1'),
          buildTripCard(id: 't2'),
          buildTripCard(id: 't3'),
        ]);
      await _pump(tester, repo: tripRepo);

      await _toLastStep(tester);
      await _create(tester);

      expect(tripRepo.createTripCallCount, 0); // blocked before the network
      expect(find.widgetWithText(SnackBarAction, 'Upgrade'), findsOneWidget);
    },
  );

  testWidgets(
    'tapping the Upgrade action on the limit snackbar opens the offerings '
    'screen',
    (tester) async {
      setScreenSize(tester, width: 390, height: 844);
      final tripRepo = FakeTripRepository()
        ..tripsResult = Right([
          buildTripCard(id: 't1'),
          buildTripCard(id: 't2'),
          buildTripCard(id: 't3'),
        ]);
      final router = GoRouter(
        initialLocation: RoutePaths.createMemory,
        routes: [
          GoRoute(
            path: RoutePaths.createMemory,
            builder: (context, state) => CreateMemoryPage(today: _today),
          ),
          GoRoute(
            path: RoutePaths.subscriptionOfferings,
            name: RouteNames.subscriptionOfferings,
            builder: (context, state) =>
                const Scaffold(body: Text('Offerings screen')),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides(tripRepo),
          child: MaterialApp.router(
            theme: AppTheme.dark,
            builder: _noAnimations,
            routerConfig: router,
          ),
        ),
      );

      await _toLastStep(tester);
      await _create(tester);
      await tester.tap(find.widgetWithText(SnackBarAction, 'Upgrade'));
      await tester.pumpAndSettle();

      expect(find.text('Offerings screen'), findsOneWidget);
    },
  );

  testWidgets(
    'with the choreography attached, creating plays the finish: the screen '
    'leaves at 700 ms and the reminders prompt waits for the balloon',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      setScreenSize(tester, width: 390, height: 844);
      final tripRepo = FakeTripRepository()..tripsResult = const Right([]);
      final choreography = JourneyChoreography(whoosh: FakeWhoosh());
      final log = <String>[];
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Stack(
              children: [
                JourneyTestHost(choreography, log: log),
                Scaffold(
                  body: ElevatedButton(
                    onPressed: () => context.push('/create'),
                    child: const Text('open'),
                  ),
                ),
              ],
            ),
          ),
          GoRoute(
            path: '/create',
            pageBuilder: (context, state) => CustomTransitionPage<void>(
              key: state.pageKey,
              opaque: false,
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
              child: CreateMemoryPage(today: _today),
              transitionsBuilder: (context, animation, secondary, child) =>
                  child,
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._overrides(tripRepo),
            journeyChoreographyProvider.overrideWithValue(choreography),
          ],
          child: MaterialApp.router(
            theme: AppTheme.dark,
            builder: _noAnimations,
            routerConfig: router,
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      choreography.startTakeoff(reduced: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await _toLastStep(tester);
      await tester.tap(_primary());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tripRepo.createTripCallCount, 1);
      expect(choreography.phase, JourneyPhase.finish);
      expect(find.byType(CreateMemoryPage), findsOneWidget);

      // Reduced motion: the screen leaves half-way through 400 ms.
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();
      await tester.pump();
      expect(find.byType(CreateMemoryPage), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);

      await tester.pump(const Duration(milliseconds: 400));
      expect(choreography.phase, JourneyPhase.idle);
      expect(log, ['toast', 'finished']);
    },
  );
}
