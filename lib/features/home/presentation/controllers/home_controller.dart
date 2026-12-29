import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/errors/presentation_failure_exception.dart';
import '../../../../core/events/global_event.dart';
import '../../../../core/events/global_event_bus.dart';
import '../../../analytics/domain/analytics_event.dart';
import '../../../analytics/presentation/controllers/analytics_consent_controller.dart';
import '../../../trip/presentation/providers/trip_providers.dart';
import 'home_state.dart';

part 'home_controller.g.dart';

@riverpod
class HomeController extends _$HomeController {
  @override
  Future<HomeState> build() async {
    final sub = ref.watch(globalEventBusProvider).stream.listen(_onEvent);
    ref.onDispose(sub.cancel);

    final repo = ref.watch(tripRepositoryProvider);
    final result = await repo.getTripCards();
    return result.fold(
      (failure) => throw PresentationFailureException(failure),
      (trips) => HomeState(trips: trips),
    );
  }

  void _trackMemory([int? index]) => ref
      .read(analyticsConsentControllerProvider.notifier)
      .track(AnalyticsEvent.memoryCreated, {
        AnalyticsProperty.memoryIndex: ?index,
      });

  void _onEvent(GlobalEvent event) {
    final current = state.value;
    if (current == null) {
      // Home hasn't loaded: which memory it is isn't known.
      if (event is TripCreatedDispatched) _trackMemory();
      return;
    }
    switch (event) {
      case TripCreatedDispatched(:final trip):
        if (current.trips.any((t) => t.id == trip.id)) return;
        final trips = [trip, ...current.trips];
        state = AsyncData(current.copyWith(trips: trips));
        _trackMemory(trips.length);
      case TripDeletedDispatched(:final tripId):
        state = AsyncData(
          current.copyWith(
            trips: current.trips.where((t) => t.id != tripId).toList(),
          ),
        );
      case TripUpdatedDispatched(:final trip):
        state = AsyncData(
          current.copyWith(
            trips: [
              for (final t in current.trips)
                if (t.id == trip.id) trip else t,
            ],
          ),
        );
      case WrapUpPublishedDispatched(:final tripId, :final publishedAt):
        state = AsyncData(
          current.copyWith(
            trips: [
              for (final t in current.trips)
                if (t.id == tripId)
                  t.copyWithWrapUpPublished(publishedAt)
                else
                  t,
            ],
          ),
        );
      case StarsAwardedDispatched():
      case EntitlementUpdatedDispatched():
      case ProfileUpdatedDispatched():
      case FilmPhotosChangedDispatched():
      // Not relevant to the trips list.
    }
  }
}
