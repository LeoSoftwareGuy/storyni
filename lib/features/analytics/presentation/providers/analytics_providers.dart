import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/analytics_config.dart';
import '../../data/analytics_prefs.dart';
import '../../data/posthog_analytics_client.dart';
import '../../domain/analytics_client.dart';

part 'analytics_providers.g.dart';

/// Null when this build sends no analytics (#670): no `POSTHOG_API_KEY`, or
/// a debug, profile or PLAN_INSPECTOR build without `ANALYTICS_DEV`.
@Riverpod(keepAlive: true)
AnalyticsClient? analyticsClient(Ref ref) {
  final config = AnalyticsConfig.fromEnv(
    dotenv.isInitialized ? dotenv.env : const {},
  );
  return config == null ? null : PostHogAnalyticsClient(config: config);
}

@Riverpod(keepAlive: true)
AnalyticsPrefs analyticsPrefs(Ref ref) => const AnalyticsPrefs();
