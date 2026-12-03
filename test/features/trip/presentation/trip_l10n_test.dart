import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/trip/presentation/pages/create_memory_page.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';

import '../../../helpers/localized_app.dart';
import '../fakes/fake_trip_repository.dart';

Future<void> _pumpCreate(WidgetTester tester, Locale locale) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tripRepositoryProvider.overrideWithValue(FakeTripRepository()),
      ],
      child: localizedApp(locale: locale, home: const CreateMemoryPage()),
    ),
  );
  await tester.pump();
}

void main() {
  group('create memory', () {
    testWidgets('reads in Russian, vibes translated', (tester) async {
      setScreenSize(tester, height: 2000);
      await _pumpCreate(tester, const Locale('ru'));

      expect(find.text('НОВОЕ СОБЫТИЕ'), findsOneWidget);
      expect(find.text('Что за'), findsOneWidget);
      expect(find.text('Настроение'), findsOneWidget);
      expect(find.text('выбрано: 0'), findsOneWidget);
      expect(find.text('Автопутешествие'), findsOneWidget);
      expect(find.text('Road trip'), findsNothing);
      expect(find.textContaining('10 звёзд', findRichText: true), findsWidgets);

      await tester.tap(find.text('Автопутешествие'));
      await tester.pump();
      expect(find.text('выбрано: 1'), findsOneWidget);
    });

    for (final locale in const [Locale('en'), Locale('ru')]) {
      testWidgets('lays out without overflow at 360pt in '
          '${locale.languageCode}', (tester) async {
        setScreenSize(tester, height: 2000);
        await _pumpCreate(tester, locale);

        expect(tester.takeException(), isNull);
      });
    }
  });
}
