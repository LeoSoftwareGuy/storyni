import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:traviato/core/theme/app_typography.dart';
import 'package:traviato/core/widgets/adaptive_button_pair.dart';
import 'package:traviato/core/widgets/shrink_to_floor_text.dart';
import 'package:traviato/core/widgets/trailing_fade.dart';

const _label = TextStyle(fontSize: 12, letterSpacing: 1);

Widget _sized(double width, Widget child) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: width, child: child),
    ),
  ),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('ShrinkToFloorText.fittedStyle', () {
    test('leaves a label that fits alone', () {
      final r = ShrinkToFloorText.fittedStyle(
        text: 'Plan',
        style: _label,
        maxWidth: 200,
        minFontSize: 9,
      );
      expect(r.fitsOnOneLine, isTrue);
      expect(r.style.fontSize, 12);
    });

    test('tightens tracking before shrinking the size', () {
      // "ВОСПОМИНАНИЯ" at 12px + 1 tracking in the 1em test font is
      // 12×12 + 12 = 156; at 0 tracking it's 144.
      final r = ShrinkToFloorText.fittedStyle(
        text: 'ВОСПОМИНАНИЯ',
        style: _label,
        maxWidth: 150,
        minFontSize: 7.5,
        minLetterSpacing: 0,
      );
      expect(r.fitsOnOneLine, isTrue);
      expect(r.style.letterSpacing, 0);
      expect(r.style.fontSize, 12);
    });

    test('then steps the size down to the floor, never below', () {
      final shrunk = ShrinkToFloorText.fittedStyle(
        text: 'Pakkimisnimekiri',
        style: _label.copyWith(letterSpacing: 0),
        maxWidth: 16 * 10.5,
        minFontSize: 9,
      );
      expect(shrunk.fitsOnOneLine, isTrue);
      expect(shrunk.style.fontSize, 10.5);

      final floor = ShrinkToFloorText.fittedStyle(
        text: 'Pakkimisnimekiri',
        style: _label.copyWith(letterSpacing: 0),
        maxWidth: 60,
        minFontSize: 9,
      );
      expect(floor.fitsOnOneLine, isFalse);
      expect(floor.style.fontSize, 9);
    });
  });

  testWidgets('ShrinkToFloorText wraps at the floor instead of an ellipsis', (
    tester,
  ) async {
    await tester.pumpWidget(
      _sized(
        60,
        const ShrinkToFloorText(
          'Pakkimisnimekiri',
          style: _label,
          minFontSize: 9,
          maxLines: 2,
        ),
      ),
    );
    final text = tester.widget<Text>(find.text('Pakkimisnimekiri'));
    expect(text.maxLines, 2);
    expect(text.overflow, isNot(TextOverflow.ellipsis));
    expect(tester.takeException(), isNull);
  });

  group('ShrinkToFloorText.fitLongestWord (#479)', () {
    // The test font draws every glyph a square of the font size, so the
    // 14-letter word is 14 × size wide.
    const title = 'Путешественник по миру';
    const style = TextStyle(fontSize: 15);

    test('longestWord picks the widest word', () {
      expect(ShrinkToFloorText.longestWord(title), 'Путешественник');
      expect(ShrinkToFloorText.longestWord('one'), 'one');
    });

    testWidgets('shrinks only until the longest word fits, then wraps', (
      tester,
    ) async {
      await tester.pumpWidget(
        _sized(
          170,
          // No ambient tracking, so the sums below are exact.
          const DefaultTextStyle(
            style: TextStyle(letterSpacing: 0),
            child: ShrinkToFloorText(
              title,
              style: style,
              minFontSize: 11,
              maxLines: 3,
              fitLongestWord: true,
            ),
          ),
        ),
      );
      final text = tester.widget<Text>(find.text(title));
      // 14 × 12 = 168 fits 170; 14 × 12.5 doesn't.
      expect(text.style!.fontSize, 12);
      expect(text.softWrap, isTrue);
      expect(text.maxLines, 3);
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps its size when the longest word already fits', (
      tester,
    ) async {
      await tester.pumpWidget(
        _sized(
          300,
          const ShrinkToFloorText(
            title,
            style: style,
            minFontSize: 11,
            maxLines: 3,
            fitLongestWord: true,
          ),
        ),
      );
      final text = tester.widget<Text>(find.text(title));
      expect(text.style!.fontSize, 15);
      // The whole title (22 × 15) is wider than 300: it wraps, never shrinks.
      expect(text.softWrap, isTrue);
    });
  });

  testWidgets('ShrinkToFloorText measures with the ambient text style (#479)', (
    tester,
  ) async {
    // The theme adds 1 px tracking: "Путешественник" at 15 is 14 × 16 =
    // 224 wide drawn, though 210 measured bare — so 215 must shrink it.
    const word = 'Путешественник';
    await tester.pumpWidget(
      _sized(
        215,
        const DefaultTextStyle(
          style: TextStyle(letterSpacing: 1),
          child: ShrinkToFloorText(
            word,
            style: TextStyle(fontSize: 15),
            minFontSize: 11,
            maxLines: 3,
            fitLongestWord: true,
          ),
        ),
      ),
    );
    final size = tester.widget<Text>(find.text(word)).style!.fontSize!;
    expect(size, lessThan(15));
    expect(tester.getSize(find.text(word)).height, lessThan(15 * 2));
  });

  group('AdaptiveButtonPair (frame 4b)', () {
    Widget pair(String primary, String secondary) => AdaptiveButtonPair(
      primaryLabel: primary,
      secondaryLabel: secondary,
      labelStyle: const TextStyle(fontSize: 15),
      primary: ElevatedButton(onPressed: () {}, child: Text(primary)),
      secondary: OutlinedButton(onPressed: () {}, child: Text(secondary)),
    );

    testWidgets('sits side by side when both labels fit at half width', (
      tester,
    ) async {
      await tester.pumpWidget(_sized(328, pair('Done', 'Cancel')));
      expect(
        find.byKey(const Key('adaptive-button-pair-row')),
        findsOneWidget,
      );
      // Primary on the right by default.
      expect(
        tester.getCenter(find.text('Done')).dx,
        greaterThan(tester.getCenter(find.text('Cancel')).dx),
      );
    });

    testWidgets('stacks, primary on top, when a label overflows half width', (
      tester,
    ) async {
      await tester.pumpWidget(
        _sized(328, pair('Kinnita fotod kaardile', 'Mitte praegu')),
      );
      expect(
        find.byKey(const Key('adaptive-button-pair-stacked')),
        findsOneWidget,
      );
      expect(
        tester.getCenter(find.text('Kinnita fotod kaardile')).dy,
        lessThan(tester.getCenter(find.text('Mitte praegu')).dy),
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('TrailingFade masks the row without changing its layout', (
    tester,
  ) async {
    await tester.pumpWidget(
      _sized(
        200,
        const TrailingFade(child: SizedBox(height: 30, width: 200)),
      ),
    );
    expect(find.byType(ShaderMask), findsOneWidget);
    expect(tester.getSize(find.byType(TrailingFade)), const Size(200, 30));
  });

  test('eyebrow tracking drops to .08em in Russian', () {
    AppTypography.useLocale(const Locale('en'));
    expect(AppTypography.eyebrowTracking(9.5), closeTo(1.3, 1e-9));
    for (final code in ['ru']) {
      AppTypography.useLocale(Locale(code));
      expect(AppTypography.eyebrowTracking(10), closeTo(.8, 1e-9));
    }
    AppTypography.useLocale(const Locale('en'));
  });
}
