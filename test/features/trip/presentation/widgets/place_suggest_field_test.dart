import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/places/place.dart';
import 'package:traviato/core/places/place_index_provider.dart';
import 'package:traviato/features/trip/presentation/widgets/place_suggest_field.dart';

import '../../../../core/places/place_fixture.dart';
import '../../../../helpers/localized_app.dart';

Future<List<Place?>> _pump(
  WidgetTester tester,
  TextEditingController controller, {
  Locale locale = const Locale('en'),
}) async {
  final picks = <Place?>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [placeIndexProvider.overrideWith((ref) => testPlaceIndex())],
      child: localizedApp(
        locale: locale,
        home: Scaffold(
          body: PlaceSuggestField(
            label: 'Where',
            controller: controller,
            onPicked: picks.add,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return picks;
}

void main() {
  testWidgets('no suggestions until the field is focused and typed in', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Tallinn');
    addTearDown(controller.dispose);
    await _pump(tester, controller);

    expect(find.byKey(const Key('place-suggestions')), findsNothing);

    await tester.tap(find.byType(TextFormField));
    await tester.pump();
    expect(find.byKey(const Key('place-suggestions')), findsOneWidget);
  });

  testWidgets('Russian: names and labels in Russian', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final picks = await _pump(tester, controller, locale: const Locale('ru'));

    await tester.tap(find.byType(TextFormField));
    await tester.enterText(find.byType(TextFormField), 'талл');
    await tester.pump();
    expect(find.text('Таллин'), findsOneWidget);
    expect(find.text('Эстония'), findsOneWidget);

    await tester.tap(find.byKey(const Key('place-suggestion-0')));
    await tester.pump();

    expect(controller.text, 'Таллин, Эстония');
    expect(picks.single?.countryCode, 'EE');
  });

  testWidgets('a country suggestion has no country beside it', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final picks = await _pump(tester, controller);

    await tester.tap(find.byType(TextFormField));
    await tester.enterText(find.byType(TextFormField), 'Eston');
    await tester.pump();
    await tester.tap(find.byKey(const Key('place-suggestion-0')));
    await tester.pump();

    expect(controller.text, 'Estonia');
    expect(picks.single?.kind, PlaceKind.country);

    // Editing it reports the pick gone.
    await tester.enterText(find.byType(TextFormField), 'Estonia trip');
    await tester.pump();
    expect(picks, [isA<Place>(), isNull]);
  });
}
