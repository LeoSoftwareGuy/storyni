import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/journal/presentation/widgets/day_strip.dart';

DateTime get _today {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

bool _isFuture(DateTime day) => day.isAfter(_today);

Key _tab(DateTime d) => Key('journal-day-tab-${d.toIso8601String()}');
Key _hero(DateTime d) => Key('journal-day-hero-${d.toIso8601String()}');

void main() {
  final today = _today;

  Future<void> pump(
    WidgetTester tester, {
    required List<DateTime> days,
    required DateTime selectedDay,
    ValueChanged<DateTime>? onSelect,
    bool Function(DateTime)? isDayEmpty,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DayStrip(
            days: days,
            selectedDay: selectedDay,
            thumbnailForDay: (_) => null,
            onSelect: onSelect ?? (_) {},
            isDayLocked: _isFuture,
            isDayEmpty: isDayEmpty,
          ),
        ),
      ),
    );
  }

  group('one row (#576)', () {
    final days = List.generate(
      30,
      (i) => today.subtract(Duration(days: 40 - i)),
    );

    testWidgets('a day\'s balloon and date chip share one column', (
      tester,
    ) async {
      await pump(tester, days: days, selectedDay: days.first);

      for (final d in [days.first, days[1]]) {
        expect(
          tester.getCenter(find.byKey(_hero(d))).dx,
          closeTo(tester.getCenter(find.byKey(_tab(d))).dx, 0.01),
        );
        expect(
          tester.getTopLeft(find.byKey(_hero(d))).dy,
          lessThan(tester.getTopLeft(find.byKey(_tab(d))).dy),
          reason: 'the balloon sits above its date',
        );
      }
    });

    testWidgets('scrolling the strip moves balloons and dates together', (
      tester,
    ) async {
      await pump(tester, days: days, selectedDay: days.first);
      final heroBefore = tester.getCenter(find.byKey(_hero(days[3]))).dx;
      final tabBefore = tester.getCenter(find.byKey(_tab(days[3]))).dx;

      // Drag on the date row: the balloons follow.
      await tester.drag(find.byKey(_tab(days[3])), const Offset(-150, 0));
      await tester.pumpAndSettle();

      final heroShift =
          tester.getCenter(find.byKey(_hero(days[3]))).dx - heroBefore;
      final tabShift =
          tester.getCenter(find.byKey(_tab(days[3]))).dx - tabBefore;
      expect(heroShift, lessThan(-100));
      expect(heroShift, closeTo(tabShift, 0.01));
    });

    testWidgets('selecting a day centres its balloon and date', (tester) async {
      var selected = days.first;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return DayStrip(
                  days: days,
                  selectedDay: selected,
                  thumbnailForDay: (_) => null,
                  onSelect: (d) => setState(() => selected = d),
                  isDayLocked: _isFuture,
                );
              },
            ),
          ),
        ),
      );
      final screenCentre =
          tester.view.physicalSize.width / tester.view.devicePixelRatio / 2;

      // Scroll the strip so a far day is on screen, then tap it.
      await tester.drag(find.byKey(_tab(days[5])), const Offset(-600, 0));
      await tester.pumpAndSettle();
      final far = days[10];
      await tester.tap(find.byKey(_tab(far)));
      await tester.pumpAndSettle();

      expect(selected, far);
      expect(
        tester.getCenter(find.byKey(_tab(far))).dx,
        closeTo(screenCentre, 1),
      );
      expect(
        tester.getCenter(find.byKey(_hero(far))).dx,
        closeTo(screenCentre, 1),
      );

      // Selecting from the balloon row centres both just the same.
      await tester.tap(find.byKey(_hero(days[12])));
      await tester.pumpAndSettle();
      expect(selected, days[12]);
      expect(
        tester.getCenter(find.byKey(_tab(days[12]))).dx,
        closeTo(screenCentre, 1),
      );
    });
  });

  testWidgets(
    'shows a lock icon on both the balloon and date of a future day',
    (
      tester,
    ) async {
      final future = today.add(const Duration(days: 2));
      await pump(
        tester,
        days: [today.subtract(const Duration(days: 1)), today, future],
        selectedDay: today,
      );

      expect(find.byIcon(Icons.lock_outline), findsNWidgets(2));
      expect(find.byType(ImageFiltered), findsOneWidget);
      expect(find.byType(AnimatedOpacity), findsNothing);
    },
  );

  testWidgets('all-past days have no lock and no blur', (tester) async {
    final days = List.generate(
      4,
      (i) => today.subtract(Duration(days: 10 - i)),
    );
    await pump(tester, days: days, selectedDay: days.first);

    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(find.byType(ImageFiltered), findsNothing);
  });

  testWidgets('only the selected balloon gets the active border', (
    tester,
  ) async {
    final unselected = today.subtract(const Duration(days: 1));
    await pump(tester, days: [unselected, today], selectedDay: today);

    final widths = tester
        .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
        .map((c) => (c.decoration! as BoxDecoration).border!.top.width)
        .toList();
    expect(widths, containsAll(<double>[1, 2]));
  });

  for (final byHero in [false, true]) {
    final what = byHero ? 'balloon' : 'date';
    testWidgets('tapping a future $what does not select; shows a message', (
      tester,
    ) async {
      final future = today.add(const Duration(days: 2));
      var tapped = false;
      await pump(
        tester,
        days: [today, future],
        selectedDay: today,
        onSelect: (_) => tapped = true,
      );

      await tester.tap(find.byKey(byHero ? _hero(future) : _tab(future)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tapped, isFalse);
      expect(find.text("This day hasn't happened yet"), findsOneWidget);
    });

    testWidgets('tapping a past $what selects it', (tester) async {
      final past = today.subtract(const Duration(days: 1));
      DateTime? got;
      await pump(
        tester,
        days: [past, today],
        selectedDay: today,
        onSelect: (d) => got = d,
      );

      await tester.tap(find.byKey(byHero ? _hero(past) : _tab(past)));
      await tester.pump();

      expect(got, past);
    });
  }

  testWidgets('the empty-day dot shows only for a reported-empty open day', (
    tester,
  ) async {
    final past = today.subtract(const Duration(days: 1));
    final future = today.add(const Duration(days: 2));
    await pump(
      tester,
      days: [past, today, future],
      selectedDay: today,
      isDayEmpty: (day) => day != today,
    );

    // `past` only: today isn't empty, the locked future day never shows it.
    expect(find.byKey(const Key('empty-day-dot')), findsOneWidget);
  });

  // #613: the strip sits in the Journal's ListView, which drops it once it
  // is 250 px off screen and builds it again on the way back. Its initial
  // centring used Scrollable.ensureVisible, which also scrolled the page:
  // scrolled to the end and back up in 60 px steps, the page jumped from
  // 507 to 0 by itself.
  testWidgets('rebuilt while scrolling back up, it never moves the page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final days = [for (var i = 0; i < 8; i++) DateTime(2026, 7, 1 + i)];
    final page = ScrollController();
    addTearDown(page.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            controller: page,
            children: [
              const SizedBox(height: 120),
              DayStrip(
                days: days,
                selectedDay: days.last,
                thumbnailForDay: (_) => null,
                onSelect: (_) {},
                isDayLocked: (_) => false,
              ),
              for (var i = 0; i < 30; i++)
                SizedBox(height: 120, child: Text('row $i')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(page.offset, 0);
    // The selected (last) day is still brought into its own row.
    expect(
      tester.getRect(find.byKey(_tab(days.last))).right,
      lessThanOrEqualTo(393),
    );

    page.jumpTo(page.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.byType(DayStrip), findsNothing, reason: 'dropped off screen');

    var target = page.offset;
    while (target > 0) {
      target = (target - 60).clamp(0.0, double.infinity);
      page.jumpTo(target);
      await tester.pump();
      await tester.pump();
      expect(page.offset, closeTo(target, 1), reason: 'asked for $target');
    }
    expect(find.byType(DayStrip), findsOneWidget);
  });
}
