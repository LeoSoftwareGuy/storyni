import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/async_error_retry_scaffold.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../bonus/presentation/providers/bonus_badge_provider.dart';
import '../../../expense/presentation/providers/expense_providers.dart';
import '../../../expense/presentation/expense_sheet/expense_sheet.dart';
import '../../../quest/presentation/widgets/manage_memory_sheet.dart';
import '../../../trip/domain/entities/trip_card_entity.dart';
import '../../domain/entities/profile_stats_entity.dart';
import '../controllers/home_controller.dart';
import '../controllers/home_state.dart';
import '../controllers/home_profile_controller.dart';
import '../controllers/profile_stats_controller.dart';
import '../widgets/new_card_landing.dart';
import '../widgets/coming_up_section.dart';
import '../widgets/home_header.dart';
import '../widgets/home_stats_bar.dart';
import '../widgets/memories_grid_section.dart';
import '../widgets/upcoming_hero_card.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A failed or in-flight read just greets without a name ("Hello!").
    final profile = ref.watch(homeProfileControllerProvider).value;
    // Transient: a stats-fetch failure shouldn't block the whole Home
    // screen (guidelines doc 03) — falls back to zero until it resolves.
    final stats =
        ref.watch(profileStatsControllerProvider).value ??
        const ProfileStatsEntity.zero();
    final homeAsync = ref.watch(homeControllerProvider);

    return Scaffold(
      // Flat theme color for the whole screen (#111) — cards keep their own
      // distinct backgrounds.
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: homeAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AsyncErrorRetryScaffold(
            message: presentationFailureMessage(error, context.l10n),
            onRetry: () => ref.invalidate(homeControllerProvider),
          ),
          data: (state) => _HomeContent(
            username: profile?.username,
            avatarUrl: profile?.avatarUrl,
            stars: stats.stars,
            memories: stats.memories,
            places: stats.places,
            days: stats.days,
            state: state,
          ),
        ),
      ),
    );
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({
    required this.username,
    required this.avatarUrl,
    required this.stars,
    required this.memories,
    required this.places,
    required this.days,
    required this.state,
  });

  final String? username;
  final String? avatarUrl;
  final int stars;
  final int memories;
  final int places;
  final int days;
  final HomeState state;

  void _openPlan(BuildContext context, TripCardEntity trip) =>
      context.pushNamed(
        RouteNames.tripPlan,
        pathParameters: {'tripId': trip.id},
      );

  // A finished memory that isn't kept yet opens Journal, not Wrap-up (issue
  // #101) — Wrap-up generation is a network call to an edge function that
  // calls Anthropic, and can fail (project paused, rate limit, transient
  // outage). Being able to open a past memory to add photos/notes can't
  // depend on that succeeding; Wrap-up stays one tap away via Journal's
  // "View wrap-up ▸" button.
  //
  // A kept memory opens the Kept Memory page (#279, #281) — its film is one
  // tap away there.
  void _openMemory(BuildContext context, TripCardEntity trip) =>
      context.pushNamed(
        trip.isKeptForever ? RouteNames.keptMemory : RouteNames.tripJournal,
        pathParameters: {'tripId': trip.id},
      );

  // Long-press on a current/upcoming card (issue #115) — same sheet Plan's
  // ⋯/Edit button opens. HomeController already updates live off the
  // rename/date-shift/cover-change/delete mutations' event dispatches, so
  // there's nothing to do here after the sheet closes.
  Future<void> _openManageSheet(BuildContext context, TripCardEntity trip) =>
      ManageMemorySheet.show(context, tripId: trip.id);

  // Long-press on a Kept-forever card: the same edit sheet (#484) — a past
  // memory's name, cover, vibes and dates (with a guard), only name and
  // cover once its film is kept — plus Add expense (#486).
  Future<void> _openPastMemorySheet(
    BuildContext context,
    WidgetRef ref,
    TripCardEntity trip,
  ) => ManageMemorySheet.show(
    context,
    tripId: trip.id,
    onAddExpense: () => _addExpense(context, ref, trip),
  );

  Future<void> _addExpense(
    BuildContext context,
    WidgetRef ref,
    TripCardEntity trip,
  ) async {
    final result = await ref.read(expenseRepositoryProvider).getSummaries();
    if (!context.mounted) return;
    result.fold(
      (failure) => showErrorSnackbar(
        context,
        message: presentationFailureMessage(failure, context.l10n),
      ),
      (summaries) => ExpenseSheet.show(
        context,
        trips: summaries,
        initialTripId: trip.id,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = state.heroTrip;
    final hasOpenBonusTasks = hero == null
        ? false
        : ref
              .watch(bonusOpenCountForTripProvider(hero.id))
              .maybeWhen(data: (count) => count > 0, orElse: () => false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xxl * 2,
      ),
      children: [
        HomeHeader(
          username: username,
          avatarUrl: avatarUrl,
          stars: stars,
          onAvatarTap: () => context.pushNamed(RouteNames.profile),
          hasOpenBonusTasks: hasOpenBonusTasks,
          // The tray only while the hero memory is under way (local date);
          // otherwise the no-tray page says when the next one opens (#219).
          onStarsTap: () => hero != null && hero.isUnderwayOn(DateTime.now())
              ? context.pushNamed(
                  RouteNames.tripBonusTasks,
                  pathParameters: {'tripId': hero.id},
                )
              : context.pushNamed(RouteNames.bonusTasks),
        ),
        const SizedBox(height: AppSpacing.xl),
        HomeStatsBar(
          stats: ProfileStatsEntity(
            memories: memories,
            places: places,
            // Home's stats bar doesn't show countries/photos/notes — only
            // Profile's achievement progress math needs them (issue #96).
            countries: 0,
            days: days,
            stars: stars,
            photos: 0,
            notes: 0,
          ),
        ),
        if (state.isEmpty) ...[
          const SizedBox(height: AppSpacing.xxl),
          _NoMemoriesYet(
            onCreateTap: () => context.pushNamed(RouteNames.createMemory),
          ),
        ] else ...[
          if (hero != null) ...[
            const SizedBox(height: AppSpacing.xl),
            Text(
              context.l10n.home_happeningNow.toUpperCase(),
              style: AppTypography.mono.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: AppSpacing.base),
            NewCardLanding(
              tripId: hero.id,
              child: UpcomingHeroCard(
                trip: hero,
                onPlanTap: () => _openPlan(context, hero),
                onChecklistTap: () => context.pushNamed(
                  RouteNames.tripChecklist,
                  pathParameters: {'tripId': hero.id},
                ),
                onJournalTap: () => context.pushNamed(
                  RouteNames.tripJournal,
                  pathParameters: {'tripId': hero.id},
                ),
                onAddExpenseTap: () => _addExpense(context, ref, hero),
                onLongPress: () => _openManageSheet(context, hero),
              ),
            ),
          ],
          if (state.upcomingTrips.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            ComingUpSection(
              trips: state.upcomingTrips,
              onTripTap: (trip) => _openPlan(context, trip),
              onTripLongPress: (trip) => _openManageSheet(context, trip),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          if (state.readyToKeepTrips.isNotEmpty) ...[
            MemoriesGridSection(
              title: context.l10n.home_readyToKeep,
              trips: state.readyToKeepTrips,
              onTripTap: (trip) => _openMemory(context, trip),
              onTripLongPress: (trip) =>
                  _openPastMemorySheet(context, ref, trip),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
          MemoriesGridSection(
            title: context.l10n.home_keptForever,
            emptyText: state.readyToKeepTrips.isEmpty
                ? context.l10n.home_keptForeverEmpty
                : null,
            trips: state.keptTrips,
            onTripTap: (trip) => _openMemory(context, trip),
            onTripLongPress: (trip) => _openPastMemorySheet(context, ref, trip),
          ),
        ],
      ],
    );
  }
}

class _NoMemoriesYet extends StatelessWidget {
  const _NoMemoriesYet({required this.onCreateTap});

  final VoidCallback onCreateTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '✦',
          style: AppTypography.bigNumber.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: AppSpacing.base),
        Text(
          context.l10n.home_emptyTitle,
          style: AppTypography.screenTitle.copyWith(fontSize: 20),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          context.l10n.home_emptyBody,
          textAlign: TextAlign.center,
          style: AppTypography.chipLabel.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.lg),
        ElevatedButton(
          onPressed: onCreateTap,
          child: Text(context.l10n.home_emptyCta),
        ),
      ],
    );
  }
}
