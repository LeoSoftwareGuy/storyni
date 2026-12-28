import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Back is where every page has it (#663): 16 from the left, 6 under the
/// safe area (none in these tests), whatever the page's state or scroll.
void expectBackInPlace(WidgetTester tester) {
  final back = find.bySemanticsLabel('Back');
  expect(back, findsOneWidget);
  expect(
    tester.getRect(back),
    const Rect.fromLTWH(16, 6, 44, 44),
  );
}

/// Scrolls the page up by [dy], then checks the bar stayed and its fade came.
Future<void> expectPinnedTopBar(WidgetTester tester, {double dy = 60}) async {
  expectBackInPlace(tester);
  await tester.drag(find.byType(ListView).first, Offset(0, -dy - 20));
  await tester.pumpAndSettle();
  expectBackInPlace(tester);
  expect(
    tester
        .widget<AnimatedOpacity>(find.byKey(const Key('glass-scroll-fade')))
        .opacity,
    1,
  );
}
