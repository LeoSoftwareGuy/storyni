import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/features/checklist/domain/entities/checklist_category.dart';
import 'package:traviato/features/checklist/presentation/pages/checklist_page.dart';
import 'package:traviato/features/checklist/presentation/providers/checklist_providers.dart';

import '../../../../helpers/glass_top_bar.dart';
import '../../fakes/fake_checklist_repository.dart';

Future<void> _pump(
  WidgetTester tester, {
  required FakeChecklistRepository repo,
}) async {
  final router = GoRouter(
    initialLocation: '/checklist',
    routes: [
      GoRoute(
        path: '/checklist',
        builder: (context, state) => const ChecklistPage(tripId: 't1'),
      ),
      GoRoute(
        path: '/back',
        builder: (context, state) => const Scaffold(body: Text('back')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [checklistRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    ),
  );
}

void main() {
  testWidgets('renders category tabs with counts', (tester) async {
    final repo = FakeChecklistRepository()
      ..itemsResult = Right([
        buildChecklistItemEntity(
          id: 'i1',
          category: ChecklistCategory.travelEssentials,
          isChecked: true,
        ),
        buildChecklistItemEntity(
          id: 'i2',
          category: ChecklistCategory.travelEssentials,
        ),
      ]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    expect(find.text('Travel essentials'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('1 of 2 packed'), findsOneWidget);
  });

  testWidgets('shows the essential badge on flagged items', (tester) async {
    final repo = FakeChecklistRepository()
      ..itemsResult = Right([
        buildChecklistItemEntity(id: 'i1', isEssential: true),
      ]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    expect(find.text('Essential'), findsOneWidget);
  });

  testWidgets('tapping the check circle toggles the item', (tester) async {
    final repo = FakeChecklistRepository()
      ..itemsResult = Right([buildChecklistItemEntity(id: 'i1')]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('checklist-item-check-i1')));
    await tester.pumpAndSettle();

    expect(repo.toggleCallCount, 1);
  });

  testWidgets('tapping the item title toggles the item', (tester) async {
    final repo = FakeChecklistRepository()
      ..itemsResult = Right([
        buildChecklistItemEntity(id: 'i1', title: 'Passport'),
      ]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Passport'));
    await tester.pumpAndSettle();

    expect(repo.toggleCallCount, 1);
    expect(find.text('1 of 1 packed'), findsOneWidget);
  });

  testWidgets('checking an item updates the packed progress label', (
    tester,
  ) async {
    final repo = FakeChecklistRepository()
      ..itemsResult = Right([buildChecklistItemEntity(id: 'i1')]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    expect(find.text('0 of 1 packed'), findsOneWidget);

    await tester.tap(find.byKey(const Key('checklist-item-check-i1')));
    await tester.pumpAndSettle();

    expect(find.text('1 of 1 packed'), findsOneWidget);
  });

  testWidgets('checking an item shows the star toast', (tester) async {
    final repo = FakeChecklistRepository()
      ..itemsResult = Right([buildChecklistItemEntity(id: 'i1')]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('checklist-item-check-i1')));
    await tester.pump();

    expect(find.text('✦ Packed — nice'), findsOneWidget);
  });

  testWidgets('unchecking an item does not show the star toast', (
    tester,
  ) async {
    final repo = FakeChecklistRepository()
      ..itemsResult = Right([
        buildChecklistItemEntity(id: 'i1', isChecked: true),
      ]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('checklist-item-check-i1')));
    await tester.pump();

    expect(find.text('✦ Packed — nice'), findsNothing);
  });

  testWidgets(
    'submitting the add-item input via the keyboard done action adds to '
    'the selected category',
    (tester) async {
      final repo = FakeChecklistRepository()
        ..itemsResult = Right([buildChecklistItemEntity(id: 'i1')]);
      await _pump(tester, repo: repo);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Sunglasses');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(repo.addCustomItemCallCount, 1);
    },
  );

  testWidgets(
    'tapping the visible submit button adds to the selected category and '
    'clears the input',
    (tester) async {
      final repo = FakeChecklistRepository()
        ..itemsResult = Right([buildChecklistItemEntity(id: 'i1')]);
      await _pump(tester, repo: repo);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Sunglasses');
      await tester.tap(find.byKey(const Key('checklist-add-item-submit')));
      await tester.pumpAndSettle();

      expect(repo.addCustomItemCallCount, 1);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, isEmpty);
    },
  );

  testWidgets(
    'tapping the visible submit button with empty text is a no-op',
    (tester) async {
      final repo = FakeChecklistRepository()
        ..itemsResult = Right([buildChecklistItemEntity(id: 'i1')]);
      await _pump(tester, repo: repo);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('checklist-add-item-submit')));
      await tester.pumpAndSettle();

      expect(repo.addCustomItemCallCount, 0);
    },
  );

  testWidgets('shows the empty state for a category with no items', (
    tester,
  ) async {
    final repo = FakeChecklistRepository()..itemsResult = const Right([]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    expect(find.text('No items in this category yet.'), findsOneWidget);
  });

  testWidgets('swiping an item left deletes it', (tester) async {
    final repo = FakeChecklistRepository()
      ..itemsResult = Right([buildChecklistItemEntity(id: 'i1')]);
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const Key('checklist-item-dismiss-i1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(repo.deleteCallCount, 1);
    expect(repo.lastDeletedId, 'i1');
    expect(find.byKey(const Key('checklist-item-dismiss-i1')), findsNothing);
  });

  testWidgets('a failed swipe delete keeps the item and shows an error', (
    tester,
  ) async {
    final repo = FakeChecklistRepository()
      ..itemsResult = Right([buildChecklistItemEntity(id: 'i1')])
      ..deleteResult = const Left(NetworkFailure());
    await _pump(tester, repo: repo);
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const Key('checklist-item-dismiss-i1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(repo.deleteCallCount, 1);
    expect(find.byKey(const Key('checklist-item-dismiss-i1')), findsOneWidget);
    expect(find.text('Please check your connection.'), findsOneWidget);
  });

  testWidgets('Back is pinned, and there while loading and on an error '
      '(#663)', (tester) async {
    tester.view
      ..physicalSize = const Size(375, 667)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = FakeChecklistRepository()
      ..itemsResult = Right([
        for (var i = 0; i < 20; i++) buildChecklistItemEntity(id: 'i$i'),
      ]);
    await _pump(tester, repo: repo);
    expectBackInPlace(tester);
    await tester.pumpAndSettle();
    expect(find.text('CHECKLIST'), findsOneWidget);
    await expectPinnedTopBar(tester);

    await tester.pumpWidget(const SizedBox());
    await _pump(
      tester,
      repo: FakeChecklistRepository()
        ..itemsResult = const Left(NetworkFailure()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expectBackInPlace(tester);
  });
}
