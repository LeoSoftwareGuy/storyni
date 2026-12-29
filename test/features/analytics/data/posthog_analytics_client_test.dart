import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:posthog_flutter/src/posthog_flutter_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/features/analytics/data/analytics_config.dart';
import 'package:traviato/features/analytics/data/analytics_prefs.dart';
import 'package:traviato/features/analytics/data/posthog_analytics_client.dart';
import 'package:traviato/features/analytics/domain/analytics_event.dart';

/// The SDK's native side: an id kept across launches, new after a reset.
class _FakeSdk extends PosthogFlutterPlatformInterface {
  final calls = <String>[];
  var id = 'id-1';
  var _resets = 0;

  @override
  Future<void> setup(PostHogConfig config) async => calls.add('setup');

  @override
  Future<void> optIn() async => calls.add('optIn');

  @override
  Future<void> optOut() async => calls.add('optOut');

  @override
  Future<String> getDistinctId() async => id;

  final registered = <String, Object>{};
  Map<String, Object>? lastProperties;

  @override
  Future<void> register(String key, Object value) async =>
      registered[key] = value;

  @override
  Future<void> reset() async {
    calls.add('reset');
    if (id.isNotEmpty) id = 'id-${++_resets + 1}';
  }

  @override
  Future<void> capture({
    required String eventName,
    Map<String, Object>? properties,
    Map<String, Object>? userProperties,
    Map<String, Object>? userPropertiesSetOnce,
    Map<String, Object?>? options,
  }) async {
    calls.add(eventName);
    lastProperties = properties;
  }
}

void main() {
  const prefs = AnalyticsPrefs();
  late _FakeSdk sdk;
  late PostHogAnalyticsClient client;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PosthogFlutterPlatformInterface.instance = sdk = _FakeSdk();
    client = PostHogAnalyticsClient(
      config: const AnalyticsConfig(projectToken: 'phc_x', isDev: false),
    );
  });

  test('the SDK is never touched before start', () async {
    await client.stop();
    await client.capture(AnalyticsEvent.appOpened);
    expect(sdk.calls, isEmpty);
  });

  test('start sends, stop ends it, and the SDK is set up once', () async {
    await client.start(userId: 'u1', language: 'en');
    await client.capture(AnalyticsEvent.appOpened);
    await client.stop();
    await client.capture(AnalyticsEvent.appOpened);
    await client.start(userId: 'u1', language: 'en');
    expect(sdk.calls, ['setup', 'optIn', 'app_opened', 'optOut', 'optIn']);
    expect(await prefs.ids('u1'), ['id-1']);
    expect(sdk.registered, {'environment': 'production'});
  });

  test('an event is sent with its properties', () async {
    await client.start(userId: 'u1', language: 'en');
    await client.capture(AnalyticsEvent.memoryCreated, {
      AnalyticsProperty.memoryIndex: 2,
    });
    expect(sdk.lastProperties, {'memory_index': 2});
  });

  test('another account never shares an id', () async {
    await client.start(userId: 'u1', language: 'en');
    await client.start(userId: 'u2', language: 'en');
    expect(await prefs.ids('u1'), ['id-1']);
    expect(await prefs.ids('u2'), ['id-2']);
    await client.start(userId: 'u1', language: 'en');
    expect(await prefs.ids('u1'), ['id-1', 'id-3']);
  });

  test('a deleted account’s id is never used again', () async {
    await client.start(userId: 'u1', language: 'en');
    // What Delete account does on the phone.
    await (await SharedPreferences.getInstance()).remove(
      AnalyticsPrefs.idsKey('u1'),
    );
    await client.start(userId: 'u2', language: 'en');
    expect(await prefs.ids('u2'), ['id-2']);
  });

  test('without an id to delete later, nothing is sent', () async {
    sdk.id = '';
    await client.start(userId: 'u1', language: 'en');
    await client.capture(AnalyticsEvent.appOpened);
    expect(sdk.calls, ['setup', 'optIn', 'optOut']);
  });

  test('everything the SDK collects by itself is off, in the EU', () {
    final config = client.sdkConfig();
    expect(config.host, 'https://eu.i.posthog.com');
    expect(config.sessionReplay, isFalse);
    expect(config.surveys, isFalse);
    expect(config.preloadFeatureFlags, isFalse);
    expect(config.captureApplicationLifecycleEvents, isFalse);
    expect(config.capturePushNotificationSubscriptions, isFalse);
    expect(config.capturePushNotificationOpened, isFalse);
    expect(config.rageClickConfig.enabled, isFalse);
    expect(config.disableGeoIp, isTrue);
    expect(config.errorTrackingConfig.exceptionSteps.enabled, isFalse);
    expect(config.beforeSend, hasLength(1));
  });

  test('crashes are captured, native ones only where they are filtered', () {
    for (final (platform, isNative) in [
      (TargetPlatform.iOS, isTrue),
      (TargetPlatform.android, isFalse),
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      final crashes = client.sdkConfig().errorTrackingConfig;
      debugDefaultTargetPlatformOverride = null;
      expect(crashes.captureFlutterErrors, isTrue);
      expect(crashes.capturePlatformDispatcherErrors, isTrue);
      expect(crashes.captureNativeExceptions, isNative);
      expect(crashes.captureNativeCrashes, isFalse);
    }
  });
}
