import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'export/film_frame_source.dart';

/// [source] decoded just large enough to cover its [box] in pixels, as a
/// film draws a photo centre-cropped into a frame (#637, #639).
///
/// The size is picked from the photo's own dimensions as it decodes: the
/// smallest scale at which the photo covers the box in both directions,
/// never above 1, so no photo is decoded larger than it's stored or drawn
/// larger than it's decoded. A [ResizeImage] fitting the long side to a
/// box can't do this: a 16:9 photo fitted to 1200 px is 675 px tall, too
/// few for a square frame 958 px tall.
@immutable
class FilmCoverImage extends ImageProvider<FilmCoverKey> {
  /// Covering one [width] × [height] box, whatever the photo's shape.
  FilmCoverImage(this.source, {required int width, required int height})
    : assert(width > 0 && height > 0, 'a box to cover'),
      box = FilmCoverBox(Size(width.toDouble(), height.toDouble()));

  /// Covering the frame [box] gives a photo of its shape.
  const FilmCoverImage.box(this.source, this.box);

  /// The photo as stored (not a [ResizeImage]: its size would be ignored).
  final ImageProvider source;

  /// The frame the photo is drawn in, in pixels, by its shape.
  final FilmCoverBox box;

  /// The size a photo of [photoWidth] × [photoHeight] decodes at to cover
  /// [box], never larger than the photo.
  static ui.TargetImageSize sizeIn(
    int photoWidth,
    int photoHeight,
    FilmCoverBox box,
  ) {
    final frame = box.at(photoWidth / photoHeight);
    return sizeFor(
      photoWidth,
      photoHeight,
      width: frame.width.ceil(),
      height: frame.height.ceil(),
    );
  }

  /// The size a photo of [photoWidth] × [photoHeight] decodes at to cover
  /// [width] × [height], never larger than the photo.
  static ui.TargetImageSize sizeFor(
    int photoWidth,
    int photoHeight, {
    required int width,
    required int height,
  }) {
    final scale = math.min(
      1.0,
      math.max(width / photoWidth, height / photoHeight),
    );
    if (scale >= 1) return const ui.TargetImageSize();
    return ui.TargetImageSize(
      width: math.max(1, (photoWidth * scale).ceil()),
      height: math.max(1, (photoHeight * scale).ceil()),
    );
  }

  /// How many pixels a design unit takes at most: on this phone's screen,
  /// a [designWidth] × [designHeight] film fitted inside it (as a
  /// `FittedBox` does), or in an export (the design fitted to the 1080 ×
  /// 1920 video: 1 for most films, 2 for Sunkissed's 540 × 960), whichever
  /// is more.
  static double pixelScale({
    required double designWidth,
    required double designHeight,
  }) {
    const video = FilmFrameSource.size;
    final export = math.min(
      video.width / designWidth,
      video.height / designHeight,
    );
    // The binding's dispatcher: the app's own, or a test's sized view.
    final view = PaintingBinding.instance.platformDispatcher.implicitView;
    if (view == null) return export;
    final physical = view.physicalSize;
    final screen = math.min(
      physical.width / designWidth,
      physical.height / designHeight,
    );
    return math.max(export, screen);
  }

  @override
  Future<FilmCoverKey> obtainKey(ImageConfiguration configuration) {
    Completer<FilmCoverKey>? completer;
    SynchronousFuture<FilmCoverKey>? result;
    source.obtainKey(configuration).then((key) {
      final cover = FilmCoverKey._(key, box);
      if (completer == null) {
        result = SynchronousFuture(cover);
      } else {
        completer.complete(cover);
      }
    }, onError: (Object e, StackTrace s) => completer?.completeError(e, s));
    if (result != null) return result!;
    completer = Completer<FilmCoverKey>();
    return completer.future;
  }

  @override
  ImageStreamCompleter loadImage(
    FilmCoverKey key,
    ImageDecoderCallback decode,
  ) {
    Future<ui.Codec> cover(
      ui.ImmutableBuffer buffer, {
      ui.TargetImageSizeCallback? getTargetSize,
    }) => decode(
      buffer,
      getTargetSize: (w, h) => sizeIn(w, h, box),
    );
    return source.loadImage(key._source, cover);
  }

  @override
  bool operator ==(Object other) =>
      other is FilmCoverImage && other.source == source && other.box == box;

  @override
  int get hashCode => Object.hash(source, box);
}

/// [FilmCoverImage]'s cache key: the source's key and the box.
@immutable
class FilmCoverKey {
  const FilmCoverKey._(this._source, this._box);

  final Object _source;
  final FilmCoverBox _box;

  @override
  bool operator ==(Object other) =>
      other is FilmCoverKey && other._source == _source && other._box == _box;

  @override
  int get hashCode => Object.hash(_source, _box);
}

/// The frame a film draws a photo in, by the photo's shape (#639): one
/// size for any photo, or one for wide, square and tall photos, as a film
/// lays its prints out (Field Notes' hero print is 940 wide for a
/// landscape, 820 for a portrait). A photo shown in several frames
/// covers each of them ([|]).
@immutable
class FilmCoverBox {
  /// [size] whatever the photo's shape.
  FilmCoverBox(Size size) : this.shaped(wide: size, square: size, tall: size);

  /// [wide] for a photo wider than [wideAbove] (width / height), [tall] for
  /// one narrower than [tallBelow], else [square].
  FilmCoverBox.shaped({
    required Size wide,
    required Size square,
    required Size tall,
    double wideAbove = 1,
    double tallBelow = 1,
  }) : _frames = [(wide, square, tall, wideAbove, tallBelow)];

  const FilmCoverBox._(this._frames);

  final List<(Size, Size, Size, double, double)> _frames;

  /// The box a photo of [aspect] (width / height) covers: the larger side
  /// of each of its frames.
  Size at(double aspect) {
    var w = 0.0, h = 0.0;
    for (final (wide, square, tall, wideAbove, tallBelow) in _frames) {
      final f = aspect > wideAbove
          ? wide
          : aspect < tallBelow
          ? tall
          : square;
      w = math.max(w, f.width);
      h = math.max(h, f.height);
    }
    return Size(w, h);
  }

  /// Both frames: a photo shown in each covers the larger.
  FilmCoverBox operator |(FilmCoverBox other) =>
      FilmCoverBox._([..._frames, ...other._frames]);

  /// The box [k] times bigger (design units to pixels).
  FilmCoverBox operator *(double k) => FilmCoverBox._([
    for (final (wide, square, tall, wideAbove, tallBelow) in _frames)
      (wide * k, square * k, tall * k, wideAbove, tallBelow),
  ]);

  @override
  bool operator ==(Object other) =>
      other is FilmCoverBox && listEquals(other._frames, _frames);

  @override
  int get hashCode => Object.hashAll(_frames);

  @override
  String toString() => 'FilmCoverBox($_frames)';
}
