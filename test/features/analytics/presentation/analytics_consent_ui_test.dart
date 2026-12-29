import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/analytics/presentation/controllers/analytics_consent_controller.dart';
import 'package:traviato/features/analytics/presentation/pages/analytics_consent_page.dart';
import 'package:traviato/features/analytics/presentation/widgets/analytics_settings_row.dart';

import '../../../helpers/localized_app.dart';

class _FakeConsent extends AnalyticsConsentController {
  _FakeConsent(this.initial);

  final AnalyticsConsent initial;
  final answers = <bool>[];

  @override
  AnalyticsConsent build() => initial;

  @override
  void answer({required bool allowed}) {
    answers.add(allowed);
    state = allowed ? AnalyticsConsent.allowed : AnalyticsConsent.declined;
  }
}

void main() {
  late _FakeConsent consent;

  Future<void> open(
    WidgetTester tester,
    Widget home, {
    AnalyticsConsent initial = AnalyticsConsent.notAsked,
    Locale locale = const Locale('en'),
  }) async {
    consent = _FakeConsent(initial);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          analyticsConsentControllerProvider.overrideWith(() => consent),
        ],
        child: localizedApp(locale: locale, home: home),
      ),
    );
    await tester.pump();
  }

  testWidgets('both answers count and have one size', (tester) async {
    setScreenSize(tester, width: 390, height: 844);
    await open(tester, const AnalyticsConsentPage());
    expect(find.text('Help improve\nStoryni'), findsOneWidget);
    final allow = find.byKey(const Key('analytics-allow'));
    final notNow = find.byKey(const Key('analytics-not-now'));
    expect(tester.getSize(allow), tester.getSize(notNow));
    await tester.tap(notNow);
    await tester.tap(allow);
    expect(consent.answers, [false, true]);
    await tester.pump(const Duration(milliseconds: 300));
  });

  for (final locale in [const Locale('en'), const Locale('ru')]) {
    testWidgets('fits a small phone with large text ($locale)', (tester) async {
      setScreenSize(tester, width: 320, height: 568);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await open(tester, const AnalyticsConsentPage(), locale: locale);
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.byKey(const Key('analytics-not-now'))).bottom,
        lessThanOrEqualTo(568),
      );
    });
  }

  testWidgets('the Profile switch shows and changes the answer', (
    tester,
  ) async {
    const row = Scaffold(body: AnalyticsSettingsRow());
    await open(tester, row, initial: AnalyticsConsent.allowed);
    final toggle = find.byKey(const Key('settings-analytics-switch'));
    expect(tester.widget<Switch>(toggle).value, isTrue);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(consent.answers, [false]);
    expect(tester.widget<Switch>(toggle).value, isFalse);
  });

  testWidgets('no switch in a build without analytics', (tester) async {
    await open(
      tester,
      const Scaffold(body: AnalyticsSettingsRow()),
      initial: AnalyticsConsent.unavailable,
    );
    expect(find.byType(Switch), findsNothing);
  });
}
