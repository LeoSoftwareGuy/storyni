import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/widgets/glass/glass_text_button.dart';
import 'package:traviato/features/bonus/presentation/providers/bonus_task_providers.dart';
import 'package:traviato/features/journal/presentation/controllers/journal_controller.dart';
import 'package:traviato/features/journal/presentation/providers/journal_note_providers.dart';
import 'package:traviato/features/photo/presentation/pages/photo_view_screen.dart';
import 'package:traviato/features/photo/presentation/providers/photo_providers.dart';
import 'package:traviato/features/quest/presentation/providers/quest_providers.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';
import 'package:traviato/features/wrap_up/presentation/providers/wrap_up_providers.dart';

import '../../../../helpers/field_border.dart';
import '../../../bonus/fakes/fake_bonus_task_repository.dart';
import '../../../journal/fakes/fake_journal_note_repository.dart';
import '../../../quest/fakes/fake_quest_repository.dart';
import '../../../trip/fakes/fake_trip_repository.dart';
import '../../../wrap_up/fakes/fake_wrap_up_repository.dart';
import '../../fakes/fake_photo_repository.dart';

const _tripId = 't1';

/// Three photos on one day.
final _photos = [
  for (var i = 0; i < 3; i++)
    buildPhotoEntity(
      id: 'p$i',
      tripId: _tripId,
      dayDate: DateTime(2026, 6, 1),
      takenAt: DateTime.utc(2026, 6, 1, 8, i),
    ),
];

class _Opener extends ConsumerWidget {
  const _Opener({required this.photoId});

  final String photoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready =
        ref.watch(journalControllerProvider(_tripId)).value?.photos != null;
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: ready
              ? () => PhotoViewScreen.show(
                  context,
                  tripId: _tripId,
                  photoId: photoId,
                )
              : null,
          child: const Text('Open'),
        ),
      ),
    );
  }
}

