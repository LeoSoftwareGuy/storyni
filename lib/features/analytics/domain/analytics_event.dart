/// Every event the app may send to PostHog (#670). Only these pass
/// `AnalyticsFilter`, so a new one starts here and in `docs/analytics.md`.
enum AnalyticsEvent {
  appOpened('app_opened');

  const AnalyticsEvent(this.wireName);

  final String wireName;
}
