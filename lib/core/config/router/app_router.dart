import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../film_debug_flags.dart';
import '../../../features/analytics/presentation/controllers/analytics_consent_controller.dart';
import '../../../features/analytics/presentation/pages/analytics_consent_page.dart';
import '../../../features/auth/presentation/controllers/auth_controller.dart';
import '../../../features/auth/presentation/controllers/auth_state.dart';
import '../../../features/auth/presentation/controllers/password_recovery_controller.dart';
import '../../../features/auth/presentation/pages/auth_page.dart';
import '../../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../../features/auth/presentation/pages/guest_landing_page.dart';
import '../../../features/auth/presentation/pages/set_new_password_page.dart';
import '../../../features/auth/presentation/pages/splash_page.dart';
import '../../../features/bonus/presentation/pages/bonus_empty_state_page.dart';
import '../../../features/bonus/presentation/pages/bonus_tasks_page.dart';
import '../../../features/bonus/presentation/pages/stars_by_memory_page.dart';
import '../../../features/checklist/presentation/pages/checklist_page.dart';
import '../../../features/expense/presentation/pages/expense_compare_page.dart';
import '../../../features/expense/presentation/pages/expenses_page.dart';
import '../../../features/home/presentation/pages/home_page.dart';
import '../../../features/home/presentation/widgets/home_shell_scaffold.dart';
import '../../../features/journal/presentation/pages/journal_page.dart';
import '../../../features/kept_memory/presentation/pages/kept_memory_page.dart';
import '../../../features/profile/presentation/pages/profile_page.dart';
import '../../../features/quest/presentation/pages/plan_page.dart';
import '../../../features/storyni_director/presentation/controllers/director_onboarding_controller.dart';
import '../../../features/storyni_director/presentation/pages/meet_director_page.dart';
import '../../../features/trip/presentation/pages/create_memory_page.dart';
import '../../../features/wrap_up/presentation/pages/film_plan_inspector_page.dart';
import '../../../features/wrap_up/presentation/pages/golden_vows_preview_page.dart';
import '../../../features/wrap_up/presentation/pages/field_notes_preview_page.dart';
import '../../../features/wrap_up/presentation/pages/first_snow_preview_page.dart';
import '../../../features/wrap_up/presentation/pages/last_round_preview_page.dart';
import '../../../features/wrap_up/presentation/pages/neon_night_preview_page.dart';
import '../../../features/wrap_up/presentation/pages/sky_story_preview_page.dart';
import '../../../features/wrap_up/presentation/pages/wrap_up_page.dart';
import 'route_constants.dart';

part 'app_router.g.dart';

