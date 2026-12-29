import 'package:traviato/features/analytics/domain/analytics_client.dart';
import 'package:traviato/features/analytics/domain/analytics_event.dart';
import 'package:traviato/features/analytics/presentation/controllers/analytics_consent_controller.dart';

/// An event as text: `purchase_completed product=film_pass_1`.
String describeEvent(
  AnalyticsEvent event, [
  Map<AnalyticsProperty, Object> properties = const {},
]) => [
  event.wireName,
  for (final MapEntry(:key, :value) in properties.entries)
    '${key.wireName}=$value',
].join(' ');

/// Records what the app asks of analytics, in order.
class FakeAnalyticsClient implements AnalyticsClient {
  final calls = <String>[];

  @override
  String? plan;

  @override
  Future<void> start({
    required String userId,
    required String language,
  }) async => calls.add('start $userId $language');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> capture(
    AnalyticsEvent event, [
    Map<AnalyticsProperty, Object> properties = const {},
  ]) async => calls.add(describeEvent(event, properties));
}

/// Analytics allowed: records what a screen tracks.
class RecordingAnalytics extends AnalyticsConsentController {
  final tracked = <String>[];

  @override
  AnalyticsConsent build() => AnalyticsConsent.allowed;

  @override
  void track(
    AnalyticsEvent event, [
    Map<AnalyticsProperty, Object> properties = const {},
  ]) {
    for (final property in properties.keys) {
      if (!event.properties.contains(property)) {
        throw StateError('${event.wireName} may not carry $property');
      }
    }
    tracked.add(describeEvent(event, properties));
  }
}
