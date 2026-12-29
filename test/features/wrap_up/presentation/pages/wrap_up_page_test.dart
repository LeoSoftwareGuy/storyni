import 'dart:io';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:traviato/features/analytics/presentation/controllers/analytics_consent_controller.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';
import 'package:traviato/core/config/router/route_constants.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/events/global_event.dart';
import 'package:traviato/core/events/global_event_bus.dart';
import 'package:traviato/core/theme/app_motion.dart';
import 'package:traviato/core/theme/app_theme.dart';
import 'package:traviato/core/widgets/glass/glass_scope.dart';
import 'package:traviato/features/photo/presentation/providers/photo_providers.dart';
import 'package:traviato/features/subscription/domain/entities/film_access_entity.dart';
import 'package:traviato/features/subscription/domain/entities/film_option_entity.dart';
import 'package:traviato/features/subscription/domain/entities/film_purchase_result.dart';
import 'package:traviato/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';
import 'package:traviato/features/subscription/data/film_pass_links.dart';
import 'package:traviato/features/wrap_up/domain/entities/film_preview_days.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_cover_photo.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_entity.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_moment.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_golden_vows.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_neon_night.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_sky.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_field_notes_model.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples_data.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_first_snow_model.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_sunkissed_model.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples_data.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_loop.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/wrap_up_film_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/pages/wrap_up_page.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_fallback_log.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_video_encoder.dart';
import 'package:traviato/features/wrap_up/presentation/providers/client_event_providers.dart';
import 'package:traviato/features/wrap_up/presentation/providers/wrap_up_providers.dart';

import '../../../analytics/fakes/fake_analytics_client.dart';
import '../../../storyni_director/fakes/fake_storyni_director_controller.dart';
import '../../../photo/fakes/fake_photo_repository.dart';
import '../../../subscription/fakes/fake_film_access_repository.dart';
import '../../../trip/fakes/fake_trip_repository.dart';
import '../../../subscription/fakes/fake_film_purchase_repository.dart';
import '../../fakes/fake_client_event_repository.dart';
import '../../fakes/fake_film_music_player.dart';
import '../../fakes/fake_wrap_up_repository.dart';

