import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/analytics/data/analytics_config.dart';

void main() {
  AnalyticsConfig? config(
    String? token, {
    bool isDevBuild = false,
    bool devAnalytics = false,
  }) => AnalyticsConfig.fromEnv(
    {'POSTHOG_API_KEY': ?token},
    isDevBuild: isDevBuild,
    devAnalytics: devAnalytics,
  );

  test('no key, no analytics', () {
    expect(config(null), isNull);
    expect(config('  '), isNull);
  });

  test('a release build sends as production', () {
    expect(config('phc_x')?.environment, 'production');
  });

  test('a dev build sends nothing, or tagged as dev when asked to', () {
    expect(config('phc_x', isDevBuild: true), isNull);
    expect(
      config('phc_x', isDevBuild: true, devAnalytics: true)?.environment,
      'dev',
    );
    expect(config('phc_x', devAnalytics: true)?.environment, 'dev');
  });
}
