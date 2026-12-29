import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/features/analytics/data/analytics_prefs.dart';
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
    auth.emit(user);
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
}
