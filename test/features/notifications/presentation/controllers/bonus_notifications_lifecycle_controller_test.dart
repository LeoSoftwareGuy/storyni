import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/auth/domain/entities/user_entity.dart';
import 'package:traviato/features/auth/presentation/providers/auth_providers.dart';
import 'package:traviato/features/notifications/presentation/controllers/bonus_notifications_lifecycle_controller.dart';
import 'package:traviato/features/notifications/presentation/providers/notification_providers.dart';
import 'package:traviato/features/settings/domain/app_language.dart';
import 'package:traviato/features/settings/presentation/controllers/app_language_controller.dart';
import 'package:traviato/features/trip/domain/entities/trip_card_entity.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';

import '../../../auth/fakes/fake_auth_repository.dart';
import '../../../trip/fakes/fake_trip_repository.dart';
import '../../fakes/fake_bonus_notification_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a language switch re-schedules arrival reminders (#252)', () async {
    SharedPreferences.setMockInitialValues({});
    final start = DateTime.now().add(const Duration(days: 5));
    final notifications = FakeBonusNotificationRepository();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        bonusNotificationRepositoryProvider.overrideWithValue(notifications),
        tripRepositoryProvider.overrideWithValue(
          FakeTripRepository()
            ..tripsResult = Right([
              buildTripCard(id: 'soon', startDate: start),
              buildTripCard(
                id: 'past',
                startDate: DateTime(2020, 1, 1),
                status: TripStatus.finished,
              ),
            ]),
        ),
      ],
    );
    addTearDown(container.dispose);

    container.listen(bonusNotificationsLifecycleControllerProvider, (_, _) {});
    await pumpEventQueue();
    expect(notifications.scheduledArrival, isEmpty);

    await container
        .read(appLanguageControllerProvider.notifier)
        .adopt(AppLanguage.ru);
    await pumpEventQueue();

    expect(notifications.scheduledArrival.map((a) => a.$2), ['soon']);
    expect(notifications.cancelledArrivalTripIds, ['past']);
  });

  test('re-selecting the same language changes nothing', () async {
    SharedPreferences.setMockInitialValues({});
    final notifications = FakeBonusNotificationRepository();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        bonusNotificationRepositoryProvider.overrideWithValue(notifications),
        tripRepositoryProvider.overrideWithValue(
          FakeTripRepository()
            ..tripsResult = Right([
              buildTripCard(
                startDate: DateTime.now().add(const Duration(days: 5)),
              ),
            ]),
        ),
      ],
    );
    addTearDown(container.dispose);

    container.listen(bonusNotificationsLifecycleControllerProvider, (_, _) {});
    await container
        .read(appLanguageControllerProvider.notifier)
        .adopt(AppLanguage.en);
    await pumpEventQueue();

    // System → en may or may not change the locale on this machine; a
    // second en never does.
    final afterFirst = notifications.scheduledArrival.length;
    await container
        .read(appLanguageControllerProvider.notifier)
        .adopt(AppLanguage.en);
    await pumpEventQueue();
    expect(notifications.scheduledArrival.length, afterFirst);
  });

  test('signing out cancels every reminder; signing in brings them back '
      '(#681)', () async {
    SharedPreferences.setMockInitialValues({});
    final auth = FakeAuthRepository();
    addTearDown(auth.dispose);
    final notifications = FakeBonusNotificationRepository();
    final trips = _SlowTrips()
      ..tripsResult = Right([
        buildTripCard(
          id: 'soon',
          startDate: DateTime.now().add(const Duration(days: 5)),
        ),
      ]);
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        bonusNotificationRepositoryProvider.overrideWithValue(notifications),
        tripRepositoryProvider.overrideWithValue(trips),
      ],
    );
    addTearDown(container.dispose);
    container.listen(bonusNotificationsLifecycleControllerProvider, (_, _) {});
    const ada = UserEntity(id: 'u1', email: 'ada@example.com');
    auth.emit(ada);
    await pumpEventQueue();
    expect(notifications.cancelAllCalls, 0);

    // A plan is still being made when the user signs out.
    trips.hold = Completer<void>();
    final planning = container
        .read(bonusNotificationsLifecycleControllerProvider.notifier)
        .rescheduleAll();
    auth.emit(null);
    await pumpEventQueue();
    expect(notifications.cancelAllCalls, 1);
    trips.hold!.complete();
    await planning;
    // What it scheduled is cancelled again.
    expect(notifications.scheduledArrival, hasLength(1));
    expect(notifications.cancelAllCalls, greaterThan(1));

    final cancelled = notifications.cancelAllCalls;
    auth.emit(ada);
    await pumpEventQueue();
    expect(notifications.scheduledArrival, hasLength(2));
    expect(notifications.cancelAllCalls, cancelled);
  });
}

/// Answers once [hold] completes.
class _SlowTrips extends FakeTripRepository {
  Completer<void>? hold;

  @override
  Future<Either<Failure, List<TripCardEntity>>> getTripCards() async {
    await hold?.future;
    return super.getTripCards();
  }
}