@riverpod
GoRouter router(Ref ref) {
  final authRefresh = ValueNotifier<int>(0);
  ref.onDispose(authRefresh.dispose);

  ref.listen<AuthState>(authControllerProvider, (_, _) => authRefresh.value++);
  ref.listen<bool>(
    passwordRecoveryControllerProvider,
    (_, _) => authRefresh.value++,
  );
  ref.listen<DirectorOnboarding>(
    directorOnboardingControllerProvider,
    (_, _) => authRefresh.value++,
  );

  ref.listen<AnalyticsConsent>(
    analyticsConsentControllerProvider,
    (_, _) => authRefresh.value++,
  );

  return GoRouter(
    initialLocation: RoutePaths.splash,
    refreshListenable: authRefresh,
    redirect: (context, state) {
      final status = ref.read(authControllerProvider).status;
      final loc = state.matchedLocation;
      final isSplash = loc == RoutePaths.splash;
      final isAuthRoute =
          loc == RoutePaths.login ||
          loc == RoutePaths.signup ||
          loc == RoutePaths.forgotPassword;
      final isGuestLanding = loc == RoutePaths.guestLanding;
      final isResetPassword = loc == RoutePaths.resetPassword;

      if (status == AuthStatus.unknown) {
        return isSplash ? null : RoutePaths.splash;
      }
      if (status == AuthStatus.authenticated) {
        // A reset link signs the user in; they stay on Set new password
        // until it is saved (#485).
        if (ref.read(passwordRecoveryControllerProvider)) {
          return isResetPassword ? null : RoutePaths.resetPassword;
        }
        final isMeetDirector = loc == RoutePaths.meetDirector;
        final isAnalyticsConsent = loc == RoutePaths.analyticsConsent;
        if (isSplash ||
            isAuthRoute ||
            isGuestLanding ||
            isResetPassword ||
            isMeetDirector ||
            isAnalyticsConsent) {
          // Once per account, before Home (#672), then the analytics
          // consent (#670).
          return switch (ref.read(directorOnboardingControllerProvider)) {
            DirectorOnboarding.checking => isSplash ? null : RoutePaths.splash,
            DirectorOnboarding.ask =>
              isMeetDirector ? null : RoutePaths.meetDirector,
            DirectorOnboarding.done => switch (ref.read(
              analyticsConsentControllerProvider,
            )) {
              AnalyticsConsent.checking => isSplash ? null : RoutePaths.splash,
              AnalyticsConsent.notAsked =>
                isAnalyticsConsent ? null : RoutePaths.analyticsConsent,
              _ => RoutePaths.home,
            },
          };
        }
        return null;
      }
      // unauthenticated
      if (isGuestLanding || isAuthRoute) return null;
      return RoutePaths.guestLanding;
    },
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: RoutePaths.guestLanding,
        name: RouteNames.guestLanding,
        builder: (context, state) => const GuestLandingPage(),
      ),
      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) =>
            const AuthPage(initialMode: AuthMode.login),
      ),
      GoRoute(
        path: RoutePaths.signup,
        name: RouteNames.signup,
        builder: (context, state) =>
            const AuthPage(initialMode: AuthMode.signup),
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        name: RouteNames.forgotPassword,
        builder: (context, state) => ForgotPasswordPage(
          initialEmail: state.uri.queryParameters[RouteQuery.email],
        ),
      ),
      GoRoute(
        path: RoutePaths.resetPassword,
        name: RouteNames.resetPassword,
        builder: (context, state) => const SetNewPasswordPage(),
      ),
      GoRoute(
        path: RoutePaths.meetDirector,
        name: RouteNames.meetDirector,
        builder: (context, state) => const MeetDirectorPage(),
      ),
      GoRoute(
        path: RoutePaths.analyticsConsent,
        name: RouteNames.analyticsConsent,
        builder: (context, state) => const AnalyticsConsentPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navShell) =>
            HomeShellScaffold(navigationShell: navShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.home,
                name: RouteNames.home,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.expenses,
                name: RouteNames.expenses,
                builder: (context, state) => const ExpensesPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RoutePaths.profile,
        name: RouteNames.profile,
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: RoutePaths.bonusTasks,
        name: RouteNames.bonusTasks,
        builder: (context, state) => const BonusEmptyStatePage(),
      ),
      GoRoute(
        path: RoutePaths.bonusStarsByMemory,
        name: RouteNames.bonusStarsByMemory,
        builder: (context, state) => const StarsByMemoryPage(),
      ),
      GoRoute(
        path: RoutePaths.tripBonusTasks,
        name: RouteNames.tripBonusTasks,
        builder: (context, state) =>
            BonusTasksPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: RoutePaths.createMemory,
        name: RouteNames.createMemory,
        // The journey brings its own take-off and finish (#514), so the
        // route adds no transition and leaves Home painted underneath.
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          opaque: false,
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          child: const CreateMemoryPage(),
          transitionsBuilder: (context, animation, secondary, child) => child,
        ),
      ),
      GoRoute(
        path: RoutePaths.expensesCompare,
        name: RouteNames.expensesCompare,
        builder: (context, state) => const ExpenseComparePage(),
      ),
      GoRoute(
        path: RoutePaths.keptMemory,
        name: RouteNames.keptMemory,
        builder: (context, state) =>
            KeptMemoryPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: RoutePaths.tripPlan,
        name: RouteNames.tripPlan,
        builder: (context, state) =>
            PlanPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: RoutePaths.tripChecklist,
        name: RouteNames.tripChecklist,
        builder: (context, state) =>
            ChecklistPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: RoutePaths.tripJournal,
        name: RouteNames.tripJournal,
        builder: (context, state) =>
            JournalPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: RoutePaths.tripWrapUp,
        name: RouteNames.tripWrapUp,
        builder: (context, state) => WrapUpPage(
          tripId: state.pathParameters['tripId']!,
          openedFromMemory:
              state.uri.queryParameters[RouteQuery.from] ==
              RouteQuery.fromMemory,
        ),
      ),
      // The director's Plan inspector (#328) — never routed in a normal
      // release (#440: a PLAN_INSPECTOR build has it).
      if (hasPlanInspector)
        GoRoute(
          path: RoutePaths.tripFilmPlan,
          name: RouteNames.tripFilmPlan,
          builder: (context, state) =>
              FilmPlanInspectorPage(tripId: state.pathParameters['tripId']!),
        ),
      // The Sky Story film preview (#345) — never routed in release.
      if (kDebugMode)
        GoRoute(
          path: RoutePaths.skyStoryPreview,
          name: RouteNames.skyStoryPreview,
          builder: (context, state) => SkyStoryPreviewPage(
            tripId: state.uri.queryParameters['trip'],
          ),
        ),
      // The Golden Vows film preview (#346) — never routed in release.
      if (kDebugMode)
        GoRoute(
          path: RoutePaths.goldenVowsPreview,
          name: RouteNames.goldenVowsPreview,
          builder: (context, state) => const GoldenVowsPreviewPage(),
        ),
      // The Neon Night film preview (#363) — never routed in release.
      if (kDebugMode)
        GoRoute(
          path: RoutePaths.neonNightPreview,
          name: RouteNames.neonNightPreview,
          builder: (context, state) => const NeonNightPreviewPage(),
        ),
      // The Last Round film preview (#476) — never routed in release.
      if (kDebugMode)
        GoRoute(
          path: RoutePaths.lastRoundPreview,
          name: RouteNames.lastRoundPreview,
          builder: (context, state) => const LastRoundPreviewPage(),
        ),
      // The Field Notes film preview (#494) — never routed in release.
      if (kDebugMode)
        GoRoute(
          path: RoutePaths.fieldNotesPreview,
          name: RouteNames.fieldNotesPreview,
          builder: (context, state) => const FieldNotesPreviewPage(),
        ),
      // The First Snow film preview (#508) — never routed in release.
      if (kDebugMode)
        GoRoute(
          path: RoutePaths.firstSnowPreview,
          name: RouteNames.firstSnowPreview,
          builder: (context, state) => const FirstSnowPreviewPage(),
        ),
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Center(child: Text('${state.error}'))),
  );
}
