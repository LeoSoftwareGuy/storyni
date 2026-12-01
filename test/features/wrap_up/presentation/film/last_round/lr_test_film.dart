import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_background.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_photo_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_placeholder_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_textures.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_grain.dart';
import 'package:traviato/l10n/app_localizations.dart';

import 'lr_test_fonts.dart';

/// Pumps the Last Round film on [story] with placeholder photos, every
/// image decoded first so frames never race the loads. The next pump is
/// the film's t = 0.
Future<void> pumpLastRound(
  WidgetTester tester, {
  LastRoundStory? story,
  bool reduced = false,
  Locale locale = const Locale('en'),
}) async {
  tester.view.physicalSize = const Size(540, 960);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await loadLastRoundFonts();
  await tester.runAsync(() async {
    await NeonGrain.load();
    await LrBackground.load();
    await LrChalkMask.load();
  });
  final night = story ?? LastRoundFixtures.reference;
  final photo = LrPlaceholderPhoto.forIds(LastRoundFixtures.photoIds(night));
  await tester.pumpWidget(const SizedBox());
  final context = tester.element(find.byType(SizedBox));
  final film = LastRoundCanvas.filmFor(night);
  final (:thumbs, :large) = LrPhotoImages.idsFor(film.story, film.timeline);
  await tester.runAsync(() async {
    for (final id in thumbs) {
      await precacheImage(LrPhotoImages.thumbProvider(photo, id)!, context);
    }
    for (final id in large) {
      await precacheImage(LrPhotoImages.largeProvider(photo, id)!, context);
    }
  });
  await tester.pumpWidget(
    Localizations(
      locale: locale,
      delegates: AppLocalizations.localizationsDelegates,
      child: LastRoundCanvas(story: night, photo: photo, reduced: reduced),
    ),
  );
  // Let the photo loader report ready (all from the cache).
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pump();
}
