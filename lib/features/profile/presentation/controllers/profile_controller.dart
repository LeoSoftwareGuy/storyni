import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/errors/presentation_failure_exception.dart';
import '../../../../core/events/global_event.dart';
import '../../../../core/events/global_event_bus.dart';
import '../../../home/presentation/providers/profile_stats_provider.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../domain/entities/profile_entity.dart';
import '../providers/profile_providers.dart';
import 'profile_state.dart';

part 'profile_controller.g.dart';

@riverpod
class ProfileController extends _$ProfileController {
  @override
  Future<ProfileState> build() async {
    final sub = ref.watch(globalEventBusProvider).stream.listen(_onEvent);
    ref.onDispose(sub.cancel);

    final profileRepo = ref.watch(profileRepositoryProvider);
    final statsRepo = ref.watch(profileStatsRepositoryProvider);

    // Started concurrently. The plan card reads `film_plan()` on its own
    // (#600), so a failed plan read never blocks the page.
    final profileFuture = profileRepo.getProfile();
    final statsFuture = statsRepo.getStats();

    final profile = (await profileFuture).fold(
      (failure) => throw PresentationFailureException(failure),
      (p) => p,
    );
    final stats = (await statsFuture).fold(
      (failure) => throw PresentationFailureException(failure),
      (s) => s,
    );
    final achievements = (await profileRepo.getAchievements(stats)).fold(
      (failure) => throw PresentationFailureException(failure),
      (a) => a,
    );

    return ProfileState(
      profile: profile,
      stats: stats,
      achievements: achievements,
    );
  }

  // A logging action elsewhere (quest check-off, photo add, ...) can move
  // both the stats row and an achievement's progress/earned state — refetch
  // rather than try to reconcile locally, same call the shared stats
  // controller makes on this event.
  void _onEvent(GlobalEvent event) {
    switch (event) {
      case StarsAwardedDispatched():
      // A deleted memory takes its stars, counts and achievement progress
      // with it (#247).
      case TripDeletedDispatched():
        ref.invalidateSelf();
      // The plan card refetches `film_plan()` itself.
      case EntitlementUpdatedDispatched():
        ref.invalidate(filmPlanProvider);
      case TripCreatedDispatched():
      case TripUpdatedDispatched():
      case WrapUpPublishedDispatched():
      // Published by this feature's own mutations, which already apply the
      // new profile via applyProfileUpdated.
      case ProfileUpdatedDispatched():
      case FilmPhotosChangedDispatched():
      // Not relevant to profile/stats/subscription display.
    }
  }

  /// Called by the edit-sheet mutation after a successful update.
  void applyProfileUpdated(ProfileEntity profile) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(profile: profile));
  }
}
