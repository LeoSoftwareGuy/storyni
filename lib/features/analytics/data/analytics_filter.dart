import 'package:posthog_flutter/posthog_flutter.dart';

import '../domain/analytics_event.dart';
import 'crash_report_filter.dart';

/// The last step before an event leaves the phone (#670): only our own
/// events and crash reports, and only the properties listed here. The SDK adds many more by
/// itself (time zone, locale, screen size, network…); they are dropped.
class AnalyticsFilter {
  const AnalyticsFilter({required this.environment, required this.language});

  final String environment;
  final String Function() language;

  static final _events = {for (final e in AnalyticsEvent.values) e.wireName};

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
    if (!isCrash && !_events.contains(event.event)) return null;
    final built = event.properties ?? const <String, Object>{};
    return event
      ..properties = {
        for (final MapEntry(:key, :value) in built.entries)
          if (_sdkProperties.contains(key)) key: value,
        if (isCrash) ...CrashReportFilter.call(built),
        'environment': environment,
      }
      ..userProperties = {
        'app_language': language(),
        'app_version': ?built[r'$app_version'],
        'device_model': ?built[r'$device_model'],
      }
      ..userPropertiesSetOnce = null;
  }
}
