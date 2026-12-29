import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Long-edge cap for uploaded photos — plenty for the Journal strip and
/// photo-detail full-bleed view, far smaller than a raw camera capture.
const _maxDimension = 2048;
const _quality = 80;

/// The small copy's long side (#672): what the Storyni Director looks at.
const smallPhotoSide = 512;
const _smallQuality = 75;

/// Wraps `flutter_image_compress` so the mutation layer doesn't import a
/// platform package directly. Output is always JPEG.
class PhotoCompressor {
  const PhotoCompressor();

  Future<Uint8List> compress(Uint8List bytes) {
    return FlutterImageCompress.compressWithList(
      bytes,
      minWidth: _maxDimension,
      minHeight: _maxDimension,
      quality: _quality,
      format: CompressFormat.jpeg,
    );
  }

  /// A JPEG of [bytes], a stored photo, [smallPhotoSide] on its long side.
  Future<Uint8List> smallCopy(Uint8List bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final image = await ui.ImageDescriptor.encoded(buffer);
    final size = smallPhotoSize(image.width, image.height);
    image.dispose();
    buffer.dispose();
    return FlutterImageCompress.compressWithList(
      bytes,
      minWidth: size.width,
      minHeight: size.height,
      quality: _smallQuality,
      format: CompressFormat.jpeg,
    );
  }
}

/// A [width] × [height] photo at most [smallPhotoSide] on its long side,
/// never enlarged. The compressor takes the smallest size each side may
/// have, so both are given.
({int width, int height}) smallPhotoSize(int width, int height) {
  final scale = math.min(1, smallPhotoSide / math.max(width, height));
  return (
    width: math.max(1, (width * scale).round()),
    height: math.max(1, (height * scale).round()),
  );
}
