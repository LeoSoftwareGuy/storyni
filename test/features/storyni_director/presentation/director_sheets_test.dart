import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/storyni_director/presentation/widgets/director_painter.dart';
import 'package:traviato/features/storyni_director/presentation/widgets/director_sheet_frame.dart';
import 'package:traviato/features/storyni_director/presentation/widgets/director_turn_on_sheet.dart';

import '../../../helpers/localized_app.dart';

void main() {
  bool? result;

  Future<void> open(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    double width = 390,
    double height = 844,
    double textScale = 1,
    bool reduceMotion = true,
  }) async {
    result = null;
    setScreenSize(tester, width: width, height: height);
    await tester.pumpWidget(
      localizedApp(
        locale: locale,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  result = await DirectorTurnOnSheet.show(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: reduceMotion,
      );
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pump();
    await tester.tap(find.text('open'));
    // Not pumpAndSettle: the animation loops.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('it says what is sent and names Claude and Anthropic', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Your film needs the Storyni Director'), findsOneWidget);
    expect(
      find.text(
        'Powered by Claude, an AI by Anthropic. Turn it off anytime in '
        'Profile.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Only small copies'), findsOneWidget);
  });

  testWidgets('Turn on says yes; Cancel, × and the scrim say no', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('director-turn-on')));
    await settle(tester);
    expect(result, isTrue);

    for (final key in ['director-cancel', 'director-sheet-close']) {
      await open(tester);
      await tester.tap(find.byKey(Key(key)));
      await settle(tester);
      expect(result, isFalse, reason: key);
    }

    await open(tester);
    await tester.tapAt(const Offset(195, 20));
    await settle(tester);
    expect(result, isFalse);
  });

  testWidgets('What exactly is sent lists it all, then goes back', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('director-sent-link')));
    await settle(tester);
    for (final row in [
      'Small copies of its photos',
      'Its notes and captions',
      'Its name, places, dates and times',
      'Its vibes and day titles',
      'Your name and email',
      'Your contacts',
      'Your other memories',
    ]) {
      expect(find.text(row), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('director-sent-got-it')));
    await settle(tester);
    expect(find.text('Your contacts'), findsNothing);
    expect(find.byKey(const Key('director-turn-on')), findsOneWidget);
    expect(result, isNull);
  });

  testWidgets('the animation plays, and holds still with Reduce Motion', (
    tester,
  ) async {
    DirectorPainter painter() =>
        tester
                .widget<CustomPaint>(
                  find.byWidgetPredicate(
                    (w) => w is CustomPaint && w.painter is DirectorPainter,
                  ),
                )
                .painter!
            as DirectorPainter;
    await open(tester);
    expect(painter().time, isNull);
    await tester.tap(find.byKey(const Key('director-cancel')));
    await settle(tester);

    await open(tester, reduceMotion: false);
    final before = painter().time!.value;
    await tester.pump(const Duration(seconds: 1));
    expect(painter().time!.value, greaterThan(before));
    expect(
      find.bySemanticsLabel(RegExp('^Example: loose photos')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  for (final locale in const [Locale('en'), Locale('ru')]) {
    testWidgets('${locale.languageCode}: on an iPhone SE at the largest text '
        'both buttons stay on screen and all of it can be reached', (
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
      expect(
        tester.getTopLeft(find.byType(DirectorSheetFrame)).dy,
        greaterThanOrEqualTo(DirectorSheetFrame.topGap),
      );
      for (final key in ['director-turn-on', 'director-cancel']) {
        expect(find.byKey(Key(key)).hitTestable(), findsOneWidget);
        expect(tester.getBottomLeft(find.byKey(Key(key))).dy, lessThan(667));
      }
      final link = find.byKey(const Key('director-sent-link'));
      await tester.ensureVisible(link);
      await tester.pump();
      await tester.tap(link);
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('director-sent-got-it')), findsOneWidget);
    });
  }
}
