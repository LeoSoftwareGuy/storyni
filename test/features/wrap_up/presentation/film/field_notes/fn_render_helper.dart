import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_photos.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_placeholder_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_scenes.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_text.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_timeline.dart';

/// A Field Notes film decoded and ready to draw frames, for tests (#494):
/// the examples' placeholder photos in their own shapes.
class FnRenderedFilm {
  FnRenderedFilm._(this.story, this.timeline, this.painter, this._images);

  /// Call inside `tester.runAsync`.
  static Future<FnRenderedFilm> load(FieldNotesStory source) async {
    final film = FieldNotesCanvas.filmFor(source);
    final placeholder = FnPlaceholderPhoto.forPhotos(
      film.story.finalePhotos,
      orientationOf: FnExamples.orientationOf,
    );
    final images = FnImages(placeholder, story: film.story);
    await images.ready(cap: const Duration(seconds: 30));
    final text = FnText();
    final painter = FnFilmPainter(
      story: film.story,
      timeline: film.timeline,
      photos: FnPhotoPainter(images, text),
      backgrounds: images,
      text: text,
      grain: FnGrain.make(),
    );
    return FnRenderedFilm._(film.story, film.timeline, painter, images);
  }

  final FieldNotesStory story;
  final FnTimeline timeline;
  final FnFilmPainter painter;
  final FnImages _images;

  /// The [nth] scene of [type]'s frame [p] of the way through it.
  double timeOf(String type, int nth, double p) {
    final s = timeline.scenes
        .where((s) => s.scene.type.name == type)
        .elementAt(nth);
    return s.start + s.dur * p;
  }

  /// Frame [time], scaled to [width] px wide.
  ui.Image frame(double time, {double width = 1080, bool reduce = false}) {
    final k = width / 1080;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(k);
    painter.paint(canvas, time, reduce: reduce);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width.round(), (1920 * k).round());
    picture.dispose();
    return image;
  }

  void dispose() => _images.dispose();
}
