import 'package:flutter/foundation.dart';

import '../../../core/config/film_debug_flags.dart';

/// Where analytics go, or null when this build sends none (#670).
class AnalyticsConfig {
  const AnalyticsConfig({required this.projectToken, required this.isDev});

  static const host = 'https://eu.i.posthog.com';
  static const envKey = 'POSTHOG_API_KEY';

  /// Turns analytics on in a debug or PLAN_INSPECTOR build, tagged
  /// `environment=dev`. An App Store archive built with it is refused
  /// (`ios/scripts/check_release_flags.sh`).
  static const isDevAnalytics = bool.fromEnvironment('ANALYTICS_DEV');

  /// The project's public, write-only token.
  final String projectToken;
  final bool isDev;

  String get environment => isDev ? 'dev' : 'production';

  static AnalyticsConfig? fromEnv(
    Map<String, String> env, {
    bool isDevBuild = hasPlanInspector || kProfileMode,
    bool devAnalytics = isDevAnalytics,
  }) {
    final token = env[envKey]?.trim() ?? '';
    if (token.isEmpty) return null;
    if (isDevBuild && !devAnalytics) return null;
    return AnalyticsConfig(
      projectToken: token,
      isDev: isDevBuild || devAnalytics,
    );
  }
}
