import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:traviato/core/config/router/route_constants.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/features/auth/presentation/providers/auth_providers.dart';
import 'package:traviato/features/home/domain/entities/profile_stats_entity.dart';
import 'package:traviato/features/home/presentation/providers/profile_stats_provider.dart';
import 'package:traviato/features/profile/domain/entities/achievement_entity.dart';
import 'package:traviato/features/profile/presentation/pages/profile_page.dart';
import 'package:traviato/features/profile/presentation/providers/profile_providers.dart';
import 'package:traviato/features/subscription/data/film_pass_links.dart';
import 'package:traviato/features/subscription/domain/entities/film_option_entity.dart';
import 'package:traviato/features/subscription/data/models/film_plan_model.dart';
import 'package:traviato/features/subscription/domain/entities/film_plan_entity.dart';
import 'package:traviato/features/subscription/domain/entities/film_purchase_result.dart';
import 'package:traviato/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:traviato/features/subscription/presentation/widgets/plan_card.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../../../helpers/glass_top_bar.dart';
import '../../../auth/fakes/fake_auth_repository.dart';
import '../../../home/fakes/fake_profile_stats_repository.dart';
import '../../../subscription/fakes/fake_film_access_repository.dart';
import '../../../subscription/fakes/fake_film_purchase_repository.dart';
import '../../../subscription/fakes/fake_subscription_repository.dart';
import '../../../storyni_director/fakes/fake_storyni_director_controller.dart';
import '../../../trip/fakes/fake_trip_repository.dart';
import '../../fakes/fake_profile_repository.dart';
import '../../fakes/fake_url_launcher_platform.dart';
import '../../../../helpers/localized_app.dart';

const _stats = ProfileStatsEntity(
  memories: 4,
  places: 6,
  countries: 3,
  days: 12,
  stars: 40,
  photos: 8,
  notes: 5,
);

Future<void> _pump(
  WidgetTester tester, {
  required FakeProfileRepository profileRepo,
  FakeAuthRepository? authRepo,
  FakeProfileStatsRepository? statsRepo,
  FakeSubscriptionRepository? subscriptionRepo,
  FakeFilmAccessRepository? filmAccessRepo,
  FakeFilmPurchaseRepository? filmPurchaseRepo,
  FakeTripRepository? tripRepo,
  Locale locale = const Locale('en'),
  Size size = const Size(800, 2400),
}) async {
  final resolvedAuthRepo = authRepo ?? FakeAuthRepository();
  addTearDown(resolvedAuthRepo.dispose);
  // The subscription section adds enough content that the page's ListView
  // no longer fits the default 800x600 test surface — tall enough that
  // everything (Achievements grid, Log out, Restore purchases) builds and
  // is hittable without a scroll-to-visible step in every test.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        storyniDirectorControllerProvider.overrideWith(
          FakeStoryniDirectorController.new,
        ),
        profileRepositoryProvider.overrideWithValue(profileRepo),
        authRepositoryProvider.overrideWithValue(resolvedAuthRepo),
        profileStatsRepositoryProvider.overrideWithValue(
          statsRepo ??
              (FakeProfileStatsRepository()..statsResult = const Right(_stats)),
        ),
        subscriptionRepositoryProvider.overrideWithValue(
          subscriptionRepo ?? FakeSubscriptionRepository(),
        ),
        tripRepositoryProvider.overrideWithValue(
          tripRepo ?? FakeTripRepository(),
        ),
        filmAccessRepositoryProvider.overrideWithValue(
          filmAccessRepo ?? FakeFilmAccessRepository(),
        ),
        filmPurchaseRepositoryProvider.overrideWithValue(
          filmPurchaseRepo ?? FakeFilmPurchaseRepository(),
        ),
        filmPassLinksProvider.overrideWithValue(
          FilmPassLinks(terms: Uri.parse('https://example.com/terms')),
        ),
      ],
      child: localizedApp(locale: locale, home: const ProfilePage()),
    ),
  );
  await tester.pumpAndSettle();
}

