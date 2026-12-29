import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/director_onboarding_controller.dart';
import 'package:traviato/features/storyni_director/presentation/pages/meet_director_page.dart';
import 'package:traviato/features/storyni_director/presentation/widgets/director_balloon.dart';
import 'package:traviato/features/storyni_director/presentation/widgets/director_stage.dart';

import '../../../helpers/localized_app.dart';

class _FakeOnboarding extends DirectorOnboardingController {
  final answers = <bool>[];

  @override
  DirectorOnboarding build() => DirectorOnboarding.ask;

  @override
  void answer({required bool enabled}) => answers.add(enabled);
}

void main() {
  late _FakeOnboarding onboarding;

  Future<void> open(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    double width = 390,
    double height = 844,
    double textScale = 1,
  }) async {
    onboarding = _FakeOnboarding();
    setScreenSize(tester, width: width, height: height);
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          directorOnboardingControllerProvider.overrideWith(() => onboarding),
        ],
        child: localizedApp(locale: locale, home: const MeetDirectorPage()),
      ),
    );
    await tester.pump();
  }

  testWidgets('it names Claude and Anthropic, and both answers count', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Meet the\nStoryni Director'), findsOneWidget);
    expect(find.text('Never used to train AI.'), findsOneWidget);
    expect(find.textContaining('Claude, an AI by Anthropic'), findsOneWidget);
    expect(find.byType(DirectorBalloon), findsOneWidget);

    await tester.tap(find.byKey(const Key('meet-director-not-now')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('meet-director-turn-on')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(onboarding.answers, [false, true]);
  });

  testWidgets('What exactly is sent opens over it', (tester) async {
    await open(tester);
    // The test font is wider than the app's, so the body scrolls here.
    await tester.ensureVisible(find.byKey(const Key('director-sent-link')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('director-sent-link')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('director-sent-got-it')), findsOneWidget);
    expect(onboarding.answers, isEmpty);
  });

  for (final locale in const [Locale('en'), Locale('ru')]) {
    testWidgets('${locale.languageCode}: at the largest text on an iPhone SE '
        'both answers stay on screen and the link can be reached', (
      tester,
    ) async {
      await open(
        tester,
        locale: locale,
        width: 375,
        height: 667,
        textScale: 1.35,
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(DirectorBalloon), findsNothing);
      expect(
        tester.getSize(find.byType(DirectorStage)).height,
        greaterThanOrEqualTo(132),
      );
      for (final key in ['meet-director-turn-on', 'meet-director-not-now']) {
        expect(find.byKey(Key(key)).hitTestable(), findsOneWidget);
        expect(tester.getBottomLeft(find.byKey(Key(key))).dy, lessThan(667));
      }
      final link = find.byKey(const Key('director-sent-link'));
      await tester.ensureVisible(link);
      await tester.pump();
      expect(link.hitTestable(), findsOneWidget);
    });
  }
}
