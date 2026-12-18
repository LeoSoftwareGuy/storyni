import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/features/bonus/presentation/providers/bonus_task_providers.dart';
import 'package:traviato/features/journal/presentation/controllers/journal_controller.dart';
import 'package:traviato/features/journal/presentation/providers/journal_note_providers.dart';
import 'package:traviato/features/photo/domain/entities/photo_entity.dart';
import 'package:traviato/features/photo/presentation/pages/photo_viewer_page.dart';
import 'package:traviato/features/photo/presentation/providers/photo_providers.dart';
import 'package:traviato/features/quest/presentation/providers/quest_providers.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';

import '../../../bonus/fakes/fake_bonus_task_repository.dart';
import '../../../journal/fakes/fake_journal_note_repository.dart';
import '../../../quest/fakes/fake_quest_repository.dart';
import '../../../trip/fakes/fake_trip_repository.dart';
import '../../fakes/fake_photo_repository.dart';

const _tripId = 't1';

/// 20 photos on one day, all shown in the film.
final _photos = [
  for (var i = 0; i < 20; i++)
    buildPhotoEntity(
      id: 'p$i',
      tripId: _tripId,
      dayDate: DateTime(2026, 6, 1),
      takenAt: DateTime.utc(2026, 6, 1, 8, i),
    ),
];

class _Opener extends ConsumerWidget {
  const _Opener({required this.initialIndex});

  final int initialIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(journalControllerProvider(_tripId)).value?.photos;
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: photos == null
              ? null
              : () => PhotoViewerPage.show(
                  context,
                  photos: photos,
                  initialIndex: initialIndex,
                  filmTripId: _tripId,
                ),
          child: const Text('Open'),
        ),
      ),
    );
  }
}

Future<ProviderContainer> _open(
  WidgetTester tester, {
  required FakePhotoRepository photoRepo,
  int initialIndex = 0,
}) async {
  late final ProviderContainer container;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tripRepositoryProvider.overrideWithValue(FakeTripRepository()),
        photoRepositoryProvider.overrideWithValue(photoRepo),
        journalNoteRepositoryProvider.overrideWithValue(
          FakeJournalNoteRepository(),
        ),
        questRepositoryProvider.overrideWithValue(FakeQuestRepository()),
        bonusTaskRepositoryProvider.overrideWithValue(
          FakeBonusTaskRepository(),
        ),
      ],
      child: Builder(
        builder: (context) {
          container = ProviderScope.containerOf(context);
          return MaterialApp(home: _Opener(initialIndex: initialIndex));
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('photo viewer film choice (#294, #577)', () {
    testWidgets('starts on Show in the film, with no hint', (tester) async {
      final repo = FakePhotoRepository()..photosResult = Right(_photos);
      await _open(tester, photoRepo: repo);

      expect(find.byKey(const Key('film-choice-panel')), findsOneWidget);
      expect(find.text('Show in the film'), findsOneWidget);
      expect(find.text("Don't show"), findsOneWidget);
      expect(find.byKey(const Key('film-choice-hint')), findsNothing);
      expect(find.byKey(const Key('photo-viewer-left-out-pill')), findsNothing);
    });

    testWidgets("Don't show saves at once and dims the photo, no snackbar", (
      tester,
    ) async {
      final repo = FakePhotoRepository()..photosResult = Right(_photos);
      final container = await _open(tester, photoRepo: repo);

      await tester.tap(find.byKey(const Key('film-choice-hide')));
      await tester.pump();

      expect(repo.inFilmCalls, [('p0', false)]);
      // Only the pill and the helper line say it (#300: no snackbar).
      expect(find.text('Left out of the film'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(
        find.byKey(const Key('photo-viewer-left-out-pill')),
        findsOneWidget,
      );
      expect(
        find.text('This photo stays in your journal, just not in the film.'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();

      final journalPhoto = container
          .read(journalControllerProvider(_tripId))
          .value!
          .photos
          .firstWhere((PhotoEntity p) => p.id == 'p0');
      expect(journalPhoto.inFilm, isFalse);
    });

    testWidgets('Show in the film puts a hidden photo back', (tester) async {
      final repo = FakePhotoRepository()..photosResult = Right(_photos);
      await _open(tester, photoRepo: repo);

      await tester.tap(find.byKey(const Key('film-choice-hide')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('film-choice-show')));
      await tester.pumpAndSettle();

      expect(repo.inFilmCalls, [('p0', false), ('p0', true)]);
      expect(find.byKey(const Key('film-choice-hint')), findsNothing);
      expect(find.byKey(const Key('photo-viewer-left-out-pill')), findsNothing);
    });
  });
}
