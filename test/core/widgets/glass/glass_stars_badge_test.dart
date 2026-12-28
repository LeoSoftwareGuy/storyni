import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/glass/glass_pressable.dart';
import 'package:traviato/core/widgets/glass/glass_stars_badge.dart';

import '../../../helpers/localized_app.dart';

Future<void> _pump(
  WidgetTester tester,
  GlassStarsBadge badge, {
  Locale locale = const Locale('en'),
}) => tester.pumpWidget(
  localizedApp(
    locale: locale,
    home: Center(child: badge),
  ),
);

void main() {
  testWidgets('with onTap it is a 44 pt button read as "47 stars"', (
    tester,
  ) async {
    var taps = 0;
    await _pump(tester, GlassStarsBadge(stars: 47, onTap: () => taps++));
    expect(find.text('✦'), findsOneWidget);
    expect(find.text('47'), findsOneWidget);
    expect(tester.getSize(find.byType(GlassStarsBadge)).height, 44);
    expect(
      tester.getSemantics(find.bySemanticsLabel('47 stars')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await tester.tap(find.byType(GlassStarsBadge));
    expect(taps, 1);
  });

  testWidgets('without onTap it is only a label', (tester) async {
    await _pump(
      tester,
      const GlassStarsBadge(stars: 1),
      locale: const Locale('ru'),
    );
    expect(find.byType(GlassPressable), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('1 звезда')),
      isSemantics(isButton: false, hasTapAction: false),
    );
  });
}
