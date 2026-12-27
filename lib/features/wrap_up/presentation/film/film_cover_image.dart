import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// [source] decoded just large enough to cover a [width] × [height] box in
/// pixels, as a film draws a photo centre-cropped into a frame (#637).
///
/// The size is picked from the photo's own dimensions as it decodes: the
/// smallest scale at which the photo covers the box in both directions,
/// never above 1, so no photo is decoded larger than it's stored or drawn
/// larger than it's decoded. A [ResizeImage] fitting the long side to a
/// box can't do this: a 16:9 photo fitted to 1200 px is 675 px tall, too
/// few for a square frame 958 px tall.
@immutable
class FilmCoverImage extends ImageProvider<FilmCoverKey> {
  const FilmCoverImage(this.source, {required this.width, required this.height})
    : assert(width > 0 && height > 0, 'a box to cover');

  /// The photo as stored (not a [ResizeImage]: its size would be ignored).
  final ImageProvider source;
  final int width;
  final int height;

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
  /// `FittedBox` does), or in an export (1 design unit, 1 pixel),
  /// whichever is more.
  static double pixelScale({
    required double designWidth,
    required double designHeight,
  }) {
    final view = ui.PlatformDispatcher.instance.implicitView;
    if (view == null) return 1;
    final physical = view.physicalSize;
    final screen = math.min(
      physical.width / designWidth,
      physical.height / designHeight,
    );
    return math.max(1, screen);
  }

  @override
  Future<FilmCoverKey> obtainKey(ImageConfiguration configuration) {
    Completer<FilmCoverKey>? completer;
    SynchronousFuture<FilmCoverKey>? result;
    source.obtainKey(configuration).then((key) {
      final cover = FilmCoverKey._(key, width, height);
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
      getTargetSize: (w, h) => sizeFor(w, h, width: width, height: height),
    );
    return source.loadImage(key._source, cover);
  }

  @override
  bool operator ==(Object other) =>
      other is FilmCoverImage &&
      other.source == source &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(source, width, height);
}

/// [FilmCoverImage]'s cache key: the source's key and the box.
@immutable
class FilmCoverKey {
  const FilmCoverKey._(this._source, this._width, this._height);

  final Object _source;
  final int _width;
  final int _height;

  @override
  bool operator ==(Object other) =>
      other is FilmCoverKey &&
      other._source == _source &&
      other._width == _width &&
      other._height == _height;

  @override
  int get hashCode => Object.hash(_source, _width, _height);
}
