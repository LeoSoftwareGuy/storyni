import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/core/widgets/glass/glass_text_button.dart';
import 'package:traviato/features/trip/presentation/controllers/day_range.dart';
import 'package:traviato/features/trip/presentation/widgets/create/edit_dates_sheet.dart';
import 'package:traviato/features/trip/presentation/widgets/create/range_calendar.dart';
import 'package:traviato/l10n/app_localizations.dart';

final _today = DateTime(2026, 8, 20);

/// A save that records each call and answers from [outcomes] in turn
/// (the last one repeats).
class _Saves {
  _Saves(this.outcomes);
  final List<EditDatesOutcome> outcomes;
  final calls = <(DayRange, bool)>[];

  Future<EditDatesOutcome> call(
    DayRange range, {
    required bool confirmed,
  }) async {
    calls.add((range, confirmed));
    final i = calls.length - 1;
    return outcomes[i < outcomes.length ? i : outcomes.length - 1];
  }
}

Future<void> _open(
  WidgetTester tester,
  List<bool?> results, [
  _Saves? saves,
]) async {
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
                onSave:
                    saves?.call ??
                    (range, {required confirmed}) async =>
                        const EditDatesSaved(),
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

  testWidgets('Cancel closes without saving', (tester) async {
    final results = <bool?>[];
    final saves = _Saves([const EditDatesSaved()]);
    await _open(tester, results, saves);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(results, [null]);
    expect(saves.calls, isEmpty);
  });

  testWidgets('Save waits for a complete range', (tester) async {
    await _open(tester, []);
    GlassTextButton save() =>
        tester.widget(find.byKey(const Key('edit-dates-save')));

    await _tapDay(tester, '10'); // a first tap alone is not a range
    expect(save().onPressed, isNull);

    await _tapDay(tester, '12');
    expect(save().onPressed, isNotNull);
    expect(find.text('Aug 10 – Aug 12, 2026'), findsOneWidget);
  });

  testWidgets('nothing to delete: Save saves at once and closes', (
    tester,
  ) async {
    final results = <bool?>[];
    final saves = _Saves([const EditDatesSaved()]);
    await _open(tester, results, saves);
    await _tapDay(tester, '10');
    await _tapDay(tester, '12');

    await tester.tap(find.byKey(const Key('edit-dates-save')));
    await tester.pumpAndSettle();

    expect(saves.calls.single.$1.start, DateTime.utc(2026, 8, 10));
    expect(saves.calls.single.$1.end, DateTime.utc(2026, 8, 12));
    expect(saves.calls.single.$2, isFalse);
    expect(results, [true]);
    expect(find.byType(EditDatesSheet), findsNothing);
  });

  testWidgets('content would be deleted: counts, then Delete and save', (
    tester,
  ) async {
    final results = <bool?>[];
    final saves = _Saves([
      const EditDatesNeedsConfirm('Outside Aug 10 – Aug 12: 6 notes'),
      const EditDatesSaved(),
    ]);
    await _open(tester, results, saves);
    await _tapDay(tester, '10');
    await _tapDay(tester, '12');

    await tester.tap(find.byKey(const Key('edit-dates-save')));
    await tester.pumpAndSettle();

    // Armed: the counts show, the sheet stays, nothing is saved yet.
    expect(find.text('Outside Aug 10 – Aug 12: 6 notes'), findsOneWidget);
    expect(find.text('Delete and save'), findsOneWidget);
    expect(results, isEmpty);
    expect(saves.calls.length, 1);

    await tester.tap(find.byKey(const Key('edit-dates-delete-and-save')));
    await tester.pumpAndSettle();

    expect(saves.calls.length, 2);
    expect(saves.calls.last.$2, isTrue);
    expect(results, [true]);
  });

  testWidgets('changing the range disarms the warning', (tester) async {
    final saves = _Saves([const EditDatesNeedsConfirm('6 notes')]);
    await _open(tester, [], saves);
    await _tapDay(tester, '10');
    await _tapDay(tester, '12');
    await tester.tap(find.byKey(const Key('edit-dates-save')));
    await tester.pumpAndSettle();
    expect(find.text('Delete and save'), findsOneWidget);

    await _tapDay(tester, '15');
    await _tapDay(tester, '16');

    expect(find.text('Delete and save'), findsNothing);
    expect(find.text('6 notes'), findsNothing);
  });

  testWidgets('blocked: says why, saves nothing, until the range changes', (
    tester,
  ) async {
    final saves = _Saves([const EditDatesBlocked('2 photos fall outside')]);
    await _open(tester, [], saves);
    await _tapDay(tester, '10');
    await _tapDay(tester, '12');

    await tester.tap(find.byKey(const Key('edit-dates-save')));
    await tester.pumpAndSettle();

    expect(find.text('2 photos fall outside'), findsOneWidget);
    expect(
      tester
          .widget<GlassTextButton>(find.byKey(const Key('edit-dates-save')))
          .onPressed,
      isNull,
    );

    await _tapDay(tester, '15');
    await _tapDay(tester, '16');
    expect(find.text('2 photos fall outside'), findsNothing);
  });

  testWidgets('a quick pick fills the range', (tester) async {
    await _open(tester, []);

    await tester.tap(find.text('1 week'));
    await tester.pump();

    expect(find.text('Aug 22 – Aug 28, 2026'), findsOneWidget);
  });
}
