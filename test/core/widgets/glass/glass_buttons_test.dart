import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:traviato/core/theme/app_colors.dart';
import 'package:traviato/core/theme/app_glass.dart';
import 'package:traviato/core/widgets/glass/glass_icon_button.dart';
import 'package:traviato/core/widgets/glass/glass_scope.dart';
import 'package:traviato/core/widgets/glass/glass_surface.dart';
import 'package:traviato/core/widgets/glass/glass_text_button.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget button, {
  bool blur = true,
  bool reduceMotion = false,
  double textScale = 1,
}) => tester.pumpWidget(
  MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        disableAnimations: reduceMotion,
        textScaler: TextScaler.linear(textScale),
      ),
      child: GlassScope(
        blur: blur,
        child: Center(child: button),
      ),
    ),
  ),
);

GlassLook _look(WidgetTester tester) =>
    tester.widget<GlassSurface>(find.byType(GlassSurface)).look;

double _scale(WidgetTester tester) =>
    tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

bool _blurs(WidgetTester tester) =>
    tester.widget<BackdropFilter>(find.byType(BackdropFilter)).enabled;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('GlassIconButton', () {
    testWidgets('is a 44 pt target that taps', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        GlassIconButton.back(semanticLabel: 'Back', onPressed: () => taps++),
      );
      expect(
        tester.getSize(find.byType(GlassIconButton)),
        const Size.square(44),
      );
      // The corner of the box counts too.
      await tester.tapAt(
        tester.getTopLeft(find.byType(GlassIconButton)) + const Offset(2, 2),
      );
      expect(taps, 1);
    });

    testWidgets('announces its label, and that it is disabled', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        GlassIconButton.more(semanticLabel: 'More', onPressed: () {}),
      );
      expect(
        tester.getSemantics(find.byType(GlassIconButton)),
        matchesSemantics(
          label: 'More',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      await _pump(
        tester,
        const GlassIconButton.more(semanticLabel: 'More', onPressed: null),
      );
      expect(
        tester.getSemantics(find.byType(GlassIconButton)),
        matchesSemantics(label: 'More', isButton: true, hasEnabledState: true),
      );
      handle.dispose();
    });

    testWidgets('press: the pressed look and scale, then back', (tester) async {
      await _pump(
        tester,
        GlassIconButton.close(semanticLabel: 'Close', onPressed: () {}),
      );
      final rest = _look(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(GlassIconButton)),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(_scale(tester), .94);
      expect(_look(tester).fills.length, greaterThan(rest.fills.length));
      expect(_look(tester).bottomEdge, isNull);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_scale(tester), 1);
      expect(_look(tester).fills, rest.fills);
    });

    testWidgets('disabled: dim icon, no shadow, no press', (tester) async {
      await _pump(
        tester,
        const GlassIconButton(
          icon: Icon(Icons.delete_outline),
          semanticLabel: 'Delete',
          onPressed: null,
        ),
      );
      final icon = IconTheme.of(tester.element(find.byType(Icon)));
      expect(icon.size, 20);
      expect(icon.color!.a, closeTo(.38, .01));
      expect(_look(tester).shadows, isEmpty);
      await tester.startGesture(tester.getCenter(find.byType(Icon)));
      await tester.pump(const Duration(milliseconds: 150));
      expect(_scale(tester), 1);
    });
  });

  group('GlassTextButton', () {
    testWidgets('is 44 high, at least 64 wide, and hugs its label', (
      tester,
    ) async {
      await _pump(tester, GlassTextButton(label: 'I', onPressed: () {}));
      expect(tester.getSize(find.byType(GlassTextButton)), const Size(64, 44));

      await _pump(
        tester,
        GlassTextButton(label: 'Сохранить', onPressed: () {}),
      );
      final label = tester.getSize(find.text('Сохранить')).width;
      expect(
        tester.getSize(find.byType(GlassTextButton)).width,
        closeTo(label + 36, .1),
      );
    });

    testWidgets('grows with larger text, never cutting the label', (
      tester,
    ) async {
      await _pump(tester, GlassTextButton(label: 'Изменить', onPressed: () {}));
      final normal = tester.getSize(find.byType(GlassTextButton));
      await _pump(
        tester,
        GlassTextButton(label: 'Изменить', onPressed: () {}),
        textScale: 1.35,
      );
      final large = tester.getSize(find.byType(GlassTextButton));
      expect(large.width, greaterThan(normal.width));
      expect(large.height, 44);
      expect(tester.getSize(find.text('Изменить')).height, lessThan(44));
      expect(tester.takeException(), isNull);
    });

    testWidgets('primary is amber-tinted, secondary is not', (tester) async {
      await _pump(
        tester,
        GlassTextButton(label: 'Done', isPrimary: true, onPressed: () {}),
      );
      expect(
        _look(tester).fills,
        contains(AppColors.tint(AppColors.primary, .26)),
      );
      expect(
        tester.widget<Text>(find.text('Done')).style!.fontWeight,
        FontWeight.w600,
      );
      await _pump(tester, GlassTextButton(label: 'Cancel', onPressed: () {}));
      expect(_look(tester).fills, hasLength(1));
      expect(
        tester.widget<Text>(find.text('Cancel')).style!.color,
        AppGlass.labelSecondary,
      );
    });

    testWidgets('a disabled label is at 38 %, on glass and on paper', (
      tester,
    ) async {
      for (final surface in GlassSurfaceKind.values) {
        for (final isPrimary in [true, false]) {
          await _pump(
            tester,
            GlassTextButton(
              label: 'Done',
              isPrimary: isPrimary,
              surface: surface,
              onPressed: null,
            ),
          );
          expect(
            tester.widget<Text>(find.text('Done')).style!.color!.a,
            closeTo(.38, .001),
          );
        }
      }
    });

    testWidgets('large is 56 high; small is 36 with a 44 target', (
      tester,
    ) async {
      await _pump(
        tester,
        GlassTextButton(
          label: 'Slideshow',
          size: GlassTextButtonSize.large,
          onPressed: () {},
        ),
      );
      expect(tester.getSize(find.byType(GlassTextButton)).height, 56);
      await _pump(
        tester,
        GlassTextButton(
          label: 'EN ▾',
          size: GlassTextButtonSize.small,
          surface: GlassSurfaceKind.paper,
          onPressed: () {},
        ),
      );
      expect(tester.getSize(find.byType(GlassSurface)).height, 36);
      expect(tester.getSize(find.byType(GlassTextButton)).height, 44);
    });
  });

  group('blur', () {
    testWidgets('glass blurs; the fallback is solid, same size', (
      tester,
    ) async {
      final button = GlassTextButton(label: 'Edit', onPressed: () {});
      await _pump(tester, button);
      expect(_blurs(tester), isTrue);
      final size = tester.getSize(find.byType(GlassTextButton));
      expect(_look(tester).fills.first.a, closeTo(.60, .01));

      await _pump(tester, button, blur: false);
      expect(_blurs(tester), isFalse);
      expect(_look(tester).fills.first.a, closeTo(.94, .01));
      expect(_look(tester).sheen, isNotNull);
      expect(tester.getSize(find.byType(GlassTextButton)), size);
    });

    testWidgets('paper never blurs', (tester) async {
      await _pump(
        tester,
        GlassTextButton(
          label: 'Done',
          isPrimary: true,
          surface: GlassSurfaceKind.paper,
          onPressed: () {},
        ),
      );
      expect(_blurs(tester), isFalse);
      expect(
        tester.widget<Text>(find.text('Done')).style!.color,
        AppGlass.paperLabelPrimary,
      );
    });
  });

  testWidgets('Reduce Motion: the press has no animation', (tester) async {
    await _pump(
      tester,
      GlassTextButton(label: 'Done', onPressed: () {}),
      reduceMotion: true,
    );
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).duration,
      Duration.zero,
    );
  });
}
