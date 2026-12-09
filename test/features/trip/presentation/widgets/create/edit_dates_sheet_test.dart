import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/features/trip/presentation/controllers/day_range.dart';
import 'package:traviato/features/trip/presentation/widgets/create/edit_dates_sheet.dart';
import 'package:traviato/features/trip/presentation/widgets/create/range_calendar.dart';
import 'package:traviato/l10n/app_localizations.dart';

final _today = DateTime(2026, 8, 20);

Future<void> _open(WidgetTester tester, List<DayRange?> results) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => results.add(
              await EditDatesSheet.show(
                context,
                name: 'Dolomites',
                initial: DayRange(DateTime(2026, 8, 22), DateTime(2026, 8, 26)),
                today: _today,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _tapDay(WidgetTester tester, String day) async {
  await tester.tap(
    find
        .descendant(of: find.byType(RangeCalendar), matching: find.text(day))
        .first,
  );
  await tester.pump();
}

void main() {
  testWidgets('shows the name and the memory\'s current range', (tester) async {
    await _open(tester, []);

    expect(find.text('EDIT DATES'), findsOneWidget);
    expect(find.text('Dolomites'), findsOneWidget);
    expect(find.text('Aug 22 – Aug 26, 2026'), findsOneWidget);
  });

  testWidgets('Cancel closes with no range', (tester) async {
    final results = <DayRange?>[];
    await _open(tester, results);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(results, [null]);
  });

  testWidgets('Save waits for a complete range, then returns it', (
    tester,
  ) async {
    final results = <DayRange?>[];
    await _open(tester, results);
    TextButton save() =>
        tester.widget(find.byKey(const Key('edit-dates-save')));

    await _tapDay(tester, '10'); // a first tap alone is not a range
    expect(save().onPressed, isNull);

    await _tapDay(tester, '12');
    expect(save().onPressed, isNotNull);
    expect(find.text('Aug 10 – Aug 12, 2026'), findsOneWidget);

    await tester.tap(find.byKey(const Key('edit-dates-save')));
    await tester.pumpAndSettle();

    expect(results.single!.start, DateTime.utc(2026, 8, 10));
    expect(results.single!.end, DateTime.utc(2026, 8, 12));
  });

  testWidgets('a quick pick fills the range', (tester) async {
    await _open(tester, []);

    await tester.tap(find.text('1 week'));
    await tester.pump();

    expect(find.text('Aug 22 – Aug 28, 2026'), findsOneWidget);
  });
}
