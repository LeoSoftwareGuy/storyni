import 'package:posthog_flutter/posthog_flutter.dart';

import '../domain/analytics_event.dart';
import 'crash_report_filter.dart';

/// The last step before an event leaves the phone (#670): only our own
/// events and crash reports, and only the properties listed here. The SDK adds many more by
/// itself (time zone, locale, screen size, network…); they are dropped.
class AnalyticsFilter {
  const AnalyticsFilter({
    required this.environment,
    required this.language,
    required this.plan,
  });

  final String environment;
  final String Function() language;
  final String? Function() plan;

  static final _events = {
    for (final event in AnalyticsEvent.values)
      event.wireName: {for (final p in event.properties) p.wireName},
  };

  /// A name from the code, such as `sky_story`. Text a user wrote rarely
  /// looks like one, and none should ever get here.
  static final _codeName = RegExp(r'^[a-z0-9_]{1,30}$');

  /// The SDK's own properties that are kept.
  static const _sdkProperties = {
    r'$app_version',
    r'$device_model',
    r'$lib',
    r'$lib_version',
    r'$process_person_profile',
    r'$session_id',
  };

  PostHogEvent? call(PostHogEvent event) {
    final isCrash = event.event == CrashReportFilter.eventName;
    final own = _events[event.event];
    if (!isCrash && own == null) return null;
    final built = event.properties ?? const <String, Object>{};
    return event
      ..properties = {
        for (final MapEntry(:key, :value) in built.entries)
          if (_sdkProperties.contains(key) ||
              ((own?.contains(key) ?? false) && _isPlain(value)))
            key: value,
        if (isCrash) ...CrashReportFilter.call(built),
        'environment': environment,
      }
      ..userProperties = {
        'app_language': language(),
        'app_version': ?built[r'$app_version'],
        'device_model': ?built[r'$device_model'],
        'plan': ?plan(),
      }
      ..userPropertiesSetOnce = null;
  }

  static bool _isPlain(Object value) =>
      value is bool ||
      value is int ||
      (value is String && _codeName.hasMatch(value));
}
