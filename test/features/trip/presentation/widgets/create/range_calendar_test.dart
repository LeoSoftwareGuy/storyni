import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/trip/presentation/controllers/day_range.dart';
import 'package:traviato/features/trip/presentation/widgets/create/calendar_day_cell.dart';
import 'package:traviato/features/trip/presentation/widgets/create/range_calendar.dart';

import '../../../../../helpers/localized_app.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

final _today = DateTime(2026, 4, 8);

/// Holds the range the way the Dates step does, and records every change.
class _Harness extends StatefulWidget {
  const _Harness({this.start, this.end});

  final DateTime? start;
  final DateTime? end;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late DateTime? start = widget.start;
  late DateTime? end = widget.end;
  final changes = <(DateTime?, DateTime?, bool)>[];
  final previews = <DayRange?>[];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RangeCalendar(
        start: start,
        end: end,
        today: _today,
        onChanged: (s, e, {swapped = false}) {
          changes.add((s, e, swapped));
          setState(() {
            start = s;
            end = e;
          });
        },
        onPreview: previews.add,
      ),
    );
  }
}

Future<_HarnessState> _pump(
  WidgetTester tester, {
  DateTime? start,
  DateTime? end,
}) async {
  setScreenSize(tester, width: 360, height: 700);
  await tester.pumpWidget(
    localizedApp(
      locale: const Locale('en'),
      home: _Harness(start: start, end: end),
    ),
  );
  await tester.pump();
  return tester.state<_HarnessState>(find.byType(_Harness));
}

Finder _day(int month, int day) => find.byWidgetPredicate(
  (w) => w is CalendarDayCell && w.day == d(2026, month, day),
);

Offset _center(WidgetTester tester, int month, int day) =>
    tester.getCenter(_day(month, day));

