import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/bottom_sheet_chrome.dart';
import 'package:traviato/core/widgets/glass/glass_scope.dart';

void main() {
  testWidgets('renders its child', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BottomSheetChrome(child: Text('sheet content'))),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('sheet content'), findsOneWidget);
  });

  testWidgets('showAppBottomSheet wraps the builder content in the chrome', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => showAppBottomSheet(
                context: context,
                builder: (_) => const Text('sheet content'),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('sheet content'), findsOneWidget);
    expect(find.byType(BottomSheetChrome), findsOneWidget);
  });

  // #610: Material 3 loosens a sheet's width; a sheet of one short line
  // still spans the screen.
  testWidgets('a sheet of one short line is full width', (tester) async {
    tester.view.physicalSize = const Size(440, 956) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => showAppBottomSheet(
                context: context,
                builder: (_) => const Text('ok'),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(BottomSheetChrome)).width, 440);
  });

  // #499: a tall sheet stops below the status bar / Dynamic Island plus the
  // gap; a short one keeps its height.
  for (final (name, size, top) in [
    ('iPhone SE', const Size(375, 667), 20.0),
    ('iPhone Pro Max', const Size(430, 932), 59.0),
    ('Android', const Size(412, 915), 24.0),
  ]) {
    testWidgets('a tall sheet clears the top safe area on $name', (
      tester,
    ) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      tester.view.padding = FakeViewPadding(top: top * 3);
      tester.view.viewPadding = FakeViewPadding(top: top * 3);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showAppBottomSheet(
                    context: context,
                    builder: (_) => const SingleChildScrollView(
                      child: SizedBox(height: 3000, child: Text('tall')),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final sheetTop = tester.getTopLeft(find.byType(BottomSheetChrome)).dy;
      expect(sheetTop, closeTo(top + appSheetTopGap, 0.5));
    });
  }

  testWidgets('a short sheet keeps its own height (#499)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => showAppBottomSheet(
                context: context,
                builder: (_) => const SizedBox(height: 120),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.byType(BottomSheetChrome)).height,
      lessThan(300),
    );
  });

  testWidgets('glass controls in a sheet never blur (#663)', (tester) async {
    late bool blurs;
    await tester.pumpWidget(
      MaterialApp(
        home: BottomSheetChrome(
          child: Builder(
            builder: (context) {
              blurs = GlassScope.blurOf(context);
              return const SizedBox(height: 40);
            },
          ),
        ),
      ),
    );
    expect(blurs, isFalse);
  });
}
