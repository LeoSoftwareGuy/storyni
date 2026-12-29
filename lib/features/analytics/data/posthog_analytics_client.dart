import 'package:flutter/foundation.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

import '../domain/analytics_client.dart';
import '../domain/analytics_event.dart';
import 'analytics_config.dart';
import 'analytics_filter.dart';
import 'analytics_prefs.dart';

/// PostHog Cloud EU (#670). The SDK's automatic start is off in Info.plist
/// and the Android manifest, so it runs only once [start] sets it up.
class PostHogAnalyticsClient implements AnalyticsClient {
  PostHogAnalyticsClient({
    required AnalyticsConfig config,
    AnalyticsPrefs prefs = const AnalyticsPrefs(),
    Posthog? posthog,
  }) : _config = config,
       _prefs = prefs,
       _posthog = posthog ?? Posthog();

  final AnalyticsConfig _config;
  final AnalyticsPrefs _prefs;
  final Posthog _posthog;

  /// Calls run one after the other, in the order they were made.
  Future<void> _last = Future.value();
  var _isSetUp = false;
  var _isOn = false;
  var _language = '';

  @override
  String? plan;

  @override
  Future<void> start({required String userId, required String language}) =>
      _run('start', () async {
        _language = language;
        if (!_isSetUp) {
          await _posthog.setup(sdkConfig());
          _isSetUp = true;
        }
        // The SDK remembers an earlier opt-out, over the config's value.
        await _posthog.optIn();
        var id = await _posthog.getDistinctId();
        if (await _prefs.belongsToAnother(userId, id)) {
          await _posthog.reset();
          id = await _posthog.getDistinctId();
        }
        // Without an id to delete later, nothing is sent.
        if (id.isEmpty) {
          await _posthog.optOut();
          return;
        }
        await _prefs.rememberId(userId, id);
        // A native crash's report is built from these, not by our filter.
        await _posthog.register('environment', _config.environment);
        _isOn = true;
      });

  @override
  Future<void> stop() => _run('stop', () async {
    _isOn = false;
    if (_isSetUp) await _posthog.optOut();
  });

  @override
  Future<void> capture(
    AnalyticsEvent event, [
    Map<AnalyticsProperty, Object> properties = const {},
  ]) => _run('capture', () async {
    if (!_isOn) return;
    await _posthog.capture(
      eventName: event.wireName,
      properties: {
        for (final MapEntry(:key, :value) in properties.entries)
          key.wireName: value,
      },
    );
  });

  /// Everything the SDK would collect by itself is off, except crashes.
  @visibleForTesting
  PostHogConfig sdkConfig() {
    final config = PostHogConfig(
      _config.projectToken,
      beforeSend: [
        AnalyticsFilter(
          environment: _config.environment,
          language: () => _language,
          plan: () => plan,
        ).call,
      ],
    );
    // Crash reports, on the same switch (#670). Dart's pass AnalyticsFilter,
    // iOS's own CrashReportFilter.swift; Android has no such filter yet.
    config.errorTrackingConfig
      ..captureFlutterErrors = true
      ..capturePlatformDispatcherErrors = true
      ..captureNativeExceptions = defaultTargetPlatform == TargetPlatform.iOS
      ..exceptionSteps.enabled = false;
    return config
      ..host = AnalyticsConfig.host
      // A person must exist for Delete account to delete the events.
      ..personProfiles = PostHogPersonProfiles.always
      ..sessionReplay = false
      ..surveys = false
      ..preloadFeatureFlags = false
      ..sendFeatureFlagEvent = false
      ..captureApplicationLifecycleEvents = false
      ..capturePushNotificationSubscriptions = false
      ..capturePushNotificationOpened = false
      ..rageClickConfig.enabled = false
      ..disableGeoIp = true;
  }

  Future<void> _run(String name, Future<void> Function() call) =>
      _last = _last.then((_) async {
        try {
          await call();
        } catch (e) {
          debugPrint('analytics $name failed: $e');
        }
      });
}
