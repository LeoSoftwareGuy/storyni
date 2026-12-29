import 'package:traviato/features/analytics/domain/analytics_client.dart';
import 'package:traviato/features/analytics/domain/analytics_event.dart';

/// Records what the app asks of analytics, in order.
class FakeAnalyticsClient implements AnalyticsClient {
  final calls = <String>[];

  @override
  Future<void> start({
    required String userId,
    required String language,
  }) async => calls.add('start $userId $language');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> capture(AnalyticsEvent event) async => calls.add(event.wireName);
}