Future<void> _pump(
  WidgetTester tester, {
  required FakeWrapUpRepository wrapUpRepo,
  FakePhotoRepository? photoRepo,
  FakeTripRepository? tripRepo,
  GlobalEventBus? eventBus,
  FakeFilmAccessRepository? filmAccessRepo,
  FakeFilmPurchaseRepository? filmPurchaseRepo,
  FakeClientEventRepository? clientEvents,
  FakeStoryniDirectorController? director,
  String initialLocation = '/wrap-up',
  bool building = false,
  RecordingAnalytics? analytics,
}) async {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/wrap-up',
        builder: (context, state) => WrapUpPage(
          tripId: 't1',
          skyMusic: FakeFilmMusicPlayer.new,
          goldenVowsMusic: FakeFilmMusicPlayer.new,
          neonNightMusic: FakeFilmMusicPlayer.new,
          fieldNotesMusic: FakeFilmMusicPlayer.new,
          firstSnowMusic: FakeFilmMusicPlayer.new,
          sunkissedMusic: FakeFilmMusicPlayer.new,
          showsBuildingScreen: building,
          openedFromMemory:
              state.uri.queryParameters[RouteQuery.from] ==
              RouteQuery.fromMemory,
        ),
      ),
      // Where the film was opened from, for the close/back tests (#279).
      GoRoute(
        path: '/opener',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/wrap-up'),
            child: const Text('Opener'),
          ),
        ),
      ),
      GoRoute(
        path: '/memory/:tripId',
        name: RouteNames.keptMemory,
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/wrap-up?from=memory'),
            child: const Text('Memory page'),
          ),
        ),
      ),
      GoRoute(
        path: '/home',
        name: RouteNames.home,
        builder: (context, state) => const Scaffold(body: Text('Home')),
      ),
      GoRoute(
        path: '/memory/:tripId/journal',
        name: RouteNames.tripJournal,
        builder: (context, state) => const Scaffold(body: Text('Journal')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      // Riverpod 3's default auto-retry-on-error would otherwise leave the
      // failure test stuck in a loading state until retries exhaust.
      retry: (_, _) => null,
      overrides: [
        storyniDirectorControllerProvider.overrideWith(
          () => director ?? FakeStoryniDirectorController(),
        ),
        wrapUpRepositoryProvider.overrideWithValue(wrapUpRepo),
        if (analytics != null)
          analyticsConsentControllerProvider.overrideWith(() => analytics),
        photoRepositoryProvider.overrideWithValue(
          photoRepo ?? (FakePhotoRepository()..photosResult = const Right([])),
        ),
        tripRepositoryProvider.overrideWithValue(
          tripRepo ?? FakeTripRepository(),
        ),
        if (eventBus != null)
          globalEventBusProvider.overrideWithValue(eventBus),
        filmAccessRepositoryProvider.overrideWithValue(
          filmAccessRepo ?? FakeFilmAccessRepository(),
        ),
        filmPurchaseRepositoryProvider.overrideWithValue(
          filmPurchaseRepo ?? FakeFilmPurchaseRepository(),
        ),
        filmFallbackLogProvider.overrideWithValue(
          FilmFallbackLog(
            repository: clientEvents ?? FakeClientEventRepository(),
            deviceState: () async => const FilmDeviceState(
              thermal: 0,
              lowPower: false,
              memoryMb: 0,
              model: 'iPhone18,2',
              appVersion: '1.0.0 (12)',
            ),
          ),
        ),
        filmPassLinksProvider.overrideWithValue(
          FilmPassLinks(terms: Uri.parse('https://example.com/terms')),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    ),
  );
}

/// The HUD (close/Open journal/Keep forever) renders as soon as the wrap-up
/// data loads — independent of the film canvas's own asset-prep future —
/// so a bounded pump loop is enough for it. Never `pumpAndSettle`: once the
/// canvas mounts it runs an infinite looping `AnimationController`, which
/// `pumpAndSettle` (waits for *no* scheduled frames) would hang on forever.
Future<void> _settle(WidgetTester tester, {int iterations = 10}) async {
  for (var i = 0; i < iterations; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// The film's controls fade out after a few seconds (#479); a tap on the
/// film brings them back, as a user would before reaching for one.
Future<void> _revealHud(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('wrap-up-film-tap')));
  await tester.pump();
}

double _hudOpacity(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(find.byKey(const Key('wrap-up-film-hud-fade')))
    .opacity;

void main() {
  // First in the file (as the old generating view's test was): the first
  // test to draw the serif takes google_fonts' failed fetch in tests.
  group('the building screen (#618)', () {
    final sky = WrapUpSky(
      isFromDirector: true,
      title: 'Lisbon',
      firstName: 'Jonas',
      pages: [
        WrapUpSkyPage(
          firstDay: 1,
          date: DateTime(2026, 6, 12),
          photoCount: 1,
          heroPhotoId: 'hero',
          note: 'A note.',
        ),
      ],
    );
    final photos = FakePhotoRepository()
      ..photosResult = Right([
        buildPhotoEntity(id: 'hero', imageUrl: 'https://x/hero.jpg'),
      ]);
    FakeWrapUpRepository skyRepo() =>
        FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(coverPhoto: const WrapUpCoverPhoto(), sky: sky),
          );
    final headline = find.byKey(const Key('film-building-headline'));

    Future<void> pumpFor(WidgetTester tester, Duration d) async {
      for (
        var t = Duration.zero;
        t < d;
        t += const Duration(milliseconds: 50)
      ) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('it stays at least 1.2 s, then lifts off into the film', (
      tester,
    ) async {
      final filmAccess = FakeFilmAccessRepository();
      await _pump(
        tester,
        wrapUpRepo: skyRepo()..delay = const Duration(milliseconds: 300),
        photoRepo: photos,
        filmAccessRepo: filmAccess,
        building: true,
      );
      await tester.pump();
      expect(find.text('Making your film'), findsOneWidget);
      expect(find.text('Gathering your photos'), findsOneWidget);
      // The film is in behind it at 0.3 s, held on its first frame; the
      // controls and start_film wait for the handoff.
      await pumpFor(tester, const Duration(milliseconds: 600));
      expect(find.byType(SkyStoryCanvas), findsOneWidget);
      expect(headline, findsOneWidget);
      // The controls are built under it, hidden.
      expect(find.text('Keep forever').hitTestable(), findsNothing);
      expect(filmAccess.startCalls, isEmpty);

      await pumpFor(tester, const Duration(milliseconds: 1600));
      expect(headline, findsNothing);
      expect(find.text('Keep forever').hitTestable(), findsOneWidget);
      expect(filmAccess.startCalls, hasLength(1));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('offline: it comes down and says to check the connection', (
      tester,
    ) async {
      final repo = FakeWrapUpRepository()
        ..getOrGenerateResult = const Left(NetworkFailure());
      await _pump(tester, wrapUpRepo: repo, building: true);
      await pumpFor(tester, const Duration(seconds: 3));
      expect(find.text('We couldn’t make your film'), findsOneWidget);
      expect(
        find.text('Check your connection and try again.'),
        findsOneWidget,
      );

      // Try again starts a new build.
      repo.getOrGenerateResult = null;
      await tester.tap(find.byKey(const Key('film-building-try-again')));
      await tester.pump();
      expect(repo.getOrGenerateCallCount, 2);
      expect(find.text('Making your film'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('any other failure: the headline and Try again alone', (
      tester,
    ) async {
      final repo = FakeWrapUpRepository()
        ..getOrGenerateResult = const Left(
          ServerFailure(message: 'Boom.'),
        );
      await _pump(tester, wrapUpRepo: repo, building: true);
      await pumpFor(tester, const Duration(seconds: 3));
      expect(find.text('We couldn’t make your film'), findsOneWidget);
      expect(find.text('Check your connection and try again.'), findsNothing);
      expect(find.text('Boom.'), findsNothing);
      expect(find.byKey(const Key('film-building-try-again')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('refused for the Storyni Director: it asks, and Turn on '
        'builds again (#672)', (tester) async {
      final repo = FakeWrapUpRepository()
        ..getOrGenerateResult = const Left(StoryniDirectorOffFailure());
      // The app still thinks it's on: turned off on another phone.
      final director = FakeStoryniDirectorController();
      await _pump(
        tester,
        wrapUpRepo: repo,
        building: true,
        director: director,
      );
      await pumpFor(tester, const Duration(seconds: 1));
      expect(
        find.text('Your film needs the Storyni Director'),
        findsOneWidget,
      );
      expect(find.text('We couldn’t make your film'), findsNothing);

      repo.getOrGenerateResult = null;
      await tester.tap(find.byKey(const Key('director-turn-on')));
      await pumpFor(tester, const Duration(milliseconds: 600));
      expect(director.answers, [true]);
      expect(repo.getOrGenerateCallCount, 2);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('refused for the Storyni Director: Cancel closes the film '
        '(#672)', (tester) async {
      final repo = FakeWrapUpRepository()
        ..getOrGenerateResult = const Left(StoryniDirectorOffFailure());
      await _pump(
        tester,
        wrapUpRepo: repo,
        initialLocation: '/opener',
        building: true,
        director: FakeStoryniDirectorController(enabled: false),
      );
      await tester.tap(find.text('Opener'));
      await pumpFor(tester, const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('director-cancel')));
      await pumpFor(tester, const Duration(seconds: 1));
      expect(find.text('Opener').hitTestable(), findsOneWidget);
      expect(repo.getOrGenerateCallCount, 1);
    });

    testWidgets('Close leaves without cancelling; reopening picks it up', (
      tester,
    ) async {
      final repo = skyRepo()..delay = const Duration(seconds: 3);
      await _pump(
        tester,
        wrapUpRepo: repo,
        photoRepo: photos,
        initialLocation: '/opener',
        building: true,
      );
      await tester.tap(find.text('Opener'));
      await pumpFor(tester, const Duration(milliseconds: 500));
      expect(find.text('Making your film'), findsOneWidget);

      await tester.tap(find.byKey(const Key('film-building-close')));
      await pumpFor(tester, const Duration(milliseconds: 500));
      expect(find.text('Opener'), findsOneWidget);

      // Back before it's done: the same build, not a second one.
      await tester.tap(find.text('Opener'));
      await pumpFor(tester, const Duration(milliseconds: 500));
      expect(find.text('Making your film'), findsOneWidget);
      expect(repo.getOrGenerateCallCount, 1);

      await pumpFor(tester, const Duration(seconds: 4));
      expect(find.text('Keep forever'), findsOneWidget);
      expect(repo.getOrGenerateCallCount, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a film finished while closed opens straight into the film', (
      tester,
    ) async {
      final repo = skyRepo()..delay = const Duration(seconds: 1);
      await _pump(
        tester,
        wrapUpRepo: repo,
        photoRepo: photos,
        initialLocation: '/opener',
        building: true,
      );
      await tester.tap(find.text('Opener'));
      await pumpFor(tester, const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('film-building-close')));
      // Finishes in the background.
      await pumpFor(tester, const Duration(seconds: 2));

      await tester.tap(find.text('Opener'));
      await tester.pump();
      await tester.pump();
      expect(headline, findsNothing);
      expect(repo.getOrGenerateCallCount, 1);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets(
    'the film canvas receives the loaded wrap-up content once assets prep',
    (tester) async {
      // No cover path and no photo urls means asset prep has nothing to
      // precache but the grain tile, so it resolves within a normal
      // fake-async pump loop.
      final wrapUpRepo = FakeWrapUpRepository()
        ..getOrGenerateResult = Right(
          buildWrapUpEntity(coverPhoto: const WrapUpCoverPhoto()),
        );
      await _pump(tester, wrapUpRepo: wrapUpRepo);
      await _settle(tester);
      // `WrapUpFilmGrain.generate()`'s `decodeImageFromPixels` callback is a
      // real engine completion that fake-async `pump()` never drives on its
      // own (same category as real network/asset IO) — let real time pass
      // once to flush it, then pump to apply the resulting rebuild.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await _settle(tester);

      final canvas = tester.widget<WrapUpFilmCanvas>(
        find.byType(WrapUpFilmCanvas),
      );
      expect(canvas.wrapUp.invitation.line1, 'Five days.');
    },
  );

  testWidgets('Keep forever asks first, then publishes and returns Home '
      '(#484)', (tester) async {
    final wrapUpRepo = FakeWrapUpRepository();
    await _pump(tester, wrapUpRepo: wrapUpRepo);
    await _settle(tester);

    final keepForever = find.text('Keep forever');
    expect(keepForever, findsOneWidget);

    await tester.tap(keepForever);
    await _settle(tester);
    expect(find.text('Keep this film forever?'), findsOneWidget);
    expect(
      find.text(
        'Keeping makes this film final. You can still fix its title and '
        'remove photos later.',
      ),
      findsOneWidget,
    );
    expect(wrapUpRepo.publishCallCount, 0);

    await tester.tap(find.byKey(const Key('keep-film-confirm')));
    await _settle(tester);

    expect(wrapUpRepo.publishCallCount, 1);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('"Not yet" keeps the film a draft (#484)', (tester) async {
    final wrapUpRepo = FakeWrapUpRepository();
    await _pump(tester, wrapUpRepo: wrapUpRepo);
    await _settle(tester);

    await tester.tap(find.text('Keep forever'));
    await _settle(tester);
    await tester.tap(find.byKey(const Key('keep-film-not-yet')));
    await _settle(tester);

    expect(wrapUpRepo.publishCallCount, 0);
    expect(find.text('Keep this film forever?'), findsNothing);
  });

  testWidgets('a draft film says it is still changing (#484)', (tester) async {
    await _pump(tester, wrapUpRepo: FakeWrapUpRepository());
    await _settle(tester);

    expect(
      find.text(
        'This film updates as you add photos and notes. Keep it when it '
        'looks right.',
      ),
      findsOneWidget,
    );
  });

  group('controls fade over the film (#479)', () {
    Future<void> pastHideDelay(WidgetTester tester) async {
      await tester.pump(AppMotion.filmHudHideDelay);
      await tester.pump(AppMotion.filmHudFade);
    }

    testWidgets('they fade out after the delay; a tap toggles them', (
      tester,
    ) async {
      await _pump(tester, wrapUpRepo: FakeWrapUpRepository());
      await _settle(tester);
      expect(_hudOpacity(tester), 1);

      await pastHideDelay(tester);
      expect(_hudOpacity(tester), 0);
      // Hidden controls let taps through to the film.
      await tester.tap(find.text('Keep forever'), warnIfMissed: false);
      await tester.pump();
      expect(_hudOpacity(tester), 1);

      await tester.tap(find.byKey(const Key('wrap-up-film-tap')));
      await tester.pump();
      expect(_hudOpacity(tester), 0);

      await _revealHud(tester);
      await pastHideDelay(tester);
      expect(_hudOpacity(tester), 0);
    });

    testWidgets('a finished pass brings them back to stay', (tester) async {
      await _pump(tester, wrapUpRepo: FakeWrapUpRepository());
      await _settle(tester);
      await pastHideDelay(tester);
      expect(_hudOpacity(tester), 0);

      final listener = tester.element(
        find.byWidgetPredicate(
          (w) => w is NotificationListener<FilmLoopNotification>,
        ),
      );
      late Element film;
      listener.visitChildren((child) => film = child);
      const FilmLoopNotification().dispatch(film);
      await tester.pump();
      expect(_hudOpacity(tester), 1);

      await pastHideDelay(tester);
      await pastHideDelay(tester);
      expect(_hudOpacity(tester), 1);
    });

    testWidgets('with VoiceOver / TalkBack on they never hide', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pump(tester, wrapUpRepo: FakeWrapUpRepository());
      await _settle(tester);

      await pastHideDelay(tester);
      expect(_hudOpacity(tester), 1);
      await tester.tap(find.byKey(const Key('wrap-up-film-tap')));
      await tester.pump();
      expect(_hudOpacity(tester), 1);
    });
  });

  testWidgets('analytics: a film watched to its end counts once, and the '
      'refresh cap (#670)', (tester) async {
    final analytics = RecordingAnalytics();
    await _pump(
      tester,
      analytics: analytics,
      wrapUpRepo: FakeWrapUpRepository()
        ..getOrGenerateResult = Right(
          buildWrapUpEntity(
            coverPhoto: const WrapUpCoverPhoto(),
            refreshCapped: true,
          ),
        ),
    );
    await _settle(tester);
    late Element film;
    tester
        .element(
          find.byWidgetPredicate(
            (w) => w is NotificationListener<FilmLoopNotification>,
          ),
        )
        .visitChildren((child) => film = child);
    const FilmLoopNotification().dispatch(film);
    await tester.pump();
    const FilmLoopNotification().dispatch(film);
    await tester.pump();
    expect(analytics.tracked, [
      'refresh_cap_hit',
      'film_watched_to_end film_template=classic is_first_film=true',
    ]);
  });

  group('film refresh rules (#596)', () {
    testWidgets('a draft says it updates as you add photos and notes', (
      tester,
    ) async {
      await _pump(tester, wrapUpRepo: FakeWrapUpRepository());
      await _settle(tester);

      expect(find.byKey(const Key('wrap-up-draft-hint')), findsOneWidget);
      expect(
        find.byKey(const Key('wrap-up-refresh-capped-hint')),
        findsNothing,
      );
    });

    testWidgets('with today\'s refreshes used, the hint says tomorrow', (
      tester,
    ) async {
      await _pump(
        tester,
        wrapUpRepo: FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(
              coverPhoto: const WrapUpCoverPhoto(),
              refreshCapped: true,
            ),
          ),
      );
      await _settle(tester);

      expect(
        find.text(
          'Your newest photos and notes will be fully worked into your '
          'film tomorrow.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('wrap-up-draft-hint')), findsNothing);
    });
  });

  group('kept film (#279)', () {
    FakeWrapUpRepository keptRepo() =>
        FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(
              coverPhoto: const WrapUpCoverPhoto(),
              publishedAt: DateTime(2026, 8, 17),
            ),
          );

    testWidgets('Open memory replaces the film with the memory page', (
      tester,
    ) async {
      await _pump(tester, wrapUpRepo: keptRepo());
      await _settle(tester);

      expect(find.text('Keep forever'), findsNothing);
      // A kept film is final: no "updates as you add" hint (#484).
      expect(find.byKey(const Key('wrap-up-draft-hint')), findsNothing);
      await tester.tap(find.text('Open memory'));
      await _settle(tester, iterations: 30);

      expect(find.text('Memory page'), findsOneWidget);
      expect(find.byType(WrapUpPage), findsNothing);
    });

    testWidgets('opened from the memory page, it leads back there', (
      tester,
    ) async {
      await _pump(
        tester,
        wrapUpRepo: keptRepo(),
        initialLocation: '/memory/t1',
      );
      await tester.tap(find.text('Memory page'));
      await _settle(tester);

      expect(find.text('Open memory'), findsNothing);
      await tester.tap(find.text('Back to memory'));
      await _settle(tester, iterations: 30);

      expect(find.text('Memory page'), findsOneWidget);
      expect(find.byType(WrapUpPage), findsNothing);
    });

    testWidgets('close returns to wherever the film was opened from', (
      tester,
    ) async {
      await _pump(tester, wrapUpRepo: keptRepo(), initialLocation: '/opener');
      await tester.tap(find.text('Opener'));
      await _settle(tester);

      // Over a playing film the glass controls never blur (#663).
      final close = find.byKey(const Key('wrap-up-hud-close'));
      expect(GlassScope.blurOf(tester.element(close)), isFalse);

      await tester.tap(close);
      await _settle(tester);

      expect(find.text('Opener'), findsOneWidget);
    });
  });

  testWidgets(
    'publishing echoes WrapUpPublishedDispatched so Home can update live',
    (tester) async {
      final wrapUpRepo = FakeWrapUpRepository();
      final bus = GlobalEventBus();
      addTearDown(bus.dispose);
      final events = <GlobalEvent>[];
      final sub = bus.stream.listen(events.add);
      addTearDown(sub.cancel);

      await _pump(tester, wrapUpRepo: wrapUpRepo, eventBus: bus);
      await _settle(tester);

      await tester.tap(find.text('Keep forever'));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('keep-film-confirm')));
      await _settle(tester);

      expect(events, hasLength(1));
      final event = events.single as WrapUpPublishedDispatched;
      expect(event.tripId, 't1');
    },
  );

  testWidgets('tapping Open journal navigates to the trip journal', (
    tester,
  ) async {
    final wrapUpRepo = FakeWrapUpRepository();
    await _pump(tester, wrapUpRepo: wrapUpRepo);
    await _settle(tester);

    await tester.tap(find.text('Open journal'));
    await _settle(tester);

    expect(find.text('Journal'), findsOneWidget);
  });

  testWidgets('a failure shows Try again on the building screen', (
    tester,
  ) async {
    final wrapUpRepo = FakeWrapUpRepository()
      ..getOrGenerateResult = const Left(
        AuthenticationFailure(message: 'Session expired.'),
      );
    await _pump(tester, wrapUpRepo: wrapUpRepo);
    await _settle(tester);

    // The building screen's failure (#618), with no server wording.
    expect(find.text('We couldn’t make your film'), findsOneWidget);
    expect(find.text('Session expired.'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
  });

  group('Photos changed · Rebuild film (#294)', () {
    FakeWrapUpRepository keptRepo() =>
        FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(
              coverPhoto: const WrapUpCoverPhoto(),
              generatedAt: DateTime.utc(2026, 8, 17),
              publishedAt: DateTime.utc(2026, 8, 17, 1),
              moments: const [WrapUpMoment(photoId: 'gone')],
            ),
          );

    testWidgets('a kept film whose photos changed offers a rebuild', (
      tester,
    ) async {
      final wrapUpRepo = keptRepo();
      await _pump(tester, wrapUpRepo: wrapUpRepo);
      await _settle(tester);

      expect(find.text('Photos changed · Rebuild film'), findsOneWidget);
      await tester.tap(find.byKey(const Key('film-out-of-date-chip')));
      await _settle(tester);

      expect(wrapUpRepo.rebuildKeptCallCount, 1);
      // Reloaded after the rebuild.
      expect(wrapUpRepo.getOrGenerateCallCount, 2);
    });

    testWidgets('an up-to-date kept film shows no rebuild chip', (
      tester,
    ) async {
      await _pump(
        tester,
        wrapUpRepo: FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(
              coverPhoto: const WrapUpCoverPhoto(),
              publishedAt: DateTime(2026, 8, 17),
            ),
          ),
      );
      await _settle(tester);

      expect(find.byKey(const Key('film-out-of-date-chip')), findsNothing);
    });
  });

  group('Sky Story is the default film (#345)', () {
    final sky = WrapUpSky(
      isFromDirector: true,
      title: 'Lisbon',
      firstName: 'Jonas',
      pages: [
        WrapUpSkyPage(
          firstDay: 1,
          date: DateTime(2026, 6, 12),
          photoCount: 1,
          heroPhotoId: 'hero',
          note: 'A note.',
        ),
      ],
    );
    final photos = FakePhotoRepository()
      ..photosResult = Right([
        buildPhotoEntity(id: 'hero', imageUrl: 'https://x/hero.jpg'),
      ]);

    FakeWrapUpRepository repo({DateTime? publishedAt, WrapUpSky? withSky}) =>
        FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(
              coverPhoto: const WrapUpCoverPhoto(),
              publishedAt: publishedAt,
              sky: withSky,
            ),
          );

    testWidgets('a wrap-up with Sky Story pages plays Sky Story', (
      tester,
    ) async {
      await _pump(
        tester,
        wrapUpRepo: repo(withSky: sky),
        photoRepo: photos,
      );
      await _settle(tester);

      expect(find.byType(SkyStoryCanvas), findsOneWidget);
      expect(find.byType(WrapUpFilmCanvas), findsNothing);
      // The rest of the controls are unchanged.
      expect(find.text('Keep forever'), findsOneWidget);
      expect(find.text('Open journal'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    group('Film passes: the preview (#600)', () {
      FakeWrapUpRepository preview() =>
          FakeWrapUpRepository()
            ..getOrGenerateResult = Right(
              buildWrapUpEntity(
                coverPhoto: const WrapUpCoverPhoto(),
                sky: sky,
                isPreview: true,
                previewDays: const FilmPreviewDays(
                  chapters: 1,
                  fromDay: null,
                  lastDay: 1,
                ),
              ),
            );

      testWidgets('a preview offers no Keep forever and tells the server it '
          'started', (tester) async {
        final access = FakeFilmAccessRepository()
          ..startResult = const Right(FilmAccessEntity(isFull: false));
        await _pump(
          tester,
          wrapUpRepo: preview(),
          photoRepo: photos,
          filmAccessRepo: access,
        );
        await _settle(tester);

        expect(access.startCalls, ['t1']);
        expect(find.text('Keep forever'), findsNothing);
        expect(find.text('Open journal'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('start_film granting the film (first free film) makes it '
          'whole', (tester) async {
        await _pump(
          tester,
          wrapUpRepo: preview(),
          photoRepo: photos,
          filmAccessRepo: FakeFilmAccessRepository(),
        );
        await _settle(tester);

        expect(find.text('Keep forever'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('offline, Use 1 Film pass spends nothing and says so '
          '(#602)', (tester) async {
        final access = FakeFilmAccessRepository()
          ..startResult = const Right(
            FilmAccessEntity(isFull: false, passes: 1),
          )
          ..unlockResult = const Left(NetworkFailure());
        await _pump(
          tester,
          wrapUpRepo: preview(),
          photoRepo: photos,
          filmAccessRepo: access,
        );
        await _settle(tester);
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }

        await tester.tap(find.text('Use 1 Film pass'));
        await _settle(tester);
        expect(
          find.text("You're offline. Connect to unlock your film."),
          findsOneWidget,
        );
        // Still the preview's end card: nothing was unlocked.
        expect(find.byKey(const Key('film-preview-end-card')), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('the preview ends on its card; a pass plays on', (
        tester,
      ) async {
        final analytics = RecordingAnalytics();
        final access = FakeFilmAccessRepository()
          ..startResult = const Right(
            FilmAccessEntity(isFull: false, passes: 2),
          );
        await _pump(
          tester,
          wrapUpRepo: preview(),
          analytics: analytics,
          photoRepo: photos,
          filmAccessRepo: access,
        );
        await _settle(tester);
        expect(find.byKey(const Key('film-preview-end-card')), findsNothing);

        // Past the stop (at most 18 s into a one-page film).
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(find.byKey(const Key('film-preview-end-card')), findsOneWidget);
        expect(find.text('Watch the whole film'), findsOneWidget);
        expect(analytics.tracked, ['preview_seen film_template=sky_story']);
        expect(find.textContaining('more seconds'), findsOneWidget);

        await tester.tap(find.text('Use 1 Film pass'));
        await _settle(tester);
        expect(access.unlockCalls, ['t1']);
        expect(find.byKey(const Key('film-preview-end-card')), findsNothing);
        expect(find.text('✓ Your full film is unlocked'), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('no passes: Unlock your full film opens the options; '
          'a purchase plays on (PR 3)', (tester) async {
        final purchases = FakeFilmPurchaseRepository();
        await _pump(
          tester,
          wrapUpRepo: preview(),
          photoRepo: photos,
          filmAccessRepo: FakeFilmAccessRepository()
            ..startResult = const Right(FilmAccessEntity(isFull: false)),
          filmPurchaseRepo: purchases,
        );
        await _settle(tester);
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(find.text('Use 1 Film pass'), findsNothing);
        await tester.tap(find.text('Unlock your full film'));
        await _settle(tester);
        expect(find.text('Unlock your film'), findsOneWidget);
        // The card hides under the sheet, and so do the controls (#610).
        expect(find.byKey(const Key('film-preview-end-card')), findsNothing);
        expect(_hudOpacity(tester), 0);

        await tester.tap(find.byKey(const Key('film-options-buy')));
        await tester.pump();
        await tester.pump();
        expect(purchases.bought.single.$2, 't1');
        await tester.pump(const Duration(milliseconds: 1200));
        await _settle(tester);
        expect(find.text('Unlock your film'), findsNothing);
        expect(find.byKey(const Key('film-preview-end-card')), findsNothing);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('with the Storyni Director off, unlocking asks for it '
          'first (#672)', (tester) async {
        final director = FakeStoryniDirectorController(enabled: false);
        await _pump(
          tester,
          wrapUpRepo: preview(),
          photoRepo: photos,
          filmAccessRepo: FakeFilmAccessRepository()
            ..startResult = const Right(FilmAccessEntity(isFull: false)),
          director: director,
        );
        await _settle(tester);
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        final sheet = find.text('Your film needs the Storyni Director');
        await tester.tap(find.text('Unlock your full film'));
        await _settle(tester);
        expect(sheet, findsOneWidget);
        expect(find.text('Unlock your film'), findsNothing);

        // Cancel: the frozen frame and its card, nothing changed.
        await tester.tap(find.byKey(const Key('director-cancel')));
        await _settle(tester);
        expect(sheet, findsNothing);
        expect(director.answers, isEmpty);
        expect(find.byKey(const Key('film-preview-end-card')), findsOneWidget);

        // Turn on: the unlock sheet follows.
        await tester.tap(find.text('Unlock your full film'));
        await _settle(tester);
        await tester.tap(find.byKey(const Key('director-turn-on')));
        await _settle(tester, iterations: 20);
        expect(director.answers, [true]);
        expect(sheet, findsNothing);
        expect(find.text('Unlock your film'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('with the Storyni Director off, no pass is spent before a '
          'yes (#672)', (tester) async {
        final access = FakeFilmAccessRepository()
          ..startResult = const Right(
            FilmAccessEntity(isFull: false, passes: 1),
          );
        await _pump(
          tester,
          wrapUpRepo: preview(),
          photoRepo: photos,
          filmAccessRepo: access,
          director: FakeStoryniDirectorController(enabled: false),
        );
        await _settle(tester);
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        await tester.tap(find.text('Use 1 Film pass'));
        await _settle(tester);
        await tester.tap(find.byKey(const Key('director-cancel')));
        await _settle(tester);
        expect(access.unlockCalls, isEmpty);

        await tester.tap(find.text('Use 1 Film pass'));
        await _settle(tester);
        await tester.tap(find.byKey(const Key('director-turn-on')));
        await _settle(tester);
        expect(access.unlockCalls, ['t1']);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('closed while the credit is on its way: it lands on the '
          'frozen frame and the film plays on with no tap (#603)', (
        tester,
      ) async {
        const wait = FilmCreditWait(
          kind: FilmOptionKind.filmPass,
          tripId: 't1',
        );
        final purchases = FakeFilmPurchaseRepository()
          ..buyResult = const Right(
            FilmPurchaseDone(
              isPro: false,
              passes: 0,
              confirmed: false,
              wait: wait,
            ),
          );
        await _pump(
          tester,
          wrapUpRepo: preview(),
          photoRepo: photos,
          filmAccessRepo: FakeFilmAccessRepository()
            ..startResult = const Right(FilmAccessEntity(isFull: false)),
          filmPurchaseRepo: purchases,
        );
        await _settle(tester);
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        await tester.tap(find.text('Unlock your full film'));
        await _settle(tester);
        await tester.tap(find.byKey(const Key('film-options-buy')));
        await _settle(tester);
        expect(
          find.byKey(const Key('film-options-confirming')),
          findsOneWidget,
        );

        // Not now: back to the frozen frame and its card.
        await tester.tap(find.text('Not now').last);
        await _settle(tester);
        expect(find.byKey(const Key('film-preview-end-card')), findsOneWidget);

        // The webhook lands: the second look finds the credit.
        purchases.creditLooks = [
          null,
          const FilmPurchaseDone(isPro: false, passes: 0, filmUnlocked: true),
        ];
        await tester.pump(const Duration(seconds: 3));
        await tester.pump();
        expect(find.byKey(const Key('film-preview-end-card')), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pump();
        expect(purchases.checks.length, 2);
        expect(find.byKey(const Key('film-preview-end-card')), findsNothing);
        expect(find.text('✓ Your full film is unlocked'), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
      });
    });

    testWidgets('the speaker mutes and unmutes the music', (tester) async {
      await _pump(
        tester,
        wrapUpRepo: repo(withSky: sky),
        photoRepo: photos,
      );
      await _settle(tester);

      final mute = find.byKey(const Key('wrap-up-hud-mute'));
      expect(find.bySemanticsLabel('Mute music'), findsOneWidget);
      await tester.tap(mute);
      await tester.pump();
      expect(
        tester.widget<SkyStoryCanvas>(find.byType(SkyStoryCanvas)).muted,
        isTrue,
      );
      expect(find.bySemanticsLabel('Play music'), findsOneWidget);
      await tester.tap(mute);
      await tester.pump();
      expect(
        tester.widget<SkyStoryCanvas>(find.byType(SkyStoryCanvas)).muted,
        isFalse,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a film kept as a Sky Story stays one', (tester) async {
      await _pump(
        tester,
        wrapUpRepo: repo(withSky: sky, publishedAt: DateTime(2026, 6, 20)),
        photoRepo: photos,
      );
      await _settle(tester);
      expect(find.byType(SkyStoryCanvas), findsOneWidget);
      expect(find.byKey(const Key('wrap-up-hud-memory')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('without pages, or kept before Sky Story: the classic film', (
      tester,
    ) async {
      await _pump(
        tester,
        wrapUpRepo: repo(publishedAt: DateTime(2026, 6, 20)),
        photoRepo: photos,
      );
      await _settle(tester);
      expect(find.byType(SkyStoryCanvas), findsNothing);
      expect(find.byKey(const Key('wrap-up-hud-mute')), findsNothing);
    });

    testWidgets('pages whose photos are all gone: the classic film', (
      tester,
    ) async {
      await _pump(tester, wrapUpRepo: repo(withSky: sky));
      await _settle(tester);
      expect(find.byType(SkyStoryCanvas), findsNothing);
    });

    testWidgets('a Sky Story failure hands over to the classic film', (
      tester,
    ) async {
      final events = FakeClientEventRepository();
      await _pump(
        tester,
        wrapUpRepo: repo(withSky: sky),
        photoRepo: photos,
        clientEvents: events,
      );
      await _settle(tester);

      tester.widget<SkyStoryCanvas>(find.byType(SkyStoryCanvas)).onFailure!(
        StateError('broken'),
        StackTrace.fromString('#0 SkyStoryCanvas.paint\n#1 main'),
      );
      await tester.pump();

      // One log of the hand-over (#632).
      expect(events.fallbacks, hasLength(1));
      final event = events.fallbacks.single;
      expect(event.tripId, 't1');
      expect(event.fromTemplate, 'sky_story');
      expect(event.toTemplate, 'classic');
      expect(event.error, 'Bad state: broken');
      expect(event.stack, contains('SkyStoryCanvas.paint'));
      expect(event.appVersion, '1.0.0 (12)');
      expect(event.deviceModel, 'iPhone18,2');

      expect(find.byType(SkyStoryCanvas), findsNothing);
      expect(find.byKey(const Key('wrap-up-hud-mute')), findsNothing);
      expect(find.text('Keep forever'), findsOneWidget);
    });
  });

  group('Golden Vows plays first (#346)', () {
    final sky = WrapUpSky(
      isFromDirector: true,
      title: 'Anna & Marco',
      pages: [
        WrapUpSkyPage(
          firstDay: 1,
          date: DateTime(2026, 6, 14),
          photoCount: 1,
          heroPhotoId: 'hero',
        ),
      ],
    );
    final goldenVows = WrapUpGoldenVows(
      occasion: 'wedding',
      occasionLine: 'Our Wedding Day',
      names: 'Anna & Marco',
      startDate: DateTime(2026, 6, 14),
      heroes: const [
        WrapUpGoldenVowsHero(photoId: 'hero', label: 'The vows'),
      ],
      chapters: const [],
      heartPhotoIds: const ['hero'],
    );
    final photos = FakePhotoRepository()
      ..photosResult = Right([
        buildPhotoEntity(id: 'hero', imageUrl: 'https://x/hero.jpg'),
      ]);

    FakeWrapUpRepository repo({WrapUpGoldenVows? withGoldenVows}) =>
        FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(
              coverPhoto: const WrapUpCoverPhoto(),
              sky: sky,
              goldenVows: withGoldenVows,
            ),
          );

    testWidgets('a wrap-up with Golden Vows plays it, with the speaker', (
      tester,
    ) async {
      await _pump(
        tester,
        wrapUpRepo: repo(withGoldenVows: goldenVows),
        photoRepo: photos,
      );
      await _settle(tester);
      // Past the canvas's wait for photos that never load here.
      await tester.pump(GoldenVowsCanvas.photoWait);

      expect(find.byType(GoldenVowsCanvas), findsOneWidget);
      expect(find.byType(SkyStoryCanvas), findsNothing);
      expect(find.text('Keep forever'), findsOneWidget);
      await _revealHud(tester);
      await tester.tap(find.byKey(const Key('wrap-up-hud-mute')));
      await tester.pump();
      expect(
        tester.widget<GoldenVowsCanvas>(find.byType(GoldenVowsCanvas)).muted,
        isTrue,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('without Golden Vows, or with its photos gone: Sky Story', (
      tester,
    ) async {
      await _pump(tester, wrapUpRepo: repo(), photoRepo: photos);
      await _settle(tester);
      expect(find.byType(GoldenVowsCanvas), findsNothing);
      expect(find.byType(SkyStoryCanvas), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      // Its hero gone: nothing left of the album, so the classic film (Sky
      // Story's page lost its hero too).
      await _pump(tester, wrapUpRepo: repo(withGoldenVows: goldenVows));
      await _settle(tester);
      expect(find.byType(GoldenVowsCanvas), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a Golden Vows failure hands over to Sky Story', (
      tester,
    ) async {
      final events = FakeClientEventRepository();
      await _pump(
        tester,
        wrapUpRepo: repo(withGoldenVows: goldenVows),
        photoRepo: photos,
        clientEvents: events,
      );
      await _settle(tester);
      // Past the canvas's wait for photos that never load here.
      await tester.pump(GoldenVowsCanvas.photoWait);

      tester.widget<GoldenVowsCanvas>(find.byType(GoldenVowsCanvas)).onFailure!(
        StateError('broken'),
        StackTrace.empty,
      );
      await tester.pump();
      await _settle(tester);

      expect(
        events.fallbacks.map((e) => '${e.fromTemplate} → ${e.toTemplate}'),
        ['golden_vows → sky_story'],
      );
      expect(find.byType(GoldenVowsCanvas), findsNothing);
      expect(find.byType(SkyStoryCanvas), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Neon Night plays after Golden Vows, before Sky Story (#363)', () {
    final sky = WrapUpSky(
      isFromDirector: true,
      title: 'Night out',
      pages: [
        WrapUpSkyPage(
          firstDay: 1,
          date: DateTime(2026, 11, 14),
          photoCount: 1,
          heroPhotoId: 'n1',
        ),
      ],
    );
    final neonNight = WrapUpNeonNight(
      title: 'Night out',
      startDate: DateTime(2026, 11, 14),
      chapters: [
        WrapUpNeonChapter(
          title: 'Doors open',
          photos: [
            WrapUpNeonPhoto(id: 'n1', takenAt: DateTime(2026, 11, 14, 22)),
            WrapUpNeonPhoto(id: 'n2', takenAt: DateTime(2026, 11, 14, 23)),
          ],
          moments: const [
            WrapUpNeonMoment(type: 'split', photoIds: ['n1', 'n2']),
          ],
        ),
      ],
    );
    final goldenVows = WrapUpGoldenVows(
      names: 'Night out',
      startDate: DateTime(2026, 11, 14),
      heroes: const [WrapUpGoldenVowsHero(photoId: 'n1')],
      chapters: const [],
    );
    final photos = FakePhotoRepository()
      ..photosResult = Right([
        buildPhotoEntity(id: 'n1', imageUrl: 'https://x/n1.jpg'),
        buildPhotoEntity(id: 'n2', imageUrl: 'https://x/n2.jpg'),
      ]);

    FakeWrapUpRepository repo({
      WrapUpNeonNight? withNeonNight,
      WrapUpGoldenVows? withGoldenVows,
    }) => FakeWrapUpRepository()
      ..getOrGenerateResult = Right(
        buildWrapUpEntity(
          coverPhoto: const WrapUpCoverPhoto(),
          sky: sky,
          goldenVows: withGoldenVows,
          neonNight: withNeonNight,
        ),
      );

    Future<void> pastPhotoWait(WidgetTester tester) async {
      await _settle(tester);
      // Past the canvas's wait for photos that never load here.
      await tester.pump(const Duration(seconds: 6));
    }

    testWidgets('a wrap-up with Neon Night plays it, with the speaker', (
      tester,
    ) async {
      await _pump(
        tester,
        wrapUpRepo: repo(withNeonNight: neonNight),
        photoRepo: photos,
      );
      await pastPhotoWait(tester);

      expect(find.byType(NeonNightCanvas), findsOneWidget);
      expect(find.byType(SkyStoryCanvas), findsNothing);
      final canvas = tester.widget<NeonNightCanvas>(
        find.byType(NeonNightCanvas),
      );
      expect(canvas.story.chapters.single.title, 'Doors open');
      expect(canvas.reducedFlashing, isFalse);
      await _revealHud(tester);
      await tester.tap(find.byKey(const Key('wrap-up-hud-mute')));
      await tester.pump();
      expect(
        tester.widget<NeonNightCanvas>(find.byType(NeonNightCanvas)).muted,
        isTrue,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Golden Vows comes first', (tester) async {
      await _pump(
        tester,
        wrapUpRepo: repo(withNeonNight: neonNight, withGoldenVows: goldenVows),
        photoRepo: photos,
      );
      await _settle(tester);
      await tester.pump(GoldenVowsCanvas.photoWait);
      expect(find.byType(GoldenVowsCanvas), findsOneWidget);
      expect(find.byType(NeonNightCanvas), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('its photos gone: Sky Story, or the classic film', (
      tester,
    ) async {
      final one = FakePhotoRepository()
        ..photosResult = Right([
          buildPhotoEntity(id: 'n1', imageUrl: 'https://x/n1.jpg'),
        ]);
      await _pump(
        tester,
        wrapUpRepo: repo(withNeonNight: neonNight),
        photoRepo: one,
      );
      await _settle(tester);
      expect(find.byType(NeonNightCanvas), findsNothing);
      expect(find.byType(SkyStoryCanvas), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a Neon Night failure hands over to Sky Story', (
      tester,
    ) async {
      await _pump(
        tester,
        wrapUpRepo: repo(withNeonNight: neonNight),
        photoRepo: photos,
      );
      await pastPhotoWait(tester);

      tester.widget<NeonNightCanvas>(find.byType(NeonNightCanvas)).onFailure!(
        StateError('broken'),
        StackTrace.empty,
      );
      await tester.pump();
      await _settle(tester);

      expect(find.byType(NeonNightCanvas), findsNothing);
      expect(find.byType(SkyStoryCanvas), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Field Notes plays for outdoor memories (#494)', () {
    // The server's own cut of the 4-day hike (fn_examples.json).
    final hike = (jsonDecode(fnExamplesJson) as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((e) => e['name'] == 'hike');
    final fieldNotes = parseWrapUpFieldNotes({
      'field_notes': hike['content'],
    })!;
    final photos = FakePhotoRepository()
      ..photosResult = Right([
        for (final p in (hike['photos'] as List).cast<Map<String, dynamic>>())
          buildPhotoEntity(
            id: p['id'] as String,
            imageUrl: 'https://x/${p['id']}.jpg',
            dayDate: DateTime.parse(p['day_date'] as String),
            takenAt: DateTime.parse(p['taken_at'] as String),
            caption: p['caption'] as String?,
          ),
      ]);
    final sky = WrapUpSky(
      isFromDirector: false,
      title: 'Kungsleden',
      pages: [
        WrapUpSkyPage(
          firstDay: 1,
          date: DateTime(2026, 7, 20),
          photoCount: 1,
          heroPhotoId: 'hike-1',
        ),
      ],
    );

    testWidgets("it plays before Sky Story, on its track's beat", (
      tester,
    ) async {
      await _pump(
        tester,
        wrapUpRepo: FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(
              coverPhoto: const WrapUpCoverPhoto(),
              sky: sky,
              fieldNotes: fieldNotes,
            ),
          ),
        photoRepo: photos,
      );
      await _settle(tester);

      expect(find.byType(FieldNotesCanvas), findsOneWidget);
      expect(find.byType(SkyStoryCanvas), findsNothing);
      final canvas = tester.widget<FieldNotesCanvas>(
        find.byType(FieldNotesCanvas),
      );
      expect(canvas.beat?.bpm, 99);
      expect(canvas.music, isNotNull);
      expect(find.text('Keep forever'), findsOneWidget);
      // The speaker mutes its music.
      await tester.tap(find.byKey(const Key('wrap-up-hud-mute')));
      await tester.pump();
      expect(
        tester.widget<FieldNotesCanvas>(find.byType(FieldNotesCanvas)).muted,
        isTrue,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('if it fails, Sky Story plays instead', (tester) async {
      await _pump(
        tester,
        wrapUpRepo: FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(
              coverPhoto: const WrapUpCoverPhoto(),
              sky: sky,
              fieldNotes: fieldNotes,
            ),
          ),
        photoRepo: photos,
      );
      await _settle(tester);
      tester.widget<FieldNotesCanvas>(find.byType(FieldNotesCanvas)).onFailure!(
        StateError('boom'),
        StackTrace.empty,
      );
      await tester.pump();
      expect(find.byType(FieldNotesCanvas), findsNothing);
      expect(find.byType(SkyStoryCanvas), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets("without the memory's photos it never plays", (tester) async {
      await _pump(
        tester,
        wrapUpRepo: FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(
              coverPhoto: const WrapUpCoverPhoto(),
              sky: sky,
              fieldNotes: fieldNotes,
            ),
          ),
      );
      await _settle(tester);
      expect(find.byType(FieldNotesCanvas), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('First Snow plays for winter memories (#508)', () {
    // The server's own cut of the ski week (fs_examples.json).
    final ski = (jsonDecode(fsExamplesJson) as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((e) => e['name'] == 'ski');
    final firstSnow = parseWrapUpFirstSnow({'first_snow': ski['content']})!;
    final photos = FakePhotoRepository()
      ..photosResult = Right([
        for (final p in (ski['photos'] as List).cast<Map<String, dynamic>>())
          buildPhotoEntity(
            id: p['id'] as String,
            imageUrl: 'https://x/${p['id']}.jpg',
            dayDate: DateTime.parse(p['day_date'] as String),
            takenAt: DateTime.parse(p['taken_at'] as String),
            caption: p['caption'] as String?,
          ),
      ]);
    final firstId =
        ((ski['photos'] as List).first as Map<String, dynamic>)['id'] as String;
    final sky = WrapUpSky(
      isFromDirector: false,
      title: 'Powder week',
      pages: [
        WrapUpSkyPage(
          firstDay: 1,
          date: DateTime(2027, 2, 8),
          photoCount: 1,
          heroPhotoId: firstId,
        ),
      ],
    );
    WrapUpEntity entity() => buildWrapUpEntity(
      coverPhoto: const WrapUpCoverPhoto(),
      sky: sky,
      firstSnow: firstSnow,
    );

    testWidgets("it plays before Sky Story, on the film's own tempo", (
      tester,
    ) async {
      await _pump(
        tester,
        wrapUpRepo: FakeWrapUpRepository()
          ..getOrGenerateResult = Right(entity()),
        photoRepo: photos,
      );
      await _settle(tester);
      expect(find.byType(FirstSnowCanvas), findsOneWidget);
      expect(find.byType(SkyStoryCanvas), findsNothing);
      final canvas = tester.widget<FirstSnowCanvas>(
        find.byType(FirstSnowCanvas),
      );
      // On the film's own tempo (#557: the server picks 86–92 bpm); the
      // track follows at film bpm / 92.
      expect(canvas.beat, isNull);
      expect(canvas.music, isNotNull);
      expect(find.text('Keep forever'), findsOneWidget);
      // The speaker mutes its music.
      await tester.tap(find.byKey(const Key('wrap-up-hud-mute')));
      await tester.pump();
      expect(
        tester.widget<FirstSnowCanvas>(find.byType(FirstSnowCanvas)).muted,
        isTrue,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('if it fails, Sky Story plays instead', (tester) async {
      await _pump(
        tester,
        wrapUpRepo: FakeWrapUpRepository()
          ..getOrGenerateResult = Right(entity()),
        photoRepo: photos,
      );
      await _settle(tester);
      tester.widget<FirstSnowCanvas>(find.byType(FirstSnowCanvas)).onFailure!(
        StateError('boom'),
        StackTrace.empty,
      );
      await tester.pump();
      expect(find.byType(FirstSnowCanvas), findsNothing);
      expect(find.byType(SkyStoryCanvas), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Sunkissed plays for warm memories (#551)', () {
    // The server's own cut of the 12-photo reference film.
    final ex =
        (jsonDecode(
                  File(
                    'supabase/functions/generate_wrap_up/sk_examples.json',
                  ).readAsStringSync(),
                )
                as List)
            .cast<Map<String, dynamic>>()
            .firstWhere((e) => e['name'] == 'n12');
    final sunkissed = parseWrapUpSunkissed({'sunkissed': ex['content']})!;
    final ids = [
      for (final p in (ex['photos'] as List).cast<Map<String, dynamic>>())
        p['id'] as String,
    ];
    final photos = FakePhotoRepository()
      ..photosResult = Right([
        for (final id in ids)
          buildPhotoEntity(
            id: id,
            imageUrl: 'https://x/$id.jpg',
            dayDate: DateTime(2026, 7, 11),
            takenAt: DateTime(2026, 7, 11, 12),
          ),
      ]);
    final sky = WrapUpSky(
      isFromDirector: false,
      title: 'Sunny trip',
      pages: [
        WrapUpSkyPage(
          firstDay: 1,
          date: DateTime(2026, 7, 11),
          photoCount: 1,
          heroPhotoId: ids.first,
        ),
      ],
    );
    WrapUpEntity entity() => buildWrapUpEntity(
      coverPhoto: const WrapUpCoverPhoto(),
      sky: sky,
      sunkissed: sunkissed,
    );

    testWidgets('it plays before Sky Story, with the server\'s words', (
      tester,
    ) async {
      await _pump(
        tester,
        wrapUpRepo: FakeWrapUpRepository()
          ..getOrGenerateResult = Right(entity()),
        photoRepo: photos,
      );
      await _settle(tester);
      expect(find.byType(SunkissedCanvas), findsOneWidget);
      expect(find.byType(SkyStoryCanvas), findsNothing);
      final canvas = tester.widget<SunkissedCanvas>(
        find.byType(SunkissedCanvas),
      );
      expect(canvas.plan.trip.title, 'Sunny trip');
      expect(canvas.music, isNotNull);
      expect(find.text('Keep forever'), findsOneWidget);
      // The speaker mutes its music.
      await tester.tap(find.byKey(const Key('wrap-up-hud-mute')));
      await tester.pump();
      expect(
        tester.widget<SunkissedCanvas>(find.byType(SunkissedCanvas)).muted,
        isTrue,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('if it fails, Sky Story plays instead', (tester) async {
      await _pump(
        tester,
        wrapUpRepo: FakeWrapUpRepository()
          ..getOrGenerateResult = Right(entity()),
        photoRepo: photos,
      );
      await _settle(tester);
      tester.widget<SunkissedCanvas>(find.byType(SunkissedCanvas)).onFailure!(
        StateError('boom'),
        StackTrace.empty,
      );
      await tester.pump();
      expect(find.byType(SunkissedCanvas), findsNothing);
      expect(find.byType(SkyStoryCanvas), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Save video (#617, PR 3)', () {
    final sky = WrapUpSky(
      isFromDirector: true,
      title: 'Lisbon',
      firstName: 'Jonas',
      pages: [
        WrapUpSkyPage(
          firstDay: 1,
          date: DateTime(2026, 6, 12),
          photoCount: 1,
          heroPhotoId: 'hero',
          note: 'A note.',
        ),
      ],
    );
    final photos = FakePhotoRepository()
      ..photosResult = Right([
        buildPhotoEntity(id: 'hero', imageUrl: 'https://x/hero.jpg'),
      ]);
    FakeWrapUpRepository film({bool isPreview = false}) =>
        FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(
              coverPhoto: const WrapUpCoverPhoto(),
              sky: sky,
              isPreview: isPreview,
              previewDays: isPreview
                  ? const FilmPreviewDays(
                      chapters: 1,
                      fromDay: null,
                      lastDay: 1,
                    )
                  : null,
            ),
          );

    void onIos() {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    }

    Future<void> endPass(WidgetTester tester) async {
      final listener = tester.element(
        find.byWidgetPredicate(
          (w) => w is NotificationListener<FilmLoopNotification>,
        ),
      );
      late Element child;
      listener.visitChildren((c) => child = c);
      const FilmLoopNotification().dispatch(child);
      await tester.pump();
    }

    testWidgets('the player has ⋯, whose film options offer Save video', (
      tester,
    ) async {
      onIos();
      await _pump(tester, wrapUpRepo: film(), photoRepo: photos);
      await _settle(tester);

      await tester.tap(find.byKey(const Key('wrap-up-hud-more')));
      await _settle(tester);
      expect(find.byKey(const Key('film-menu-save-video')), findsOneWidget);
      expect(find.text('Save video'), findsOneWidget);
      // The controls hide under the sheet.
      expect(_hudOpacity(tester), 0);
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('a finished pass of an unlocked film shows Save video', (
      tester,
    ) async {
      onIos();
      await _pump(tester, wrapUpRepo: film(), photoRepo: photos);
      await _settle(tester);
      expect(find.byKey(const Key('wrap-up-hud-save-video')), findsNothing);

      await endPass(tester);
      expect(find.byKey(const Key('wrap-up-hud-save-video')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('on a preview, Save video opens the unlock sheet', (
      tester,
    ) async {
      onIos();
      await _pump(
        tester,
        wrapUpRepo: film(isPreview: true),
        photoRepo: photos,
        filmAccessRepo: FakeFilmAccessRepository()
          ..startResult = const Right(FilmAccessEntity(isFull: false)),
        filmPurchaseRepo: FakeFilmPurchaseRepository(),
      );
      await _settle(tester);
      // No Save video on a preview's ending: its card unlocks.
      await endPass(tester);
      expect(find.byKey(const Key('wrap-up-hud-save-video')), findsNothing);

      await _revealHud(tester);
      if (_hudOpacity(tester) == 0) await _revealHud(tester);
      await tester.tap(find.byKey(const Key('wrap-up-hud-more')));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('film-menu-save-video')));
      await _settle(tester);
      expect(find.text('Unlock your film'), findsOneWidget);
      expect(find.byKey(const Key('film-save-sheet')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('the classic film has nothing to save: no ⋯', (
      tester,
    ) async {
      onIos();
      // Kept before Sky Story: no pages.
      await _pump(
        tester,
        wrapUpRepo: FakeWrapUpRepository()
          ..getOrGenerateResult = Right(
            buildWrapUpEntity(
              coverPhoto: const WrapUpCoverPhoto(),
              publishedAt: DateTime(2026, 6, 20),
            ),
          ),
        photoRepo: photos,
      );
      await _settle(tester);
      expect(find.byType(SkyStoryCanvas), findsNothing);
      expect(find.byKey(const Key('wrap-up-hud-mute')), findsNothing);
      expect(find.byKey(const Key('wrap-up-hud-more')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Android: no ⋯ yet (iOS only for launch)', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await _pump(tester, wrapUpRepo: film(), photoRepo: photos);
      await _settle(tester);
      expect(find.byKey(const Key('wrap-up-hud-more')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
