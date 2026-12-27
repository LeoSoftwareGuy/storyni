import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_placeholder_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_timeline.dart';
import 'package:traviato/l10n/app_localizations.dart';

import 'fn_test_fonts.dart';

/// Pumps a [FieldNotesCanvas] playing [story] with the examples'
/// placeholder photos, every image decoded first (#494).
Future<void> pumpFieldNotes(
  WidgetTester tester, {
  FieldNotesStory? story,
  bool reduced = false,
  FnBeat? beat,
}) async {
  tester.view.physicalSize = const Size(540, 960);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await loadFieldNotesFonts();
  final film = story ?? FnExamples.hike;
  final photo = FnPlaceholderPhoto.forPhotos(
    film.finalePhotos,
    orientationOf: FnExamples.orientationOf,
  );
  await tester.pumpWidget(const SizedBox());
  final context = tester.element(find.byType(SizedBox));
  final fitted = FieldNotesCanvas.filmFor(film, beat: beat).story;
  await tester.runAsync(() async {
    for (final MapEntry(key: id, value: box) in FnImages.boxesFor(
      fitted,
    ).entries) {
      await precacheImage(
        FnImages.sized(photo, id, box, FnImages.pixelScale())!,
        context,
      );
    }
    for (final bg in FnImages.backgroundsFor(fitted)) {
      await precacheImage(FnImages.backgroundProvider(bg), context);
    }
  });
  await tester.pumpWidget(
    Localizations(
      locale: const Locale('en'),
      delegates: AppLocalizations.localizationsDelegates,
      child: FieldNotesCanvas(
        story: film,
        photo: photo,
        reduced: reduced,
        beat: beat,
      ),
    ),
  );
  // Let the loader report ready (all from the cache).
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 80)),
  );
  await tester.pump();
}
