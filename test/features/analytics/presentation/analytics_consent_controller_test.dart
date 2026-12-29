import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/features/analytics/data/analytics_prefs.dart';
import 'package:traviato/features/analytics/domain/analytics_event.dart';
import 'package:traviato/features/analytics/presentation/controllers/analytics_consent_controller.dart';
import 'package:traviato/features/analytics/presentation/providers/analytics_providers.dart';
import 'package:traviato/features/auth/domain/entities/user_entity.dart';
import 'package:traviato/features/auth/presentation/providers/auth_providers.dart';

import '../../auth/fakes/fake_auth_repository.dart';
import '../fakes/fake_analytics_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const user = UserEntity(id: 'u1', email: 'a@example.com', username: 'ada');
  late FakeAuthRepository auth;
  late FakeAnalyticsClient client;

  Future<ProviderContainer> signedIn({
    bool? answered,
    bool hasAnalytics = true,
    UserEntity as = user,
  }) async {
    SharedPreferences.setMockInitialValues({
      AnalyticsPrefs.consentKey('u1'): ?answered,
    });
    auth = FakeAuthRepository();
    client = FakeAnalyticsClient();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        analyticsClientProvider.overrideWithValue(hasAnalytics ? client : null),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(auth.dispose);
    container.listen(analyticsConsentControllerProvider, (_, _) {});
    auth.emit(as);
    await pumpEventQueue();
    client.calls.removeWhere((c) => c == 'stop');
    return container;
  }

  test(
    'a new account is asked, and nothing starts before the answer',
    () async {
      final container = await signedIn();
      expect(
        container.read(analyticsConsentControllerProvider),
        AnalyticsConsent.notAsked,
      );
      expect(client.calls, isEmpty);

      container
          .read(analyticsConsentControllerProvider.notifier)
          .answer(allowed: true);
      await pumpEventQueue();
      expect(client.calls, ['start u1 en', 'app_opened']);
      expect(await const AnalyticsPrefs().consent('u1'), isTrue);
    },
  );

  test('Not now sends nothing and is remembered', () async {
    final container = await signedIn();
    container
        .read(analyticsConsentControllerProvider.notifier)
        .answer(allowed: false);
    await pumpEventQueue();
    expect(client.calls, ['stop']);
    expect(await const AnalyticsPrefs().consent('u1'), isFalse);
  });

  test('a yes from before starts at launch; app_opened goes once', () async {
    final container = await signedIn(answered: true);
    expect(client.calls, ['start u1 en', 'app_opened']);
    final consent = container.read(analyticsConsentControllerProvider.notifier)
      ..answer(allowed: false)
      ..answer(allowed: true);
    await pumpEventQueue();
    expect(client.calls.skip(2), ['stop', 'start u1 en']);

    await consent.pause();
    consent.resume();
    expect(client.calls.skip(4), ['stop', 'start u1 en']);
  });

  test('a no from before stays a no', () async {
    final container = await signedIn(answered: false);
    expect(
      container.read(analyticsConsentControllerProvider),
      AnalyticsConsent.declined,
    );
    expect(client.calls, isEmpty);
  });

  test('signing out stops it', () async {
    await signedIn(answered: true);
    auth.emit(null);
    await pumpEventQueue();
    expect(client.calls.last, 'stop');
  });

  test('a build without analytics never asks', () async {
    final container = await signedIn(hasAnalytics: false);
    expect(
      container.read(analyticsConsentControllerProvider),
      AnalyticsConsent.unavailable,
    );
  });

  group('events', () {
    AnalyticsConsentController of(ProviderContainer container) =>
        container.read(analyticsConsentControllerProvider.notifier);

    test('before the question they wait, and Allow sends them', () async {
      final container = await signedIn();
      of(container).track(AnalyticsEvent.directorOnboardingShown);
      await pumpEventQueue();
      expect(client.calls, isEmpty);

      of(container)
        ..answer(allowed: true)
        ..track(AnalyticsEvent.memoryCreated, {
          AnalyticsProperty.memoryIndex: 1,
        });
      await pumpEventQueue();
      expect(client.calls, [
        'start u1 en',
        'app_opened',
        'director_onboarding_shown',
        'memory_created memory_index=1',
      ]);
    });

    test('Not now forgets them for good', () async {
      final container = await signedIn();
      of(container)
        ..track(AnalyticsEvent.directorOnboardingShown)
        ..answer(allowed: false)
        ..track(AnalyticsEvent.expenseAdded)
        ..answer(allowed: true);
      await pumpEventQueue();
      expect(client.calls, ['stop', 'start u1 en', 'app_opened']);
    });

    test('another account never sends what waited', () async {
      final container = await signedIn();
      of(container).track(AnalyticsEvent.directorOnboardingShown);
      auth.emit(const UserEntity(id: 'u2', email: 'b@example.com'));
      await pumpEventQueue();
      of(container).answer(allowed: true);
      await pumpEventQueue();
      expect(client.calls, ['stop', 'start u2 en', 'app_opened']);
    });

    test('Allow on a new account is a sign-up, on an old one not', () async {
      Future<List<String>> allowAt(Duration age) async {
        final container = await signedIn(
          as: UserEntity(
            id: 'u1',
            email: 'a@example.com',
            createdAt: DateTime.now().subtract(age),
            provider: 'apple',
          ),
        );
        of(container).answer(allowed: true);
        await pumpEventQueue();
        return client.calls;
      }

      expect(
        await allowAt(const Duration(minutes: 1)),
        contains('signup_finished method=apple'),
      );
      expect(await allowAt(const Duration(days: 30)), [
        'start u1 en',
        'app_opened',
      ]);
    });
  });
}
