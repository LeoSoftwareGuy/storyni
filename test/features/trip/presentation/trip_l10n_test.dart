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
      child: localizedApp(
        locale: locale,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            disableAnimations: true,
          ),
          child: CreateMemoryPage(today: DateTime(2026, 4, 8)),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('create-primary')));
  await tester.pumpAndSettle();
}

void main() {
  group('create memory', () {
    testWidgets('reads in Russian, step by step', (tester) async {
      setScreenSize(tester, height: 800);
      await _pumpCreate(tester, const Locale('ru'));

      expect(find.text('ШАГ 1 ИЗ 5'), findsOneWidget);
      expect(find.text('Подберите обложку'), findsOneWidget);
      expect(find.text('Пропустить шаг'), findsOneWidget);

      await _next(tester);
      expect(
        find.textContaining('Что за', findRichText: true),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextFormField), 'Дача');
      await _next(tester);
      expect(find.text('Где это было?'), findsWidgets);

      await _next(tester);
      expect(find.text('Когда это было?'), findsOneWidget);
      expect(find.text('Сегодня'), findsOneWidget);
      expect(find.text('Выберите дни'), findsOneWidget);

      await tester.tap(find.text('1 неделя'));
      await tester.pumpAndSettle();
      expect(find.text('7 ДНЕЙ'), findsOneWidget);
      await _next(tester);

      expect(find.text('Какое было настроение?'), findsOneWidget);
      expect(find.text('выбрано: 0'), findsOneWidget);
      expect(find.text('Автопутешествие'), findsOneWidget);
      expect(find.text('Road trip'), findsNothing);
      await tester.tap(find.text('Автопутешествие'));
      await tester.pump();
      expect(find.text('выбрано: 1'), findsOneWidget);
    });

    for (final locale in const [Locale('en'), Locale('ru')]) {
      testWidgets('lays out every step without overflow at 360pt in '
          '${locale.languageCode}', (tester) async {
        setScreenSize(tester, height: 640);
        await _pumpCreate(tester, locale);

        expect(tester.takeException(), isNull);
        await _next(tester);
        await tester.enterText(find.byType(TextFormField), 'Trip');
        await _next(tester);
        await _next(tester);
        expect(tester.takeException(), isNull);
        await tester.tap(
          find.text(locale.languageCode == 'ru' ? '1 неделя' : '1 week'),
        );
        await tester.pumpAndSettle();
        await _next(tester);
        await _next(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
