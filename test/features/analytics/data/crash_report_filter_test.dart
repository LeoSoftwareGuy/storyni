import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:posthog_flutter/src/error_tracking/dart_exception_processor.dart';
import 'package:traviato/features/analytics/data/analytics_filter.dart';

void main() {
  final filter = AnalyticsFilter(
    environment: 'dev',
    language: () => 'en',
    plan: () => null,
  );
  const secret = 'Dinner with Ada in Muscat';

  /// The report the SDK builds for [error], as our filter sends it.
  Map<String, Object> sent(Object error) => filter(
    PostHogEvent(
      event: r'$exception',
      properties: {
        ...DartExceptionProcessor.processException(
          error: error,
          stackTrace: StackTrace.current,
          properties: {
            'flutter_error_details': {'context': secret, 'information': secret},
          },
        ).cast<String, Object>(),
        r'$exception_steps': [
          {'message': secret},
        ],
        r'$app_version': '1.2.0',
      },
    ),
  )!.properties!;

  test('no user text leaves the phone in a crash report', () {
    for (final error in [
      StateError(secret),
      const FormatException('bad', secret),
      Exception(secret),
      secret,
      _Wrapped(StateError(secret)),
    ]) {
      expect(jsonEncode(sent(error)), isNot(contains('Ada')));
    }
  });

  test('the type and the stack trace are kept', () {
    final report = sent(StateError(secret));
    final error = (report[r'$exception_list']! as List).single as Map;
    expect(error['type'], 'StateError');
    final frames = (error['stacktrace'] as Map)['frames'] as List;
    expect(
      frames.map((f) => (f as Map)['filename']),
      contains('crash_report_filter_test.dart'),
    );
    expect(report['environment'], 'dev');
    expect(report[r'$app_version'], '1.2.0');
  });

  test('every cause is filtered too', () {
    final errors = sent(_Wrapped(StateError(secret)))[r'$exception_list']!;
    expect((errors as List).map((e) => (e as Map)['type']), [
      '_Wrapped',
      'StateError',
    ]);
  });

  test('a type that is not a name in code is not sent', () {
    final report = filter(
      PostHogEvent(
        event: r'$exception',
        properties: {
          r'$exception_list': [
            {'type': secret, 'value': secret},
          ],
        },
      ),
    )!;
    expect((report.properties![r'$exception_list']! as List).single, {
      'type': 'Error',
      'value': 'message not sent',
    });
  });
}

class _Wrapped implements Exception {
  const _Wrapped(this.cause);
  final Object cause;
}
