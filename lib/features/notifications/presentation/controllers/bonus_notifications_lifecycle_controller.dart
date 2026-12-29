import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/config/router/app_router.dart';
import '../../../../core/config/router/route_constants.dart';
import '../../../../core/events/global_event.dart';
import '../../../../core/events/global_event_bus.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../auth/presentation/controllers/auth_state.dart';
import '../../../settings/presentation/controllers/app_language_controller.dart';
import '../../../trip/domain/entities/trip_card_entity.dart';
import '../../../trip/presentation/providers/trip_providers.dart';
import '../../domain/entities/planned_reminder_entity.dart';
import '../../domain/rules/bonus_notification_rules.dart';
import '../providers/notification_providers.dart';

part 'bonus_notifications_lifecycle_controller.g.dart';

/// Owns the whole local-notification lifecycle for the memory reminders
/// (issues #65, #307): plugin init, the arrival-notification reaction to
/// trip create/edit/delete, the app-open/close-driven re-plan of the
/// active memory's reminders, and routing a tapped notification to the
/// tray or the Journal. `keepAlive` — this must survive for the whole app session, exactly
/// like the global event bus it subscribes to (guidelines doc 02).
/// Instantiated once by `ref.watch`ing this provider from
/// `TraviatoApp.build()` in `main.dart`.
@Riverpod(keepAlive: true)
class BonusNotificationsLifecycleController
    extends _$BonusNotificationsLifecycleController {
  AppLifecycleListener? _lifecycleListener;

  @override
  void build() {
    final notificationRepo = ref.watch(bonusNotificationRepositoryProvider);
    unawaited(notificationRepo.init(onNotificationTap: _onNotificationTap));

    final eventSub = ref
        .watch(globalEventBusProvider)
        .stream
        .listen(_onGlobalEvent);
    ref.onDispose(eventSub.cancel);

    _lifecycleListener = AppLifecycleListener(
      onResume: () => unawaited(_evaluate()),
      onPause: () => unawaited(_evaluate()),
    );
    ref.onDispose(() => _lifecycleListener?.dispose());

    // Pending reminders carry the language they were scheduled in, so a
    // switch re-schedules them all in the new one (#252).
    ref.listen(appLocaleProvider, (previous, next) {
      if (previous != next) unawaited(rescheduleAll());
    });

    // Reminders name a memory, so they go with the account (#681), and come
    // back for the one that signs in next. Signed out at launch counts too:
    // an earlier build left them.
    ref.listen(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.unauthenticated) {
        unawaited(notificationRepo.cancelAll());
      } else if (previous?.status == AuthStatus.unauthenticated) {
        unawaited(rescheduleAll());
      }
    });

    unawaited(_evaluate());
  }

  /// A plan still being made when the user signed out would come back.
  Future<void> _cancelIfSignedOut() async {
    if (!ref.mounted) return;
    if (ref.read(authControllerProvider).status == AuthStatus.unauthenticated) {
      await ref.read(bonusNotificationRepositoryProvider).cancelAll();
    }
  }

  /// Re-plans the active memory's reminders and re-schedules every
  /// memory's arrival reminder (or cancels it if its day has passed, or
  /// reminders are off). Also called by the Settings toggle (#307).
  Future<void> rescheduleAll() async {
    await _evaluate();
    try {
      final trips = await ref.read(tripRepositoryProvider).getTripCards();
      for (final trip in trips.getOrElse((_) => const [])) {
        await _scheduleOrCancelArrival(trip);
      }
    } catch (e) {
      debugPrint('Re-scheduling arrival reminders threw: $e');
    }
  }

  /// Wrapped in a broad `try/catch`, not just an `Either` fold: unlike a
  /// user-triggered mutation, this runs silently off app lifecycle events
  /// with nothing to show a failure to, so even a provider-construction
  /// error (e.g. a dependency not yet ready) should log and degrade rather
  /// than propagate into `build()`'s caller (guidelines doc 03).
  Future<void> _evaluate() async {
    try {
      final useCase = ref.read(evaluateBonusNotificationsUseCaseProvider);
      final result = await useCase(now: DateTime.now());
      result.fold(
        (f) => debugPrint('Bonus notification evaluation failed: ${f.message}'),
        (_) {},
      );
      await _cancelIfSignedOut();
    } catch (e) {
      debugPrint('Bonus notification evaluation threw: $e');
    }
  }

  void _onGlobalEvent(GlobalEvent event) {
    switch (event) {
      // Dates or the name may have changed which memory is planned, or
      // what its reminders say.
      case TripCreatedDispatched(:final trip):
        unawaited(_scheduleOrCancelArrival(trip));
        unawaited(_evaluate());
      case TripUpdatedDispatched(:final trip):
        unawaited(_scheduleOrCancelArrival(trip));
        unawaited(_evaluate());
      case TripDeletedDispatched(:final tripId):
        unawaited(
          ref.read(bonusNotificationRepositoryProvider).cancelArrival(tripId),
        );
        unawaited(_evaluate());
      // A kept memory drops its after-end reminder on the next evaluation.
      case WrapUpPublishedDispatched():
        unawaited(_evaluate());
      case StarsAwardedDispatched():
      case EntitlementUpdatedDispatched():
      case ProfileUpdatedDispatched():
      case FilmPhotosChangedDispatched():
      // Not relevant to the notification schedule directly — the next
      // resume/pause evaluation re-derives everything it needs itself.
    }
  }

  Future<void> _scheduleOrCancelArrival(TripCardEntity trip) async {
    final repo = ref.read(bonusNotificationRepositoryProvider);
    final prefs = await ref.read(notificationPrefsStoreProvider).load();
    final start = trip.startDate;
    if (!prefs.remindersEnabled ||
        start == null ||
        !BonusNotificationRules.shouldScheduleArrival(
          now: DateTime.now(),
          startDate: start,
        )) {
      await repo.cancelArrival(trip.id);
      return;
    }
    await repo.scheduleArrival(
      fireAt: BonusNotificationRules.arrivalFireTime(start),
      tripId: trip.id,
    );
    await _cancelIfSignedOut();
  }

  void _onNotificationTap(String? payload) {
    final router = ref.read(routerProvider);
    const journalPrefix = PlannedReminderEntity.journalPayloadPrefix;
    try {
      if (payload != null && payload.startsWith(journalPrefix)) {
        router.pushNamed(
          RouteNames.tripJournal,
          pathParameters: {'tripId': payload.substring(journalPrefix.length)},
        );
      } else if (payload != null && payload.isNotEmpty) {
        router.pushNamed(
          RouteNames.tripBonusTasks,
          pathParameters: {'tripId': payload},
        );
      } else {
        router.pushNamed(RouteNames.bonusTasks);
      }
    } catch (e) {
      // Best-effort: a cold-start tap can arrive before the router's
      // Navigator is attached (see #65's plan comment, assumption 4).
      debugPrint('Could not deep-link a bonus notification tap: $e');
    }
  }
}
