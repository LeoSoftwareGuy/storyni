import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/features/wrap_up/presentation/widgets/building/film_building_screen.dart';
import 'package:traviato/l10n/app_localizations.dart';

void main() {
  final start = DateTime(2026, 12, 24, 12);
  var now = start;

  setUp(() {
    now = start;
    FilmBuildingScreen.now = () => now;
  });
  tearDown(() => FilmBuildingScreen.now = DateTime.now);

  Future<void> pumpScreen(
    WidgetTester tester, {
    bool composing = false,
    bool ready = false,
    FilmBuildFailure? failure,
    bool reduced = false,
    VoidCallback? onHandoff,
    VoidCallback? onClose,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          disableAnimations: reduced,
        ),
        child: FilmBuildingScreen(
          startedAt: start,
          composing: composing,
          ready: ready,
          failure: failure,
          onClose: onClose ?? () {},
          onRetry: () {},
          onHandoff: onHandoff ?? () {},
        ),
      ),
    ),
  );

  String line(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('film-building-line'))).data!;

  Future<void> pumpFor(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('the small line rotates every 4 s', (tester) async {
    await pumpScreen(tester);
    expect(line(tester), 'Gathering your photos');
    await tester.pump(const Duration(seconds: 4));
    expect(line(tester), 'Reading your notes');
    await tester.pump(const Duration(seconds: 12));
    expect(line(tester), 'Adding the music');
    await tester.pump(const Duration(seconds: 4));
    expect(line(tester), 'Gathering your photos');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('from 45 s it says it takes longer, also when reopened late', (
    tester,
  ) async {
    // Reopened 50 s into the build: it picks up there (§2.7).
    now = start.add(const Duration(seconds: 50));
    await pumpScreen(tester);
    expect(line(tester), 'Taking a little longer than usual');
    expect(find.text('Making your film'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('"Almost ready" only once the film is composing', (tester) async {
    await pumpScreen(tester);
    expect(find.text('Almost ready'), findsNothing);
    await pumpScreen(tester, composing: true);
    expect(line(tester), 'Almost ready');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ready at once, it still waits 1.2 s, then lifts off for 0.8 s', (
    tester,
  ) async {
    var handedOff = 0;
    await pumpScreen(tester, ready: true, onHandoff: () => handedOff++);
    await pumpFor(tester, 1900);
    expect(handedOff, 0); // Lifting off since 1.2 s.
    await pumpFor(tester, 200);
    expect(handedOff, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Reduce Motion: a 0.4 s crossfade after the 1.2 s minimum', (
    tester,
  ) async {
    var handedOff = 0;
    await pumpScreen(
      tester,
      ready: true,
      reduced: true,
      onHandoff: () => handedOff++,
    );
    await pumpFor(tester, 1500);
    expect(handedOff, 0);
    await pumpFor(tester, 200);
    expect(handedOff, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the failure brings the words in once the balloon is down', (
    tester,
  ) async {
    await pumpScreen(tester, failure: FilmBuildFailure.offline);
    expect(find.text('We couldn’t make your film'), findsOneWidget);
    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Close is a 44 pt button labelled for screen readers', (
    tester,
  ) async {
    var closed = 0;
    await pumpScreen(tester, onClose: () => closed++);
    final close = find.byKey(const Key('film-building-close'));
    expect(tester.getSize(close), const Size(44, 44));
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
    await tester.tap(close);
    expect(closed, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