/// Navigation tests (Upgrade to Pro, back) need a real router — every other
/// test uses the plain `MaterialApp(home:)` harness. With [pushedFromHome],
/// Profile is pushed on top of Home, as Home's avatar tap does; otherwise
/// Profile is the router's root.
Future<void> _pumpWithRouter(
  WidgetTester tester, {
  required FakeProfileRepository profileRepo,
  bool pushedFromHome = false,
}) async {
  final authRepo = FakeAuthRepository();
  addTearDown(authRepo.dispose);
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    initialLocation: pushedFromHome ? RoutePaths.home : RoutePaths.profile,
    routes: [
      GoRoute(
        path: RoutePaths.home,
        name: RouteNames.home,
        builder: (context, state) => const Scaffold(body: Text('Home screen')),
      ),
      GoRoute(
        path: RoutePaths.profile,
        name: RouteNames.profile,
        builder: (context, state) => const ProfilePage(),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        storyniDirectorControllerProvider.overrideWith(
          FakeStoryniDirectorController.new,
        ),
        profileRepositoryProvider.overrideWithValue(profileRepo),
        authRepositoryProvider.overrideWithValue(authRepo),
        profileStatsRepositoryProvider.overrideWithValue(
          FakeProfileStatsRepository()..statsResult = const Right(_stats),
        ),
        subscriptionRepositoryProvider.overrideWithValue(
          FakeSubscriptionRepository(),
        ),
        tripRepositoryProvider.overrideWithValue(FakeTripRepository()),
        filmAccessRepositoryProvider.overrideWithValue(
          FakeFilmAccessRepository(),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  if (pushedFromHome) {
    unawaited(router.pushNamed(RouteNames.profile));
    await tester.pumpAndSettle();
  }
}

/// The plan card's ticket glyphs of one kind ("pass-left" / "pass-used").
Finder _tickets(String kind) => find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('$kind-'),
);

void main() {
  testWidgets(
    'renders an earned badge filled and a locked badge with progress',
    (
      tester,
    ) async {
      final profileRepo = FakeProfileRepository()
        ..achievementsResult = Right([
          buildAchievement(
            id: 1,
            code: 'first_adventure',
            title: 'First Adventure',
            earnedAt: DateTime(2026, 1, 1),
          ),
          buildAchievement(
            id: 2,
            code: 'century',
            title: 'Century',
            metric: AchievementMetric.daysLogged,
            target: 100,
            currentValue: 12,
          ),
        ]);

      await _pump(tester, profileRepo: profileRepo);

      expect(find.text('First Adventure'), findsOneWidget);
      // Known codes show the app's own (translatable) title, not the DB
      // row's — `century` is "100 Days Deep" (#243).
      expect(find.text('100 Days Deep'), findsOneWidget);
      expect(find.text('12 OF 100 DAYS'), findsOneWidget);
      expect(find.text('1/2 earned'), findsOneWidget);
    },
  );

  testWidgets('shows the stats row from profile_stats_view', (tester) async {
    await _pump(tester, profileRepo: FakeProfileRepository());

    expect(find.text('4'), findsOneWidget); // memories
    expect(find.text('3'), findsOneWidget); // countries
    expect(find.text('12'), findsOneWidget); // days
    expect(find.text('40'), findsOneWidget); // stars
  });

  testWidgets('tapping Edit opens the edit sheet with the current username', (
    tester,
  ) async {
    final profileRepo = FakeProfileRepository()
      ..profileResult = Right(buildProfile(username: 'ada'));
    await _pump(tester, profileRepo: profileRepo);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit your profile'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'ada'), findsOneWidget);
  });

  testWidgets('Edit sits on the PROFILE eyebrow line; no Joined line (#574)', (
    tester,
  ) async {
    final profileRepo = FakeProfileRepository()
      ..profileResult = Right(buildProfile(username: 'ada'));
    await _pump(tester, profileRepo: profileRepo);

    final edit = tester.getCenter(find.byKey(const Key('profile-edit-button')));
    final eyebrow = tester.getCenter(find.text('PROFILE'));
    expect(edit.dy, closeTo(eyebrow.dy, 0.5));
    expect(find.textContaining('JOINED'), findsNothing);
    expect(find.textContaining('Joined'), findsNothing);
  });

  group('bio keyboard (#574)', () {
    const keyboard = 300.0;

    Future<void> openSheetWithKeyboard(
      WidgetTester tester,
      FakeProfileRepository repo,
    ) async {
      // An iPhone SE-sized screen, where the keyboard covers the most.
      await _pump(tester, profileRepo: repo, size: const Size(375, 667));
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      // As on a phone: focus the field, then the keyboard rises.
      await tester.tap(find.byType(TextFormField).last);
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
    }

    FakeProfileRepository repoWithBio() =>
        FakeProfileRepository()
          ..profileResult = Right(buildProfile(username: 'ada', bio: 'Hello'));

    testWidgets('the field stays above the keyboard', (tester) async {
      await openSheetWithKeyboard(tester, repoWithBio());

      final bio = tester.getRect(find.byType(TextFormField).last);
      expect(bio.bottom, lessThanOrEqualTo(667 - keyboard));
      expect(bio.top, greaterThanOrEqualTo(0));
    });

    testWidgets('Done on the keyboard closes it', (tester) async {
      await openSheetWithKeyboard(tester, repoWithBio());
      expect(FocusManager.instance.primaryFocus?.hasFocus, isTrue);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.byType(EditableText), findsWidgets);
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).last)
            .focusNode
            .hasFocus,
        isFalse,
      );
    });

    testWidgets('a tap outside the field closes it', (tester) async {
      await openSheetWithKeyboard(tester, repoWithBio());

      // The sheet's empty margin, inside what the keyboard leaves visible.
      await tester.tapAt(const Offset(8, 200));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).last)
            .focusNode
            .hasFocus,
        isFalse,
      );
    });

    testWidgets('Save closes it and saves the bio', (tester) async {
      final repo = repoWithBio();
      await openSheetWithKeyboard(tester, repo);

      await tester.enterText(find.byType(TextFormField).last, 'New bio');
      await tester.tap(find.widgetWithText(TextButton, 'Save').last);
      await tester.pumpAndSettle();

      expect(repo.lastUpdateArgs?['bio'], 'New bio');
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).last)
            .focusNode
            .hasFocus,
        isFalse,
      );
    });
  });

  testWidgets('tapping the avatar opens the photo picker directly (#286)', (
    tester,
  ) async {
    final profileRepo = FakeProfileRepository()
      ..profileResult = Right(buildProfile(username: 'ada'));
    await _pump(tester, profileRepo: profileRepo);

    expect(
      find.bySemanticsLabel(RegExp('^Update your photo')),
      findsWidgets,
      reason: 'the avatar announces itself as a button to screen readers',
    );
    await tester.tap(find.byKey(const Key('avatar-upload-tile')));
    await tester.pumpAndSettle();

    expect(find.text('Update your photo'), findsOneWidget);
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('Choose from gallery'), findsOneWidget);
    // Straight to the picker — not via the edit sheet.
    expect(find.text('Edit your profile'), findsNothing);
  });

  testWidgets('saving the username in the edit sheet calls updateProfile', (
    tester,
  ) async {
    final profileRepo = FakeProfileRepository()
      ..profileResult = Right(buildProfile(username: 'ada'));
    await _pump(tester, profileRepo: profileRepo);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'ada'), 'nadia');
    await tester.tap(find.widgetWithText(TextButton, 'Save').first);
    await tester.pumpAndSettle();

    expect(profileRepo.lastUpdateArgs?['username'], 'nadia');
  });

  testWidgets('tapping Log out calls repository.logout()', (tester) async {
    final authRepo = FakeAuthRepository();
    await _pump(
      tester,
      profileRepo: FakeProfileRepository(),
      authRepo: authRepo,
    );

    await tester.tap(find.widgetWithText(OutlinedButton, 'Log out'));
    await tester.pumpAndSettle();

    expect(authRepo.logoutCalled, isTrue);
  });

  testWidgets('shows a spinner while the logout mutation is pending', (
    tester,
  ) async {
    final authRepo = FakeAuthRepository()
      ..delay = const Duration(milliseconds: 200);
    await _pump(
      tester,
      profileRepo: FakeProfileRepository(),
      authRepo: authRepo,
    );

    await tester.tap(find.widgetWithText(OutlinedButton, 'Log out'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Log out'), findsNothing);

    await tester.pumpAndSettle();
  });

  testWidgets('shows an error snackbar when logout fails', (tester) async {
    final authRepo = FakeAuthRepository()
      ..logoutResult = const Left(UnknownFailure(message: 'boom'));
    await _pump(
      tester,
      profileRepo: FakeProfileRepository(),
      authRepo: authRepo,
    );

    await tester.tap(find.widgetWithText(OutlinedButton, 'Log out'));
    await tester.pumpAndSettle();

    expect(find.text('boom'), findsOneWidget);
  });

  group('Delete account (#656)', () {
    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('profile-delete-account')));
      await tester.pumpAndSettle();
    }

    testWidgets('the sheet says what goes, the passes and Pro; Cancel deletes '
        'nothing', (tester) async {
      final authRepo = FakeAuthRepository();
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        authRepo: authRepo,
      );
      expect(find.text('Delete account'), findsOneWidget);
      await openSheet(tester);

      expect(find.text('Delete your account?'), findsOneWidget);
      expect(find.text('Unused Film passes are lost.'), findsOneWidget);
      expect(find.textContaining('Pro is billed by Apple'), findsOneWidget);
      expect(find.text('Delete forever'), findsOneWidget);

      await tester.tap(find.byKey(const Key('delete-account-cancel')));
      await tester.pumpAndSettle();
      expect(find.text('Delete your account?'), findsNothing);
      expect(authRepo.deleteAccountCallCount, 0);
    });

    testWidgets('Manage subscription opens the App Store', (tester) async {
      final fakePlatform = FakeUrlLauncherPlatform();
      final previousPlatform = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = fakePlatform;
      addTearDown(() => UrlLauncherPlatform.instance = previousPlatform);
      await _pump(tester, profileRepo: FakeProfileRepository());
      await openSheet(tester);

      await tester.tap(find.byKey(const Key('delete-account-manage')));
      await tester.pumpAndSettle();
      expect(
        fakePlatform.lastLaunchedUrl,
        'https://apps.apple.com/account/subscriptions',
      );
    });

    testWidgets('Delete forever: busy and not closable, then the sheet goes', (
      tester,
    ) async {
      final gate = Completer<void>();
      final authRepo = FakeAuthRepository()..deleteAccountGate = gate;
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        authRepo: authRepo,
      );
      await openSheet(tester);

      await tester.tap(find.byKey(const Key('delete-account-confirm')));
      await tester.pump();
      expect(find.text('Deleting…'), findsOneWidget);
      expect(authRepo.deleteAccountCallCount, 1);

      // Neither a tap outside nor back closes it while deleting.
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      expect(find.text('Delete your account?'), findsOneWidget);
      final cancel = tester.widget<OutlinedButton>(
        find.byKey(const Key('delete-account-cancel')),
      );
      expect(cancel.onPressed, isNull);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Delete your account?'), findsNothing);
    });

    testWidgets('a failure shows a line and Delete forever tries again', (
      tester,
    ) async {
      final authRepo = FakeAuthRepository()
        ..deleteAccountResult = const Left(
          ServerFailure(message: 'step storage_remove'),
        );
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        authRepo: authRepo,
      );
      await openSheet(tester);

      await tester.tap(find.byKey(const Key('delete-account-confirm')));
      await tester.pumpAndSettle();
      expect(
        find.text("Couldn't finish deleting your account. Try again."),
        findsOneWidget,
      );
      expect(find.textContaining('storage_remove'), findsNothing);

      authRepo.deleteAccountResult = null;
      await tester.tap(find.byKey(const Key('delete-account-confirm')));
      await tester.pumpAndSettle();
      expect(authRepo.deleteAccountCallCount, 2);
      expect(find.text('Delete your account?'), findsNothing);
    });

    testWidgets('offline says so', (tester) async {
      final authRepo = FakeAuthRepository()
        ..deleteAccountResult = const Left(NetworkFailure());
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        authRepo: authRepo,
      );
      await openSheet(tester);
      await tester.tap(find.byKey(const Key('delete-account-confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('delete-account-error')), findsOneWidget);
      expect(
        find.text("Couldn't finish deleting your account. Try again."),
        findsNothing,
      );
    });

    testWidgets('an Apple user who closes the Apple sheet stays, nothing '
        'shown', (tester) async {
      final authRepo = FakeAuthRepository()
        ..deleteAccountResult = const Right(false);
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        authRepo: authRepo,
      );
      await openSheet(tester);
      await tester.tap(find.byKey(const Key('delete-account-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Delete your account?'), findsOneWidget);
      expect(find.text('Delete forever'), findsOneWidget);
      expect(find.byKey(const Key('delete-account-error')), findsNothing);
    });

    testWidgets('Russian', (tester) async {
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        locale: const Locale('ru'),
      );
      expect(find.text('Удалить аккаунт'), findsOneWidget);
      await openSheet(tester);
      expect(find.text('Удалить навсегда'), findsOneWidget);
      expect(find.text('Неиспользованные пропуски сгорят.'), findsOneWidget);
    });
  });

  group('back navigation (#176)', () {
    testWidgets('renders a back button with the PROFILE eyebrow', (
      tester,
    ) async {
      await _pump(tester, profileRepo: FakeProfileRepository());

      expect(find.byKey(const Key('profile-back-button')), findsOneWidget);
      expectBackInPlace(tester);
      expect(find.text('PROFILE'), findsOneWidget);
    });

    testWidgets('back button is still there when the profile fails to load', (
      tester,
    ) async {
      await _pump(
        tester,
        profileRepo: FakeProfileRepository()
          ..profileResult = const Left(UnknownFailure(message: 'boom')),
      );

      expect(find.byKey(const Key('profile-back-button')), findsOneWidget);
    });

    testWidgets('tapping back pops to Home when opened from Home', (
      tester,
    ) async {
      await _pumpWithRouter(
        tester,
        profileRepo: FakeProfileRepository(),
        pushedFromHome: true,
      );
      expect(find.text('PROFILE'), findsOneWidget);

      await tester.tap(find.byKey(const Key('profile-back-button')));
      await tester.pumpAndSettle();

      expect(find.text('Home screen'), findsOneWidget);
      expect(find.text('PROFILE'), findsNothing);
    });

    testWidgets('tapping back goes to Home when Profile is the root', (
      tester,
    ) async {
      await _pumpWithRouter(tester, profileRepo: FakeProfileRepository());

      await tester.tap(find.byKey(const Key('profile-back-button')));
      await tester.pumpAndSettle();

      expect(find.text('Home screen'), findsOneWidget);
    });
  });

  group('Your plan (#600, FILM_PASSES.md §7)', () {
    Future<void> pumpPlan(
      WidgetTester tester,
      FilmPlanEntity plan, {
      FakeFilmPurchaseRepository? purchases,
    }) => _pump(
      tester,
      profileRepo: FakeProfileRepository(),
      filmAccessRepo: FakeFilmAccessRepository()..planResult = Right(plan),
      filmPurchaseRepo: purchases,
    );

    testWidgets('replaces the old Subscription section and Pro pill', (
      tester,
    ) async {
      await pumpPlan(tester, const FilmPlanEntity());
      expect(find.text('YOUR PLAN'), findsOneWidget);
      expect(find.text('SUBSCRIPTION'), findsNothing);
      expect(find.text('Upgrade to Pro'), findsNothing);
      expect(find.text('FREE PLAN'), findsNothing);
      expect(find.text('Restore purchases'), findsOneWidget);
    });

    testWidgets('first film unused: "Your first film is on us", no action', (
      tester,
    ) async {
      await pumpPlan(tester, const FilmPlanEntity());
      expect(find.byKey(const Key('plan-card-first')), findsOneWidget);
      expect(find.text('Your first film is on us'), findsOneWidget);
      expect(find.text('See options'), findsNothing);
    });

    testWidgets('free: See options opens the sheet from Profile', (
      tester,
    ) async {
      await pumpPlan(tester, const FilmPlanEntity(firstFilmUsed: true));
      expect(find.text('Unlock films with a Film pass or Pro'), findsOneWidget);
      await tester.tap(find.text('See options'));
      await tester.pumpAndSettle();
      expect(find.text('Unlock your films'), findsOneWidget);
    });

    testWidgets('passes: the count, tickets and Buy more', (tester) async {
      await pumpPlan(
        tester,
        const FilmPlanEntity(passes: 2, firstFilmUsed: true),
      );
      expect(find.text('2 Film passes'), findsOneWidget);
      // max(3, passes) tickets: 2 left, 1 used.
      expect(_tickets('pass-left'), findsNWidgets(2));
      expect(_tickets('pass-used'), findsOneWidget);
      expect(find.text('Buy more'), findsOneWidget);
    });

    testWidgets('more than 6 passes: the title alone', (tester) async {
      await pumpPlan(
        tester,
        const FilmPlanEntity(passes: 7, firstFilmUsed: true),
      );
      expect(find.text('7 Film passes'), findsOneWidget);
      expect(_tickets('pass-left'), findsNothing);
    });

    testWidgets('Pro: renews on its date; Manage opens the App Store', (
      tester,
    ) async {
      final fakePlatform = FakeUrlLauncherPlatform();
      final previousPlatform = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = fakePlatform;
      addTearDown(() => UrlLauncherPlatform.instance = previousPlatform);

      await pumpPlan(
        tester,
        FilmPlanEntity(
          isProActive: true,
          firstFilmUsed: true,
          proExpiresAt: DateTime(2027, 3, 12, 12),
        ),
      );
      expect(find.text('Pro · renews 12 Mar 2027'), findsOneWidget);
      await tester.tap(find.text('Manage subscription ↗'));
      await tester.pumpAndSettle();
      expect(
        fakePlatform.lastLaunchedUrl,
        'https://apps.apple.com/account/subscriptions',
      );
    });

    testWidgets('after Pro ends, bought passes show (#608)', (tester) async {
      await pumpPlan(
        tester,
        FilmPlanModel.fromJson(const {
          'passes': 2,
          'pro_active': false,
          'pro_ended_at': '2027-03-12T12:00:00Z',
          'first_film_used': true,
        }),
      );
      expect(find.text('2 Film passes'), findsOneWidget);
      expect(find.byKey(const Key('plan-card-passes')), findsOneWidget);
      expect(find.text('Your unlocked films stay yours'), findsNothing);
    });

    testWidgets('after Pro ends with no passes, the free card shows (#608)', (
      tester,
    ) async {
      await pumpPlan(
        tester,
        FilmPlanModel.fromJson(const {
          'passes': 0,
          'pro_active': false,
          'pro_ended_at': '2027-03-12T12:00:00Z',
          'first_film_used': true,
        }),
      );
      expect(find.byKey(const Key('plan-card-free')), findsOneWidget);
      expect(find.text('See options'), findsOneWidget);
    });

    testWidgets('Restore: found, then nothing found', (tester) async {
      final purchases = FakeFilmPurchaseRepository()
        ..restoreResult = const Right(
          FilmRestoreResult(found: true, isPro: false, passes: 2),
        );
      await pumpPlan(tester, const FilmPlanEntity(), purchases: purchases);
      await tester.tap(find.byKey(const Key('plan-restore')));
      await tester.pumpAndSettle();
      expect(find.text('Purchases restored'), findsOneWidget);
      expect(purchases.restores, [null]);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      purchases.restoreResult = const Right(
        FilmRestoreResult(found: false, isPro: false, passes: 0),
      );
      await tester.tap(find.byKey(const Key('plan-restore')));
      await tester.pumpAndSettle();
      expect(
        find.text('No purchases found for this Apple ID.'),
        findsOneWidget,
      );
    });

    testWidgets('a failed plan read offers a retry, the page still shows', (
      tester,
    ) async {
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        filmAccessRepo: FakeFilmAccessRepository()
          ..planResult = const Left(NetworkFailure()),
      );
      expect(find.byKey(const Key('plan-card-error')), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    });

    test('the plan card state follows §2, with no Pro-ended card (#608)', () {
      expect(
        [
          const FilmPlanEntity(),
          const FilmPlanEntity(firstFilmUsed: true),
          const FilmPlanEntity(passes: 1, firstFilmUsed: true),
          const FilmPlanEntity(isProActive: true, passes: 3),
        ].map(PlanCardState.of),
        [
          PlanCardState.first,
          PlanCardState.free,
          PlanCardState.passes,
          PlanCardState.pro,
        ],
      );
    });

    test('Save N% is computed from the prices, hidden at 0', () {
      FilmOptionEntity option(FilmOptionKind kind, double price) =>
          FilmOptionEntity(
            kind: kind,
            packageIdentifier: kind.name,
            priceString: '€$price',
            price: price,
          );
      expect(
        threePassSaving([
          option(FilmOptionKind.filmPass, 4.99),
          option(FilmOptionKind.threePasses, 11.99),
        ]),
        20,
      );
      expect(
        threePassSaving([
          option(FilmOptionKind.filmPass, 4),
          option(FilmOptionKind.threePasses, 12),
        ]),
        isNull,
      );
      expect(threePassSaving(const []), isNull);
    });
  });

  group('in ru (#220)', () {
    testWidgets('reads in Russian', (tester) async {
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        locale: const Locale('ru'),
      );

      expect(find.text('ПРОФИЛЬ'), findsOneWidget);
      expect(find.text('ДОСТИЖЕНИЯ'), findsOneWidget);
      expect(find.text('ВАШ ПЛАН'), findsOneWidget);
      expect(find.text('Первый фильм — в подарок'), findsOneWidget);
      expect(find.text('Выйти'), findsOneWidget);
      expect(find.text('НАСТРОЙКИ'), findsOneWidget);
      expect(find.text('Язык'), findsOneWidget);
      expect(find.textContaining('С НАМИ С '), findsNothing);
    });

    for (final locale in const [Locale('en'), Locale('ru')]) {
      testWidgets('lays out without overflow at 360pt in '
          '${locale.languageCode}', (tester) async {
        await _pump(
          tester,
          profileRepo: FakeProfileRepository(),
          locale: locale,
          size: const Size(360, 2400),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
