import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/trip/presentation/widgets/vibe_chip_group.dart';

import '../../../../helpers/localized_app.dart';

void main() {
  testWidgets('chips are toggle buttons and the limit message is announced', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    setScreenSize(tester, width: 390, height: 844);
    var selected = <String>{'Chill', 'Foodie', 'Romantic'};
    await tester.pumpWidget(
      localizedApp(
        locale: const Locale('en'),
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: VibeChipGroup(
              selected: selected,
              onToggle: (v) => setState(() => selected = {...selected, v}),
            ),
          ),
        ),
      ),
    );

    final chill = tester.getSemantics(find.text('Chill'));
    expect(chill.label, 'Chill');
    expect(chill.flagsCollection.isButton, isTrue);
    expect(chill.flagsCollection.isToggled, Tristate.isTrue);
    final cultural = tester.getSemantics(find.text('Cultural'));
    expect(cultural.flagsCollection.isToggled, Tristate.isFalse);

    // The plain count is not a live region…
    expect(
      tester
          .getSemantics(find.byKey(const Key('vibe-count')))
          .flagsCollection
          .isLiveRegion,
      isFalse,
    );
    // …the limit message is.
    await tester.tap(find.text('Cultural'));
    await tester.pump();
    expect(
      tester
          .getSemantics(find.byKey(const Key('vibe-count')))
          .flagsCollection
          .isLiveRegion,
      isTrue,
    );
    await tester.pump(VibeChipGroup.limitHintFor);
    handle.dispose();
  });
}
