import 'analytics_event.dart';

/// Sends analytics, for one signed-in user who allowed it (#670). Nothing is
/// sent, and the service isn't even started, before [start]. Never throws:
/// analytics must not break the app.
abstract interface class AnalyticsClient {
  /// Starts sending for [userId], who said yes. The id sent is random and
  /// never the user's.
  Future<void> start({required String userId, required String language});

  /// Stops sending. Safe when it was never started.
  Future<void> stop();

  /// Ignored unless started.
  Future<void> capture(
    AnalyticsEvent event, [
    Map<AnalyticsProperty, Object> properties,
  ]);

  /// The user's plan, sent with later events: `free`, `pass` or `pro`. Null
  /// when it isn't known.
  set plan(String? plan);
}
