import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:traviato/core/config/router/route_constants.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/theme/app_colors.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/features/auth/presentation/providers/auth_providers.dart';
import 'package:traviato/features/home/domain/entities/profile_stats_entity.dart';
import 'package:traviato/features/home/presentation/providers/profile_stats_provider.dart';
import 'package:traviato/features/profile/domain/entities/achievement_entity.dart';
import 'package:traviato/features/profile/presentation/pages/profile_page.dart';
import 'package:traviato/features/profile/presentation/providers/profile_providers.dart';
import 'package:traviato/features/subscription/domain/entities/active_subscription_entity.dart';
import 'package:traviato/features/subscription/domain/entities/entitlement_entity.dart';
import 'package:traviato/features/subscription/domain/entities/subscription_offering_entity.dart';
import 'package:traviato/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../../auth/fakes/fake_auth_repository.dart';
import '../../../home/fakes/fake_profile_stats_repository.dart';
import '../../../subscription/fakes/fake_subscription_repository.dart';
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
      retry: (_, _) => null,
      overrides: [
        profileRepositoryProvider.overrideWithValue(profileRepo),
        authRepositoryProvider.overrideWithValue(authRepo),
        profileStatsRepositoryProvider.overrideWithValue(
          FakeProfileStatsRepository()..statsResult = const Right(_stats),
        ),
        subscriptionRepositoryProvider.overrideWithValue(
          FakeSubscriptionRepository(),
        ),
        tripRepositoryProvider.overrideWithValue(FakeTripRepository()),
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

  group('back navigation (#176)', () {
    testWidgets('renders a back button with the PROFILE eyebrow', (
      tester,
    ) async {
      await _pump(tester, profileRepo: FakeProfileRepository());

      expect(find.byKey(const Key('profile-back-button')), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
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

  testWidgets('tapping Upgrade to Pro navigates to the offerings screen', (
    tester,
  ) async {
    await _pumpWithRouter(tester, profileRepo: FakeProfileRepository());

    await tester.tap(find.text('Upgrade to Pro'));
    await tester.pumpAndSettle();

    expect(find.text('Offerings screen'), findsOneWidget);
  });

  testWidgets(
    'tapping Restore purchases with an active entitlement confirms',
    (tester) async {
      final subscriptionRepo = FakeSubscriptionRepository()
        ..restoreResult = Right(buildProEntitlement());
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        subscriptionRepo: subscriptionRepo,
      );

      await tester.tap(find.text('Restore purchases'));
      // Not pumpAndSettle: the star toast (#141's pattern) is a
      // time-bound ~1.65s animation, not a persistent SnackBar — settling
      // fully would run right past its auto-dismiss before this checks it.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(subscriptionRepo.restoreCallCount, 1);
      expect(find.text('Purchases restored'), findsOneWidget);
    },
  );

  testWidgets(
    'tapping Restore purchases with nothing to restore says so, not as '
    'an error',
    (tester) async {
      final subscriptionRepo = FakeSubscriptionRepository()
        ..restoreResult = const Right(EntitlementEntity.free);
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        subscriptionRepo: subscriptionRepo,
      );

      await tester.tap(find.text('Restore purchases'));
      await tester.pumpAndSettle();

      expect(subscriptionRepo.restoreCallCount, 1);
      expect(find.text('Nothing to restore on this account'), findsOneWidget);
    },
  );

  testWidgets(
    'shows an error snackbar when restoring purchases fails',
    (tester) async {
      final subscriptionRepo = FakeSubscriptionRepository()
        ..restoreResult = const Left(UnknownFailure(message: 'restore boom'));
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        subscriptionRepo: subscriptionRepo,
      );

      await tester.tap(find.text('Restore purchases'));
      await tester.pumpAndSettle();

      expect(find.text('restore boom'), findsOneWidget);
    },
  );

  group('Subscription section (#142)', () {
    ProfileStatsEntity statsWithMemories(int memories) => ProfileStatsEntity(
      memories: memories,
      places: _stats.places,
      countries: _stats.countries,
      days: _stats.days,
      stars: _stats.stars,
      photos: _stats.photos,
      notes: _stats.notes,
    );

    Color barColor(WidgetTester tester, Key meterKey) {
      final indicator = tester.widget<LinearProgressIndicator>(
        find.descendant(
          of: find.byKey(meterKey),
          matching: find.byType(LinearProgressIndicator),
        ),
      );
      return (indicator.valueColor! as AlwaysStoppedAnimation<Color?>).value!;
    }

    testWidgets('Free, 2 of 3 memories: primary bar, Upgrade visible', (
      tester,
    ) async {
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        statsRepo: FakeProfileStatsRepository()
          ..statsResult = Right(statsWithMemories(2)),
      );

      expect(find.text('2 OF 3'), findsOneWidget);
      expect(find.text('Upgrade to Pro'), findsOneWidget);
      expect(barColor(tester, const Key('memories-meter')), AppColors.primary);
    });

    testWidgets('Free, 3 of 3 memories: coral bar, still allowed to view', (
      tester,
    ) async {
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        statsRepo: FakeProfileStatsRepository()
          ..statsResult = Right(statsWithMemories(3)),
      );

      expect(find.text('3 OF 3'), findsOneWidget);
      expect(
        barColor(tester, const Key('memories-meter')),
        AppColors.accentCoral,
      );
    });

    testWidgets(
      "photos meter reflects whichever memory has the most (Profile's own "
      'no-current-memory rule)',
      (tester) async {
        final tripRepo = FakeTripRepository()
          ..tripsResult = Right([
            buildTripCard(id: 't1', photoCount: 12),
            buildTripCard(id: 't2', photoCount: 40),
          ]);
        await _pump(
          tester,
          profileRepo: FakeProfileRepository(),
          tripRepo: tripRepo,
        );

        expect(find.text('40 OF 40'), findsOneWidget);
        expect(
          barColor(tester, const Key('photos-meter')),
          AppColors.accentCoral,
        );
      },
    );

    testWidgets(
      'Pro: both bars full/primary, Manage subscription, no Upgrade CTA '
      'anywhere',
      (tester) async {
        final subscriptionRepo = FakeSubscriptionRepository()
          ..entitlementResult = Right(buildProEntitlement())
          ..activeSubscriptionResult = Right(
            buildActiveSubscription(period: SubscriptionPeriod.annual),
          )
          ..offeringsResult = Right([
            buildOffering(
              period: SubscriptionPeriod.annual,
              priceString: r'$44.99',
            ),
          ]);
        await _pump(
          tester,
          profileRepo: FakeProfileRepository(),
          subscriptionRepo: subscriptionRepo,
        );

        expect(find.text('UNLIMITED'), findsOneWidget);
        expect(find.textContaining('NO LIMIT'), findsOneWidget);
        expect(find.text('Manage subscription'), findsOneWidget);
        expect(find.text('Upgrade to Pro'), findsNothing);
        expect(
          barColor(tester, const Key('memories-meter')),
          AppColors.primary,
        );
        expect(barColor(tester, const Key('photos-meter')), AppColors.primary);
      },
    );

    testWidgets(
      "Pro's renewal line shows the real matching-period price, not a "
      'hardcoded one',
      (tester) async {
        final subscriptionRepo = FakeSubscriptionRepository()
          ..entitlementResult = Right(
            buildProEntitlement(expiresAt: DateTime(2027, 3, 15)),
          )
          ..activeSubscriptionResult = Right(
            buildActiveSubscription(period: SubscriptionPeriod.monthly),
          )
          ..offeringsResult = Right([
            buildOffering(
              period: SubscriptionPeriod.monthly,
              priceString: r'$9.99',
            ),
            buildOffering(
              period: SubscriptionPeriod.annual,
              priceString: r'$44.99',
            ),
          ]);
        await _pump(
          tester,
          profileRepo: FakeProfileRepository(),
          subscriptionRepo: subscriptionRepo,
        );

        expect(find.textContaining(r'$9.99/month'), findsOneWidget);
        expect(find.textContaining(r'$44.99'), findsNothing);
      },
    );

    testWidgets(
      'hand-granted Pro (no expiry, no store subscription): no renewal '
      'promise, nothing to manage (#482)',
      (tester) async {
        final subscriptionRepo = FakeSubscriptionRepository()
          ..entitlementResult = const Right(
            EntitlementEntity(tier: SubscriptionTier.pro),
          )
          // What RevenueCat answers for an account with no store plan.
          ..activeSubscriptionResult = const Right(
            ActiveSubscriptionEntity(period: null, managementUrl: null),
          );
        await _pump(
          tester,
          profileRepo: FakeProfileRepository(),
          subscriptionRepo: subscriptionRepo,
        );

        expect(find.text('UNLIMITED'), findsOneWidget);
        expect(find.byKey(const Key('subscription-meta')), findsNothing);
        expect(find.textContaining('Renews'), findsNothing);
        expect(find.text('Manage subscription'), findsNothing);
        expect(find.text('Upgrade to Pro'), findsNothing);
      },
    );

    testWidgets('a store subscriber with an expiry keeps the renewal line', (
      tester,
    ) async {
      final subscriptionRepo = FakeSubscriptionRepository()
        ..entitlementResult = Right(
          buildProEntitlement(expiresAt: DateTime(2027, 3, 15)),
        );
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        subscriptionRepo: subscriptionRepo,
      );

      expect(find.byKey(const Key('subscription-meta')), findsOneWidget);
      expect(find.text('Manage subscription'), findsOneWidget);
    });

    testWidgets('tapping Manage subscription opens the RevenueCat URL', (
      tester,
    ) async {
      final fakePlatform = FakeUrlLauncherPlatform();
      final previousPlatform = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = fakePlatform;
      addTearDown(() => UrlLauncherPlatform.instance = previousPlatform);

      final subscriptionRepo = FakeSubscriptionRepository()
        ..entitlementResult = Right(buildProEntitlement())
        ..activeSubscriptionResult = Right(
          buildActiveSubscription(
            managementUrl: 'https://apps.apple.com/account/subscriptions',
          ),
        );
      await _pump(
        tester,
        profileRepo: FakeProfileRepository(),
        subscriptionRepo: subscriptionRepo,
      );

      await tester.tap(find.text('Manage subscription'));
      await tester.pumpAndSettle();

      expect(fakePlatform.launchCallCount, 1);
      expect(
        fakePlatform.lastLaunchedUrl,
        'https://apps.apple.com/account/subscriptions',
      );
    });

    testWidgets(
      'Manage subscription with no management URL shows a friendly message',
      (tester) async {
        final subscriptionRepo = FakeSubscriptionRepository()
          ..entitlementResult = Right(buildProEntitlement())
          ..activeSubscriptionResult = Right(
            buildActiveSubscription(managementUrl: null),
          );
        await _pump(
          tester,
          profileRepo: FakeProfileRepository(),
          subscriptionRepo: subscriptionRepo,
        );

        await tester.tap(find.text('Manage subscription'));
        await tester.pumpAndSettle();

        expect(find.text('No subscription found to manage.'), findsOneWidget);
      },
    );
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
      expect(find.text('ПОДПИСКА'), findsOneWidget);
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
