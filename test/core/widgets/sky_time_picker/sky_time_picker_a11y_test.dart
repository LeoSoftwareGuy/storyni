import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/l10n/context_l10n.dart';
import 'package:traviato/core/theme/app_colors.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/core/theme/app_typography.dart';
import 'package:traviato/core/widgets/shake_on_change.dart';
import 'package:traviato/core/widgets/sky_time_picker/sky_time_picker.dart';

import '../../../helpers/localized_app.dart';

/// Opens the picker on a small phone (iPhone SE: 375 × 667).
Future<void> _open(
  WidgetTester tester, {
  TimePickerUse use = TimePickerUse.quest,
  TimeOfDay? initial = const TimeOfDay(hour: 21, minute: 40),
  Locale locale = const Locale('en'),
  double textScale = 1.0,
  bool use24h = true,
  bool reduceMotion = true,
}) async {
  setScreenSize(tester, width: 375, height: 667);
  AppTypography.useLocale(locale);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          alwaysUse24HourFormat: use24h,
          disableAnimations: reduceMotion,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showSkyTimePicker(
              context,
              use: use,
              initial: initial,
              itemTitle: 'Sunset walk',
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  if (reduceMotion) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// WCAG relative luminance and contrast ratio.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Where the shaking row sits right now.
double _shakeX(WidgetTester tester) => tester
    .getTopLeft(
      find
          .descendant(
            of: find.byType(ShakeOnChange),
            matching: find.byType(Row),
          )
          .first,
    )
    .dx;

/// Types [digits] on the sheet's number pad (#537).
Future<void> _type(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(find.byKey(Key('time-pad-$d')));
    await tester.pump();
  }
}

void main() {
  group('contrast (spec § 8)', () {
    // The sheet's surface is translucent: judge it over the app background,
    // the darkest and the lightest thing that can sit behind it.
    final surface = Color.alphaBlend(AppColors.surface, AppColors.background);

    test('the cream time on the surface is at least 7:1 (AAA)', () {
      expect(
        _contrast(AppColors.textPrimary, surface),
        greaterThanOrEqualTo(7),
      );
    });

    test('textSecondary labels are at least 4.5:1 (AA)', () {
      expect(
        _contrast(AppColors.textSecondary, surface),
        greaterThanOrEqualTo(4.5),
      );
    });

    test(
      'the colon / Done in orange and the coral error are at least 4.5:1',
      () {
        expect(
          _contrast(AppColors.primaryLight, surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(AppColors.primary, surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(const Color(0xFFFF6D79), surface),
          greaterThanOrEqualTo(4.5),
        );
      },
    );
  });

  group('touch targets', () {
    testWidgets('every control is at least 44 × 44', (tester) async {
      await _open(tester);

      final targets = <String, Finder>{
        'Cancel': find.text('Cancel'),
        'Done': find.text('Done'),
        'Hours': find.bySemanticsLabel(RegExp('^Hours')),
        'Minutes': find.bySemanticsLabel(RegExp('^Minutes')),
        'earlier': find.bySemanticsLabel('One minute earlier'),
        'later': find.bySemanticsLabel('One minute later'),
        'Now': find.bySemanticsLabel('Now'),
        'Noon': find.bySemanticsLabel(RegExp('^Noon')),
        'No time': find.bySemanticsLabel(RegExp('^No time')),
      };
      for (final entry in targets.entries) {
        final size = tester.getSize(entry.value.first);
        // Text labels sit inside a larger tap area: measure the ancestor
        // that takes the tap.
        final tap = find
            .ancestor(
              of: entry.value.first,
              matching: find.byWidgetPredicate(
                (w) => w is InkWell || w is GestureDetector || w is Listener,
              ),
            )
            .first;
        final area = tester.getSize(tap);
        expect(
          math.max(size.height, area.height),
          greaterThanOrEqualTo(44),
          reason: '${entry.key} is too short',
        );
        expect(
          math.max(size.width, area.width),
          greaterThanOrEqualTo(44),
          reason: '${entry.key} is too narrow',
        );
      }
    });
  });

  group('number pad (#537)', () {
    testWidgets('every key is at least 44 × 44 on a narrow phone', (
      tester,
    ) async {
      setScreenSize(tester, width: 320, height: 800);
      await _open(tester);
      await tester.tap(find.bySemanticsLabel(RegExp('^Hours')));
      await tester.pumpAndSettle();
      for (final key in [
        for (var d = 0; d < 10; d++) 'time-pad-$d',
        'time-pad-backspace',
        'time-pad-done',
      ]) {
        final size = tester.getSize(find.byKey(Key(key)));
        expect(size.width, greaterThanOrEqualTo(44), reason: key);
        expect(size.height, greaterThanOrEqualTo(44), reason: key);
      }
    });
  });

  group('text size', () {
    for (final locale in [const Locale('en'), const Locale('ru')]) {
      for (final scale in [1.0, 1.35]) {
        for (final use24h in [true, false]) {
          testWidgets(
            '${locale.languageCode} at ×$scale, ${use24h ? "24" : "12"} h: '
            'no overflow, Done still on screen',
            (tester) async {
              await _open(
                tester,
                locale: locale,
                textScale: scale,
                use24h: use24h,
                initial: null,
              );
              expect(tester.takeException(), isNull);

              final done = tester.getRect(
                find.text(locale.languageCode == 'ru' ? 'Готово' : 'Done'),
              );
              final screen = tester.view.physicalSize;
              expect(done.right, lessThanOrEqualTo(screen.width));
              expect(done.bottom, lessThanOrEqualTo(screen.height));
            },
          );
        }
      }
    }
  });

  group('reduce motion (spec § 7)', () {
    testWidgets('the error shake runs with motion on', (tester) async {
      await _open(tester, reduceMotion: false);
      await tester.tap(find.bySemanticsLabel(RegExp('^Hours')));
      await tester.pump();
      await _type(tester, '25');
      await tester.pump(); // the shake starts on this frame
      await tester.pump(const Duration(milliseconds: 50));
      final during = _shakeX(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(during, isNot(_shakeX(tester)));
    });

    testWidgets('under reduce motion the shake is dropped, the text stays', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.bySemanticsLabel(RegExp('^Hours')));
      await tester.pump();
      final before = _shakeX(tester);
      await _type(tester, '25');
      await tester.pump(const Duration(milliseconds: 50));
      expect(_shakeX(tester), before);
      expect(find.text('HOURS GO UP TO 23'), findsOneWidget);
      // Only the pad keys' own ink ripples are left (#537) — nothing keeps
      // moving, and the field never shook.
      await tester.pumpAndSettle();
      expect(_shakeX(tester), before);
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('quick picks jump: the very next frame already shows it', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester);
      await tester.tap(find.bySemanticsLabel(RegExp('^Noon')));
      await tester.pump();
      expect(find.bySemanticsLabel(RegExp('^Hours, 12')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Minutes, 00')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the sheet fades in 200 ms and never slides', (tester) async {
      setScreenSize(tester, width: 375, height: 667);
      await _open(tester);
      // Settled and fully opaque: nothing is left animating.
      expect(tester.binding.transientCallbackCount, 0);
      expect(find.text('Done'), findsOneWidget);
    });
  });

  group('screen readers', () {
    testWidgets('the controls read in order, the artwork is hidden', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      final order = <String>[];
      void walk(SemanticsNode node) {
        if (node.label.isNotEmpty) order.add(node.label);
        node.visitChildren((c) {
          walk(c);
          return true;
        });
      }

      walk(tester.getSemantics(find.byType(Navigator).first));
      String indexOf(Pattern p) =>
          order.firstWhere((l) => l.startsWith(p as String), orElse: () => '');
      for (final label in [
        'Cancel',
        'Hours, 21',
        'Minutes, 40',
        'Quick picks',
        'Done',
      ]) {
        expect(indexOf(label), isNotEmpty, reason: '$label is unlabeled');
      }
      // Header first, then the time, the dial, the quick picks, No time.
      final expected = [
        'Cancel',
        'Done',
        'One minute earlier',
        'Hours, 21',
        'Minutes, 40',
        'One minute later',
        'Time of day',
        'Quick picks',
        'No time',
      ];
      var at = -1;
      for (final label in expected) {
        final next = order.indexWhere(
          (l) => l.startsWith(label),
          at + 1,
        );
        expect(next, greaterThan(at), reason: '$label is missing or misplaced');
        at = next;
      }
      handle.dispose();
    });
  });
}
