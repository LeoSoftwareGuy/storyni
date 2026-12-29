import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/analytics/presentation/controllers/analytics_consent_controller.dart';
import 'package:traviato/features/storyni_director/domain/entities/storyni_director_answer.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';
import 'package:traviato/features/storyni_director/presentation/widgets/director_profile_section.dart';

import '../../../helpers/localized_app.dart';
import '../../analytics/fakes/fake_analytics_client.dart';
import '../fakes/fake_storyni_director_controller.dart';

class _FailsOnce extends FakeStoryniDirectorController {
  var _reads = 0;

  @override
  Future<StoryniDirectorAnswer?> build() async =>
      _reads++ == 0 ? throw const NetworkFailure() : super.build();
}

void main() {
  late RecordingAnalytics analytics;

  Future<void> open(
    WidgetTester tester,
    FakeStoryniDirectorController director,
  ) async {
    setScreenSize(tester, width: 375, height: 667);
    analytics = RecordingAnalytics();
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          storyniDirectorControllerProvider.overrideWith(() => director),
          analyticsConsentControllerProvider.overrideWith(() => analytics),
        ],
        child: localizedApp(
          locale: const Locale('en'),
          home: const Scaffold(body: DirectorProfileSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final toggle = find.byKey(const Key('profile-director-switch'));
  bool isOn(WidgetTester tester) => tester.widget<Switch>(toggle).value;

  testWidgets('off asks first; Keep it on and a tap outside change nothing', (
    tester,
  ) async {
    final director = FakeStoryniDirectorController();
    await open(tester, director);
    expect(isOn(tester), isTrue);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('Turn off the\nStoryni Director?'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('director-off-keep'))),
      tester.getSize(find.byKey(const Key('director-off-confirm'))),
    );
    await tester.tap(find.byKey(const Key('director-off-keep')));
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(director.answers, isEmpty);
    expect(isOn(tester), isTrue);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('director-off-confirm')));
    await tester.pumpAndSettle();
    expect(director.answers, [false]);
    expect(analytics.tracked, ['director_turned_off']);
    expect(isOn(tester), isFalse);
  });

  testWidgets('on opens the sheet with its own title', (tester) async {
    final director = FakeStoryniDirectorController(enabled: false);
    await open(tester, director);
    expect(isOn(tester), isFalse);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('Turn on the Storyni Director'), findsOneWidget);
    await tester.tap(find.byKey(const Key('director-cancel')));
    await tester.pumpAndSettle();
    expect(isOn(tester), isFalse);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('director-turn-on')));
    await tester.pumpAndSettle();
    expect(director.answers, [true]);
    expect(analytics.tracked, ['director_turned_on source=profile']);
    expect(isOn(tester), isTrue);
  });

  testWidgets('an answer that cannot be read is never shown as off', (
    tester,
  ) async {
    await open(tester, _FailsOnce());
    expect(toggle, findsNothing);
    await tester.tap(find.byKey(const Key('profile-director-retry')));
    await tester.pumpAndSettle();
    expect(isOn(tester), isTrue);
  });
}
