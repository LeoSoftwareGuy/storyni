import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/events/global_event.dart';
import 'package:traviato/core/events/global_event_bus.dart';
import 'package:traviato/features/photo/domain/entities/photo_entity.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_entity.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_moment.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_sky.dart';
import 'package:traviato/features/photo/presentation/providers/photo_providers.dart';
import 'package:traviato/features/settings/domain/app_language.dart';
import 'package:traviato/features/settings/presentation/providers/settings_providers.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_dates.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_invitation.dart';
import 'package:traviato/features/wrap_up/presentation/controllers/wrap_up_controller.dart';
import 'package:traviato/features/wrap_up/presentation/providers/wrap_up_providers.dart';

import '../../../storyni_director/fakes/fake_storyni_director_controller.dart';
import '../../../photo/fakes/fake_photo_repository.dart';
import '../../../trip/fakes/fake_trip_repository.dart';
import '../../fakes/fake_wrap_up_repository.dart';

void main() {
  // The UI language resolves against the device locales (#250).
  TestWidgetsFlutterBinding.ensureInitialized();

  // Baked before #186: a single-day trip stored as "12–12 August 2026" and
  // "1 days.".
  final staleWrapUp = buildWrapUpEntity(
    dates: WrapUpDates(
      startDate: DateTime(2026, 8, 12),
      endDate: DateTime(2026, 8, 12),
      formatted: '12–12 August 2026',
    ),
    invitation: const WrapUpInvitation(
      line1: '1 days.',
      line2: 'One bright day.',
    ),
  );

  ProviderContainer container(
    FakeTripRepository tripRepo, {
    WrapUpEntity? wrapUp,
    List<PhotoEntity> photos = const [],
    FakeWrapUpRepository? wrapUpRepo,
    AppLanguage language = AppLanguage.en,
  }) {
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        storyniDirectorControllerProvider.overrideWith(
          FakeStoryniDirectorController.new,
        ),
        initialAppLanguageProvider.overrideWithValue(language),
        wrapUpRepositoryProvider.overrideWithValue(
          (wrapUpRepo ?? FakeWrapUpRepository())
            ..getOrGenerateResult = Right(wrapUp ?? staleWrapUp),
        ),
        photoRepositoryProvider.overrideWithValue(
          FakePhotoRepository()..photosResult = Right(photos),
        ),
        tripRepositoryProvider.overrideWithValue(tripRepo),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('re-derives the date line and day count from live trip dates', () async {
    // The trip was shifted after the wrap-up was generated.
    final tripRepo = FakeTripRepository()
      ..tripCardResult = Right(
        buildTripCard(
          id: 't1',
          startDate: DateTime(2026, 8, 13),
          endDate: DateTime(2026, 8, 17),
        ),
      );

    final state = await container(
      tripRepo,
    ).read(wrapUpControllerProvider('t1').future);

    expect(state.wrapUp.dates.formatted, '13–17 August 2026');
    expect(state.wrapUp.invitation.line1, 'Five days.');
    // The AI-written line is left alone.
    expect(state.wrapUp.invitation.line2, 'One bright day.');
  });

  test('falls back to the stored dates when the trip fetch fails', () async {
    final tripRepo = FakeTripRepository()
      ..tripCardResult = const Left(NetworkFailure());

    final state = await container(
      tripRepo,
    ).read(wrapUpControllerProvider('t1').future);

    expect(state.wrapUp.dates.formatted, '12 August 2026');
    expect(state.wrapUp.invitation.line1, 'One day.');
  });

  test('never plays a photo that no longer exists (#187)', () async {
    // A kept-forever wrap-up still references a photo deleted since.
    final published = buildWrapUpEntity(
      publishedAt: DateTime(2026, 6, 7),
      moments: const [
        WrapUpMoment(photoId: 'kept'),
        WrapUpMoment(photoId: 'deleted'),
      ],
    );

    final state = await container(
      FakeTripRepository(),
      wrapUp: published,
      photos: [buildPhotoEntity(id: 'kept', imageUrl: 'https://x/kept.jpg')],
    ).read(wrapUpControllerProvider('t1').future);

    expect(state.wrapUp.moments.map((m) => m.photoId), ['kept']);
  });

  test(
    'builds the Sky Story film from content.sky and the photos (#345)',
    () async {
      final wrapUp = buildWrapUpEntity(
        sky: WrapUpSky(
          isFromDirector: true,
          title: 'Lisbon',
          firstName: 'Jonas',
          pages: [
            WrapUpSkyPage(
              firstDay: 1,
              date: DateTime(2026, 6, 12),
              photoCount: 2,
              heroPhotoId: 'hero',
              extraPhotoIds: const ['no-url', 'extra'],
              note: 'A note.',
            ),
          ],
        ),
      );

      final state = await container(
        FakeTripRepository(),
        wrapUp: wrapUp,
        photos: [
          buildPhotoEntity(
            id: 'hero',
            imageUrl: 'https://x/hero.jpg',
            placeText: 'Alfama',
            takenAt: DateTime.utc(2026, 6, 12, 9),
          ),
          buildPhotoEntity(id: 'no-url'),
          buildPhotoEntity(id: 'extra', imageUrl: 'https://x/extra.jpg'),
        ],
      ).read(wrapUpControllerProvider('t1').future);

      final page = state.skyStory!.pages.single;
      expect(page.hero.place, 'Alfama');
      expect(page.hero.takenAt, DateTime.utc(2026, 6, 12, 9).toLocal());
      // A photo without a URL can't be shown, so it's skipped.
      expect(page.extras.map((p) => p.id), ['extra']);
      expect(page.signature, 'Jonas');
    },
  );

  test('no content.sky, no Sky Story', () async {
    final state = await container(
      FakeTripRepository(),
    ).read(wrapUpControllerProvider('t1').future);
    expect(state.skyStory, isNull);
  });

  test('asks for the wrap-up in the UI language (#250)', () async {
    final wrapUpRepo = FakeWrapUpRepository();
    await container(
      FakeTripRepository(),
      wrapUpRepo: wrapUpRepo,
      language: AppLanguage.ru,
    ).read(wrapUpControllerProvider('t1').future);

    expect(wrapUpRepo.lastLanguage, 'ru');
  });

  group('kept film out of date (#294)', () {
    final builtAt = DateTime.utc(2026, 8, 20, 12);
    final kept = buildWrapUpEntity(
      generatedAt: builtAt,
      publishedAt: DateTime.utc(2026, 8, 20, 13),
      moments: const [WrapUpMoment(photoId: 'p1')],
    );

    test('is flagged when a pick changed after the film was built', () async {
      final c = container(
        FakeTripRepository(),
        wrapUp: kept,
        photos: [
          buildPhotoEntity(
            id: 'p1',
            inFilm: false,
            filmPickSetAt: builtAt.add(const Duration(hours: 1)),
          ),
        ],
      );

      final state = await c.read(wrapUpControllerProvider('t1').future);

      expect(state.isOutOfDate, isTrue);
    });

    test('is flagged when a photo the film shows was deleted', () async {
      final c = container(FakeTripRepository(), wrapUp: kept);

      final state = await c.read(wrapUpControllerProvider('t1').future);

      expect(state.isOutOfDate, isTrue);
      // ...and the film itself still never plays the gone photo.
      expect(state.wrapUp.moments, isEmpty);
    });

    test('an untouched kept film is up to date', () async {
      final c = container(
        FakeTripRepository(),
        wrapUp: kept,
        photos: [buildPhotoEntity(id: 'p1')],
      );

      final state = await c.read(wrapUpControllerProvider('t1').future);

      expect(state.isOutOfDate, isFalse);
    });

    test("reloads when this memory's film photos change", () async {
      final wrapUpRepo = FakeWrapUpRepository();
      final c = container(
        FakeTripRepository(),
        wrapUp: kept,
        photos: [buildPhotoEntity(id: 'p1')],
        wrapUpRepo: wrapUpRepo,
      );
      c.listen(wrapUpControllerProvider('t1'), (_, _) {});
      await c.read(wrapUpControllerProvider('t1').future);
      expect(wrapUpRepo.getOrGenerateCallCount, 1);

      c
          .read(globalEventBusProvider)
          .add(const FilmPhotosChangedDispatched(tripId: 'other'));
      await Future<void>.delayed(Duration.zero);
      await c.read(wrapUpControllerProvider('t1').future);
      expect(wrapUpRepo.getOrGenerateCallCount, 1);

      c
          .read(globalEventBusProvider)
          .add(const FilmPhotosChangedDispatched(tripId: 't1'));
      await Future<void>.delayed(Duration.zero);
      await c.read(wrapUpControllerProvider('t1').future);
      expect(wrapUpRepo.getOrGenerateCallCount, 2);
    });
  });
}
