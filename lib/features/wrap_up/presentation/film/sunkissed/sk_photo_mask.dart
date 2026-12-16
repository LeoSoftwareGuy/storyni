import 'dart:typed_data';
import 'dart:ui' as ui;

/// Where photos are drawn in the frame being painted (#551), so the film's
/// grain can leave them clean while the frames and plates keep it.
///
/// [SkPrint.photoInto] adds each photo window, under the transform it is
/// drawn with; [SkFilm.paint] opens the mask for a frame, reads it for the
/// grain and closes it. A window in a scene mid-transition is where the
/// scene drew it, a beat off a sliding transition's own motion.
final class SkPhotoMask {
  SkPhotoMask._();

  static SkPhotoMask? _current;

  /// The mask of the frame being painted, or null outside [SkFilm.paint].
  static SkPhotoMask? get current => _current;

  /// Runs [paint] with a fresh mask and returns it.
  static SkPhotoMask collect(void Function() paint) {
    final mask = SkPhotoMask._();
    final before = _current;
    _current = mask;
    try {
      paint();
    } finally {
      _current = before;
    }
    return mask;
  }

  final ui.Path _path = ui.Path();
  bool _any = false;

  /// Every photo window drawn so far, in frame coordinates.
  ui.Path get path => _path;

  bool get isEmpty => !_any;

  /// Adds [window] as drawn under the 4×4 column-major matrix [m] (a
  /// canvas's `getTransform`).
  void add(Float64List m, ui.Rect window) {
    ui.Offset at(double x, double y) =>
        ui.Offset(m[0] * x + m[4] * y + m[12], m[1] * x + m[5] * y + m[13]);
    _path.addPolygon([
      at(window.left, window.top),
      at(window.right, window.top),
      at(window.right, window.bottom),
      at(window.left, window.bottom),
    ], true);
    _any = true;
  }
}
