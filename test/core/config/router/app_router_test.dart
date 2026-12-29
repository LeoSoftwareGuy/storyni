import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/core/config/router/app_router.dart';
import 'package:traviato/core/config/router/route_constants.dart';
import 'package:traviato/features/analytics/presentation/pages/analytics_consent_page.dart';
import 'package:traviato/features/analytics/presentation/providers/analytics_providers.dart';
import 'package:traviato/features/auth/domain/entities/user_entity.dart';
import 'package:traviato/features/home/domain/entities/profile_stats_entity.dart';
import 'package:traviato/features/home/presentation/providers/profile_stats_provider.dart';
import 'package:traviato/features/subscription/data/film_pass_links.dart';
import 'package:traviato/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:traviato/features/auth/presentation/providers/auth_providers.dart';
import 'package:traviato/features/profile/presentation/providers/profile_providers.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';
import 'package:traviato/features/storyni_director/presentation/pages/meet_director_page.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';
import 'package:traviato/main.dart';

import '../../../features/analytics/fakes/fake_analytics_client.dart';
import '../../../features/auth/fakes/fake_auth_repository.dart';
import '../../../features/profile/fakes/fake_profile_repository.dart';
import '../../../features/storyni_director/fakes/fake_storyni_director_controller.dart';
import '../../../features/trip/fakes/fake_trip_repository.dart';
import '../../../features/home/fakes/fake_profile_stats_repository.dart';
import '../../../features/subscription/fakes/fake_film_access_repository.dart';
import '../../../features/subscription/fakes/fake_film_purchase_repository.dart';
import '../../../features/subscription/fakes/fake_subscription_repository.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'redirects splash -> guest landing -> home as auth state changes',
    (tester) async {
      final repo = FakeAuthRepository();
      addTearDown(repo.dispose);
      final tripRepo = FakeTripRepository()..tripsResult = const Right([]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(repo),
            tripRepositoryProvider.overrideWithValue(tripRepo),
            // Home greets with profiles.username (#266).
            storyniDirectorControllerProvider.overrideWith(
              FakeStoryniDirectorController.new,
            ),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
          ],
          child: const TraviatoApp(),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      repo.emit(null);
      // Not pumpAndSettle: the guest landing screen has looping animations
      // (star specks, floating polaroids, the CTA's pulse glow) that never
      // settle. A couple of bounded pumps is enough for the route
      // transition to finish.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Start capturing your moments'), findsOneWidget);

      const user = UserEntity(
        id: 'u1',
        email: 'ada@example.com',
        username: 'ada',
      );
      repo.emit(user);
      await tester.pumpAndSettle();
      expect(find.text('Hello, ada'), findsOneWidget);
    },
  );

  testWidgets('a new account meets the Storyni Director once, then Home '
      '(#672)', (tester) async {
    final repo = FakeAuthRepository();
    addTearDown(repo.dispose);
    final director = FakeStoryniDirectorController(enabled: null);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
          tripRepositoryProvider.overrideWithValue(
            FakeTripRepository()..tripsResult = const Right([]),
          ),
          storyniDirectorControllerProvider.overrideWith(() => director),
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        ],
        child: const TraviatoApp(),
      ),
    );
    await tester.pump();
    repo.emit(
      const UserEntity(id: 'u1', email: 'ada@example.com', username: 'ada'),
    );
    // Bounded pumps: the screen's animation loops.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(MeetDirectorPage), findsOneWidget);
    expect(find.text('Hello, ada'), findsNothing);

    await tester.tap(find.byKey(const Key('meet-director-not-now')));
    await tester.pumpAndSettle();
    expect(find.byType(MeetDirectorPage), findsNothing);
    expect(find.text('Hello, ada'), findsOneWidget);
    expect(director.answers, [false]);
  });

  testWidgets('the analytics question comes right after the Director, then '
      'Home (#670)', (tester) async {
    final repo = FakeAuthRepository();
    addTearDown(repo.dispose);
    final analytics = FakeAnalyticsClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
          tripRepositoryProvider.overrideWithValue(
            FakeTripRepository()..tripsResult = const Right([]),
          ),
          storyniDirectorControllerProvider.overrideWith(
            () => FakeStoryniDirectorController(enabled: null),
          ),
          analyticsClientProvider.overrideWithValue(analytics),
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        ],
        child: const TraviatoApp(),
      ),
    );
    await tester.pump();
    repo.emit(
      const UserEntity(id: 'u1', email: 'ada@example.com', username: 'ada'),
    );
    // Bounded pumps: the Director's animation loops.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(MeetDirectorPage), findsOneWidget);
    await tester.tap(find.byKey(const Key('meet-director-not-now')));
    await tester.pumpAndSettle();
    expect(find.byType(AnalyticsConsentPage), findsOneWidget);
    expect(find.text('Hello, ada'), findsNothing);
    // Nothing is started or sent before Allow.
    expect(analytics.calls.toSet().difference({'stop'}), isEmpty);
    analytics.calls.clear();

    await tester.tap(find.byKey(const Key('analytics-allow')));
    await tester.pumpAndSettle();
    expect(find.byType(AnalyticsConsentPage), findsNothing);
    expect(find.text('Hello, ada'), findsOneWidget);
    expect(analytics.calls, [
      'start u1 en',
      'app_opened',
      'director_onboarding_shown',
      'director_not_now',
    ]);
  });

  testWidgets('deleting the account from Profile lands on the guest landing '
      'screen, not a blank one (#656)', (tester) async {
    // The router reacts to the sign-out before deleteAccount returns, as on
    // the phone (the photo cache is emptied after signing out).
    final repo = FakeAuthRepository()
      ..delay = const Duration(milliseconds: 500);
    addTearDown(repo.dispose);
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        tripRepositoryProvider.overrideWithValue(
          FakeTripRepository()..tripsResult = const Right([]),
        ),
        storyniDirectorControllerProvider.overrideWith(
          FakeStoryniDirectorController.new,
        ),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        profileStatsRepositoryProvider.overrideWithValue(
          FakeProfileStatsRepository()
            ..statsResult = const Right(
              ProfileStatsEntity(
                memories: 0,
                places: 0,
                countries: 0,
                days: 0,
                stars: 0,
                photos: 0,
                notes: 0,
              ),
            ),
        ),
        subscriptionRepositoryProvider.overrideWithValue(
          FakeSubscriptionRepository(),
        ),
        filmAccessRepositoryProvider.overrideWithValue(
          FakeFilmAccessRepository(),
        ),
        filmPurchaseRepositoryProvider.overrideWithValue(
          FakeFilmPurchaseRepository(),
        ),
        filmPassLinksProvider.overrideWithValue(
          FilmPassLinks(terms: Uri.parse('https://example.com/terms')),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TraviatoApp(),
      ),
    );
    await tester.pump();
    repo.emit(
      const UserEntity(id: 'u1', email: 'ada@example.com', username: 'ada'),
    );
    await tester.pumpAndSettle();

    final GoRouter router = container.read(routerProvider);
    unawaited(router.push(RoutePaths.profile));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-delete-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-account-confirm')));
    // The landing screen loops its animations: bounded pumps.
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Start capturing your moments'), findsOneWidget);
    expect(find.text('Delete your account?'), findsNothing);
  });
}
