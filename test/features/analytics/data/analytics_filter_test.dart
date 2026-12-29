import 'package:flutter_test/flutter_test.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:traviato/features/analytics/data/analytics_filter.dart';

void main() {
  final filter = AnalyticsFilter(
    environment: 'dev',
    language: () => 'ru',
    plan: () => 'pass',
  );

  test('only our events leave the phone', () {
    for (final name in [r'$screen', r'$autocapture', r'$snapshot', 'other']) {
      expect(filter(PostHogEvent(event: name)), isNull, reason: name);
    }
  });

  test('only the listed properties leave the phone', () {
    final sent = filter(
      PostHogEvent(
        event: 'app_opened',
        properties: {
          r'$app_version': '1.2.0',
          r'$device_model': 'iPhone17,2',
          r'$lib': 'posthog-flutter',
          r'$session_id': 's',
          r'$device_name': "Ada's iPhone",
          r'$timezone': 'Asia/Muscat',
          r'$locale': 'ru_RU',
          r'$os_version': '18.1',
          r'$screen_name': '/trip/1',
          'email': 'ada@example.com',
        },
        userProperties: {'email': 'ada@example.com'},
        userPropertiesSetOnce: {'name': 'Ada'},
      ),
    )!;
    expect(sent.properties, {
      r'$app_version': '1.2.0',
      r'$device_model': 'iPhone17,2',
      r'$lib': 'posthog-flutter',
      r'$session_id': 's',
      'environment': 'dev',
    });
    expect(sent.userProperties, {
      'app_language': 'ru',
      'app_version': '1.2.0',
      'device_model': 'iPhone17,2',
      'plan': 'pass',
    });
    expect(sent.userPropertiesSetOnce, isNull);
  });

  test('an event carries only its own properties, and never text', () {
    Map<String, Object> sent(String event, Map<String, Object> properties) =>
        filter(PostHogEvent(event: event, properties: properties))!.properties!;

    expect(
      sent('film_watched_to_end', {
        'film_template': 'sky_story',
        'is_first_film': true,
        'product': 'pro_yearly',
      }),
      {
        'film_template': 'sky_story',
        'is_first_film': true,
        'environment': 'dev',
      },
    );
    for (final text in ['Dinner with Ada', 'ada@example.com', 'Москва']) {
      expect(sent('signup_finished', {'method': text}), {
        'environment': 'dev',
      }, reason: text);
    }
  });
}