Future<void> _open(
  WidgetTester tester, {
  required FakePhotoRepository photoRepo,
  FakeJournalNoteRepository? noteRepo,
  String photoId = 'p0',
  FakeWrapUpRepository? keptFilm,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tripRepositoryProvider.overrideWithValue(
          keptFilm == null
              ? FakeTripRepository()
              : (FakeTripRepository()
                  ..tripCardResult = Right(
                    buildTripCard(
                      id: _tripId,
                      wrapUpPublishedAt: DateTime(2026, 9),
                    ),
                  )),
        ),
        wrapUpRepositoryProvider.overrideWithValue(
          keptFilm ?? FakeWrapUpRepository(),
        ),
        photoRepositoryProvider.overrideWithValue(photoRepo),
        journalNoteRepositoryProvider.overrideWithValue(
          noteRepo ?? FakeJournalNoteRepository(),
        ),
        questRepositoryProvider.overrideWithValue(FakeQuestRepository()),
        bonusTaskRepositoryProvider.overrideWithValue(
          FakeBonusTaskRepository(),
        ),
      ],
      child: MaterialApp(home: _Opener(photoId: photoId)),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

FakePhotoRepository _repo() =>
    FakePhotoRepository()..photosResult = Right(_photos);

void main() {
  group('photo view (#577)', () {
    testWidgets('default: count, film toggle on, empty note, no overlay', (
      tester,
    ) async {
      await _open(tester, photoRepo: _repo());

      expect(find.byKey(const Key('photo-view-count')), findsOneWidget);
      expect(find.text('1 / 3'), findsOneWidget);
      expect(find.byKey(const Key('film-toggle')), findsOneWidget);
      expect(find.byKey(const Key('film-toggle-hint')), findsNothing);
      expect(find.byKey(const Key('photo-view-dimmed')), findsNothing);
      expect(find.byKey(const Key('photo-note-placeholder')), findsOneWidget);
      expect(find.byKey(const Key('photo-time-row')), findsOneWidget);
    });

    testWidgets("Don't show saves at once and dims the photo", (tester) async {
      final repo = _repo();
      await _open(tester, photoRepo: repo);

      await tester.tap(find.byKey(const Key('film-toggle-hide')));
      await tester.pumpAndSettle();

      expect(repo.inFilmCalls, [('p0', false)]);
      expect(find.byKey(const Key('photo-view-dimmed')), findsOneWidget);
      expect(find.byKey(const Key('film-toggle-hint')), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a photo left out opens dimmed', (tester) async {
      final repo = FakePhotoRepository()
        ..photosResult = Right([
          buildPhotoEntity(
            id: 'p0',
            tripId: _tripId,
            dayDate: DateTime(2026, 6, 1),
            inFilm: false,
          ),
        ]);
      await _open(tester, photoRepo: repo);

      expect(find.byKey(const Key('photo-view-dimmed')), findsOneWidget);
    });

    testWidgets('the ‹ › buttons step through the day and disable at the '
        'ends', (tester) async {
      await _open(tester, photoRepo: _repo());

      await tester.tap(find.byKey(const Key('photo-view-next')));
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);

      await tester.tap(find.byKey(const Key('photo-view-next')));
      await tester.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);

      await tester.tap(find.byKey(const Key('photo-view-next')));
      await tester.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);

      await tester.tap(find.byKey(const Key('photo-view-previous')));
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);
    });

    testWidgets('swiping moves to the next photo', (tester) async {
      await _open(tester, photoRepo: _repo());

      await tester.fling(
        find.byKey(const Key('photo-view-pager')),
        const Offset(-400, 0),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('2 / 3'), findsOneWidget);
    });

    testWidgets('Close pops the screen', (tester) async {
      await _open(tester, photoRepo: _repo());

      await tester.tap(find.byKey(const Key('photo-view-close')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('photo-view')), findsNothing);
    });
  });

  group('photo note (#577)', () {
    testWidgets('tapping the card opens the editor; Done is disabled while '
        'empty', (tester) async {
      await _open(tester, photoRepo: _repo());

      await tester.tap(find.byKey(const Key('photo-note-card')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('photo-note-editor')), findsOneWidget);
      expect(find.byKey(const Key('photo-note-field')), findsOneWidget);
      expect(find.byKey(const Key('photo-note-counter')), findsOneWidget);
      expectNoFieldBorder(tester, find.byKey(const Key('photo-note-field')));

      VoidCallback? done() => tester
          .widget<GlassTextButton>(find.byKey(const Key('photo-note-done')))
          .onPressed;
      expect(done(), isNull);
      await tester.enterText(find.byKey(const Key('photo-note-field')), 'x');
      await tester.pump();
      expect(done(), isNotNull);
    });

    testWidgets('Done saves a new note on the photo', (tester) async {
      final noteRepo = FakeJournalNoteRepository();
      await _open(tester, photoRepo: _repo(), noteRepo: noteRepo);

      await tester.tap(find.byKey(const Key('photo-note-card')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('photo-note-field')),
        'Boats everywhere.',
      );
      await tester.pump(); // enables Done
      await tester.tap(find.byKey(const Key('photo-note-done')));
      await tester.pumpAndSettle();

      expect(noteRepo.lastCreatedPhotoId, 'p0');
      expect(find.byKey(const Key('photo-note-editor')), findsNothing);
      expect(find.text('Boats everywhere.'), findsOneWidget);
    });

    testWidgets('Cancel leaves the note alone', (tester) async {
      final noteRepo = FakeJournalNoteRepository();
      await _open(tester, photoRepo: _repo(), noteRepo: noteRepo);

      await tester.tap(find.byKey(const Key('photo-note-card')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('photo-note-field')), 'x');
      await tester.tap(find.byKey(const Key('photo-note-cancel')));
      await tester.pumpAndSettle();

      expect(noteRepo.upsertNoteCallCount, 0);
      expect(find.byKey(const Key('photo-note-placeholder')), findsOneWidget);
    });
  });

  group('several notes on one photo (#577)', () {
    FakeJournalNoteRepository twoNotes() =>
        FakeJournalNoteRepository()
          ..notesForTripResult = Right([
            buildJournalNoteEntity(
              id: 'n1',
              tripId: _tripId,
              dayDate: DateTime(2026, 6, 1),
              content: 'First note.',
              photoId: 'p0',
              createdAt: DateTime.utc(2026, 6, 1, 9),
            ),
            buildJournalNoteEntity(
              id: 'n2',
              tripId: _tripId,
              dayDate: DateTime(2026, 6, 1),
              content: 'Second note.',
              photoId: 'p0',
              createdAt: DateTime.utc(2026, 6, 1, 10),
            ),
          ]);

    testWidgets('every note shows, stacked, with a card to add another', (
      tester,
    ) async {
      await _open(tester, photoRepo: _repo(), noteRepo: twoNotes());

      expect(find.byKey(const Key('photo-note-n1')), findsOneWidget);
      expect(find.byKey(const Key('photo-note-n2')), findsOneWidget);
      expect(find.byKey(const Key('photo-notes-list')), findsOneWidget);
    });

    testWidgets('each note edits on its own', (tester) async {
      final noteRepo = twoNotes();
      await _open(tester, photoRepo: _repo(), noteRepo: noteRepo);

      await tester.ensureVisible(find.byKey(const Key('photo-note-n2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('photo-note-n2')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('photo-note-field')),
        'Second, edited.',
      );
      await tester.tap(find.byKey(const Key('photo-note-done')));
      await tester.pumpAndSettle();

      expect(noteRepo.lastUpdatedNoteId, 'n2');
      expect(noteRepo.lastUpsertedContent, 'Second, edited.');
    });
  });

  group('delete (#577)', () {
    testWidgets('Keep it closes the sheet and deletes nothing', (tester) async {
      final repo = _repo();
      await _open(tester, photoRepo: repo);

      await tester.tap(find.byKey(const Key('photo-view-delete')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('photo-delete-sheet')), findsOneWidget);
      expect(find.byKey(const Key('photo-delete-film')), findsNothing);

      await tester.tap(find.byKey(const Key('photo-delete-keep')));
      await tester.pumpAndSettle();

      expect(repo.deletedPhotoIds, isEmpty);
      expect(find.byKey(const Key('photo-delete-sheet')), findsNothing);
      expect(find.byKey(const Key('photo-view')), findsOneWidget);
    });

    testWidgets('Delete removes it and shows the next photo', (tester) async {
      final repo = _repo();
      await _open(tester, photoRepo: repo);

      await tester.tap(find.byKey(const Key('photo-view-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('photo-delete-confirm')));
      await tester.pumpAndSettle();

      expect(repo.deletedPhotoIds, ['p0']);
      expect(find.text('1 / 2'), findsOneWidget);
    });

    testWidgets('on a kept film the sheet says it updates, and it does '
        '(#684)', (tester) async {
      final film = FakeWrapUpRepository();
      await _open(tester, photoRepo: _repo(), keptFilm: film);

      await tester.tap(find.byKey(const Key('photo-view-delete')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('photo-delete-film')), findsOneWidget);
      await tester.tap(find.byKey(const Key('photo-delete-confirm')));
      await tester.pumpAndSettle();

      expect(film.rebuildKeptCallCount, 1);
    });

    testWidgets('deleting the only photo closes the screen', (tester) async {
      final repo = FakePhotoRepository()..photosResult = Right([_photos.first]);
      await _open(tester, photoRepo: repo);

      await tester.tap(find.byKey(const Key('photo-view-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('photo-delete-confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('photo-view')), findsNothing);
    });
  });

  testWidgets('the time row opens the time picker', (tester) async {
    await _open(tester, photoRepo: _repo());

    await tester.tap(find.byKey(const Key('photo-time-row')));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(const Key('photo-time-row')), findsOneWidget);
    expect(find.byKey(const Key('time-picker-period')), findsOneWidget);
  });
}