double _scrollOffset(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .pixels;

void main() {
  testWidgets('starts on the month of today', (tester) async {
    await _pump(tester);
    expect(_day(4, 8), findsOneWidget);
    expect(find.text('April'), findsWidgets);
  });

  group('tap, then tap', () {
    testWidgets('first tap is the start, second the end', (tester) async {
      final harness = await _pump(tester);

      await tester.tap(_day(4, 5));
      await tester.pump();
      expect(harness.changes.last, (d(2026, 4, 5), null, false));

      await tester.tap(_day(4, 9));
      await tester.pump();
      expect(harness.changes.last, (d(2026, 4, 5), d(2026, 4, 9), false));
    });

    testWidgets('the same day twice is a one-day range', (tester) async {
      final harness = await _pump(tester);

      await tester.tap(_day(4, 5));
      await tester.pump();
      await tester.tap(_day(4, 5));
      await tester.pump();

      expect(harness.changes.last, (d(2026, 4, 5), d(2026, 4, 5), false));
    });

    testWidgets('a second tap before the first swaps them, no error', (
      tester,
    ) async {
      final harness = await _pump(tester);

      await tester.tap(_day(4, 12));
      await tester.pump();
      await tester.tap(_day(4, 3));
      await tester.pump();

      expect(harness.changes.last, (d(2026, 4, 3), d(2026, 4, 12), true));
    });

    testWidgets('a tap on a committed range starts a new one', (tester) async {
      final harness = await _pump(
        tester,
        start: d(2026, 4, 3),
        end: d(2026, 4, 5),
      );

      await tester.tap(_day(4, 20));
      await tester.pump();

      expect(harness.changes.last, (d(2026, 4, 20), null, false));
    });
  });

  group('drag', () {
    testWidgets('one touch drag picks Apr 1 → May 3 across the month', (
      tester,
    ) async {
      final harness = await _pump(tester);

      final gesture = await tester.startGesture(_center(tester, 4, 1));
      // Held still for the 220 ms a touch needs before a drag begins.
      await tester.pump(const Duration(milliseconds: 230));
      await gesture.moveTo(_center(tester, 5, 3));
      await tester.pump();
      expect(harness.previews.last, DayRange(d(2026, 4, 1), d(2026, 5, 3)));
      await gesture.up();
      await tester.pump();

      expect(harness.changes, [(d(2026, 4, 1), d(2026, 5, 3), false)]);
      expect(harness.previews.last, isNull);
    });

    testWidgets('a held drag floats no label over the screen (#529)', (
      tester,
    ) async {
      final harness = await _pump(tester);
      final texts = find.byType(Text).evaluate().length;

      final gesture = await tester.startGesture(_center(tester, 4, 10));
      await tester.pump(const Duration(milliseconds: 230));
      await gesture.moveTo(_center(tester, 4, 14));
      await tester.pump();

      // The range shows on the days (and in the Dates field), nowhere else.
      expect(harness.previews.last, DayRange(d(2026, 4, 10), d(2026, 4, 14)));
      expect(find.byType(Text).evaluate().length, texts);
      expect(find.textContaining('days'), findsNothing);

      await gesture.up();
      await tester.pump();
    });

    testWidgets('dragging upward grows the range backwards', (tester) async {
      final harness = await _pump(tester);

      final gesture = await tester.startGesture(_center(tester, 4, 20));
      await tester.pump(const Duration(milliseconds: 230));
      await gesture.moveTo(_center(tester, 4, 14));
      await gesture.up();
      await tester.pump();

      expect(harness.changes.last, (d(2026, 4, 14), d(2026, 4, 20), false));
    });

    testWidgets('a mouse drags at once, with no hold', (tester) async {
      final harness = await _pump(tester);

      final gesture = await tester.startGesture(
        _center(tester, 4, 6),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveTo(_center(tester, 4, 10));
      await gesture.up();
      await tester.pump();

      expect(harness.changes.last, (d(2026, 4, 6), d(2026, 4, 10), false));
    });

    testWidgets('a touch that moves before the hold scrolls, not selects', (
      tester,
    ) async {
      final harness = await _pump(tester);

      final gesture = await tester.startGesture(_center(tester, 4, 15));
      await gesture.moveBy(const Offset(0, -120));
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await tester.pump();

      expect(harness.changes, isEmpty);
      expect(_scrollOffset(tester), greaterThan(0));
    });

    testWidgets('a second finger cancels the drag and commits nothing', (
      tester,
    ) async {
      final harness = await _pump(tester);

      final first = await tester.startGesture(_center(tester, 4, 6));
      await tester.pump(const Duration(milliseconds: 230));
      await first.moveTo(_center(tester, 4, 9));
      final second = await tester.startGesture(_center(tester, 4, 20));
      await first.up();
      await second.up();
      await tester.pump();

      expect(harness.changes, isEmpty);
    });

    testWidgets('holding near the bottom edge auto-scrolls into next month', (
      tester,
    ) async {
      await _pump(tester);
      final before = _scrollOffset(tester);

      final gesture = await tester.startGesture(_center(tester, 4, 15));
      await tester.pump(const Duration(milliseconds: 230));
      // 10 px above the bottom of the 700 px screen: deep in the zone.
      await gesture.moveTo(const Offset(180, 690));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(_scrollOffset(tester), greaterThan(before + 200));
      await gesture.up();
      await tester.pump();
    });
  });

  group('auto-scroll cue (spec § 2.7)', () {
    Future<void> holdAtBottom(WidgetTester tester) async {
      final gesture = await tester.startGesture(_center(tester, 4, 15));
      await tester.pump(const Duration(milliseconds: 230));
      await gesture.moveTo(const Offset(180, 690));
      await tester.pump(const Duration(milliseconds: 50));
    }

    double arrowOpacity(WidgetTester tester) => tester
        .widget<Opacity>(
          find.ancestor(
            of: find.byIcon(Icons.arrow_drop_down),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;

    testWidgets('the arrow pulses while the edge scrolls', (tester) async {
      await _pump(tester);
      await holdAtBottom(tester);

      final seen = <double>{};
      for (var i = 0; i < 8; i++) {
        seen.add(arrowOpacity(tester));
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(seen.length, greaterThan(2)); // it changes from frame to frame
      expect(seen.every((o) => o >= .45 && o <= 1), isTrue);
    });

    testWidgets('under reduce motion the arrow holds still', (tester) async {
      setScreenSize(tester, width: 360, height: 700);
      await tester.pumpWidget(
        localizedApp(
          locale: const Locale('en'),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: const _Harness(),
            ),
          ),
        ),
      );
      await tester.pump();
      await holdAtBottom(tester);

      final seen = <double>{};
      for (var i = 0; i < 6; i++) {
        seen.add(arrowOpacity(tester));
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(seen, {1.0});
    });
  });

  group('handles', () {
    testWidgets('dragging the end past the start re-sorts the range', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        start: d(2026, 4, 8),
        end: d(2026, 4, 14),
      );

      final gesture = await tester.startGesture(
        _center(tester, 4, 14),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveTo(_center(tester, 4, 3));
      await gesture.up();
      await tester.pump();

      expect(harness.changes.last, (d(2026, 4, 3), d(2026, 4, 8), false));
    });

    testWidgets('dragging the start later moves only the start', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        start: d(2026, 4, 8),
        end: d(2026, 4, 20),
      );

      // A touch needs no hold on a range end.
      final gesture = await tester.startGesture(_center(tester, 4, 8));
      await gesture.moveTo(_center(tester, 4, 12));
      await gesture.up();
      await tester.pump();

      expect(harness.changes.last, (d(2026, 4, 12), d(2026, 4, 20), false));
    });

    testWidgets('on a one-day range, a drag moves the end', (tester) async {
      final harness = await _pump(
        tester,
        start: d(2026, 4, 8),
        end: d(2026, 4, 8),
      );

      final gesture = await tester.startGesture(_center(tester, 4, 8));
      await gesture.moveTo(_center(tester, 4, 11));
      await gesture.up();
      await tester.pump();

      expect(harness.changes.last, (d(2026, 4, 8), d(2026, 4, 11), false));
    });
  });

  testWidgets('range ends are exposed as nudgeable to a screen reader', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      start: d(2026, 4, 8),
      end: d(2026, 4, 14),
    );
    final handle = tester.ensureSemantics();
    await tester.pump();

    expect(
      find.bySemanticsLabel(RegExp('April 8, 2026, today, range start')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('April 14, 2026, range end')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('April 10, 2026, in range')),
      findsOneWidget,
    );

    final node = tester.getSemantics(
      find.bySemanticsLabel(RegExp('April 14, 2026, range end')),
    );
    final actions = node.getSemanticsData().customSemanticsActionIds;
    expect(actions, isNotNull);
    expect(actions, hasLength(2));
    expect(harness.changes, isEmpty);
    handle.dispose();
  });
}
