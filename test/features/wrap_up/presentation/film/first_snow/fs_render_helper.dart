import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_painter.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_placeholder_photo.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_text.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_timeline.dart';

/// A First Snow film decoded and ready to draw frames, for tests (#508).
class FsRenderedFilm {
  FsRenderedFilm._(
    this.story,
    this.timeline,
    this.painter,
    this._images,
    this._text,
  );

  /// Call inside `tester.runAsync`. [windowed]: only the scenes around
  /// the one playing are decoded (#642); call [FsImages.prepare] before a
  /// frame. [wrap] wraps the images the painter draws from.
  static Future<FsRenderedFilm> load(
    FirstSnowStory source, {
    bool windowed = false,
    FsImageSource Function(FsImages images)? wrap,
    ImageProvider? Function(String id)? photo,
  }) async {
    final film = FirstSnowCanvas.filmFor(source);
    final images = FsImages(
      photo ?? FsPlaceholderPhoto.forPhotos(film.story.finalePhotos),
      story: film.story,
      timeline: windowed ? film.timeline : null,
    );
    await images.ready(cap: const Duration(seconds: 30));
    final text = FsText();
    final painter = FsFilmPainter(
      story: film.story,
      timeline: film.timeline,
      images: wrap?.call(images) ?? images,
      text: text,
      grain: await FsGrain.make(),
    );
    return FsRenderedFilm._(film.story, film.timeline, painter, images, text);
  }

  final FirstSnowStory story;
  final FsTimeline timeline;
  final FsFilmPainter painter;
  final FsImages _images;

  /// The film's decoded images.
  FsImages get images => _images;
  final FsText _text;

  /// Frame [time], scaled to [width] px wide.
  ui.Image frame(double time, {double width = 270, bool reduce = false}) {
    final k = width / 1080;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(k);
    painter.paint(canvas, time, reduce: reduce);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width.round(), (1920 * k).round());
    picture.dispose();
    return image;
  }

  void dispose() {
    _images.dispose();
    _text.dispose();
  }
}
