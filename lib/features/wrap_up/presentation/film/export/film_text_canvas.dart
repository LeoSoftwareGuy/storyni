import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../debug/film_memory_probe.dart';

/// The export's canvas (#617): every call goes to [_canvas], except text.
///
/// Text drawn straight onto a canvas snaps to the pixel grid: moved by a
/// fraction of a pixel it holds still, then jumps a whole pixel (its
/// baseline) or wobbles back and forth (its letters), while the print or
/// label around it glides. In a 30 or 60 fps video the words jitter
/// against their box. Here each paragraph is rendered once, on its own, as
/// an image at the frame's scale, and the image is drawn through the
/// canvas's transform, so it moves, tilts and fades exactly with its box.
///
/// Only the export uses it: the player draws text as it always has. A film
/// that records its own pictures (Sunkissed's scenes, First Snow's shatter)
/// makes their canvas with [recording], so their text moves the same way.
class FilmTextCanvas implements ui.Canvas {
  FilmTextCanvas(this._canvas, this._rasters, {double baseScale = 1})
    : _baseScale = baseScale;

  final ui.Canvas _canvas;
  final FilmTextRasters _rasters;

  /// The scale the canvas is drawn at later, on top of its own transform: a
  /// film's recorded picture is drawn into the frame scaled to the video.
  final double _baseScale;

  static FilmTextRasters? _active;
  static double _activeScale = 1;

  /// Runs [paint], one export frame painted at [frameScale] (video pixels
  /// per film unit), with [rasters] for every [recording] canvas it makes.
  static T exporting<T>(
    FilmTextRasters rasters,
    double frameScale,
    T Function() paint,
  ) {
    final before = _active, beforeScale = _activeScale;
    _active = rasters;
    _activeScale = frameScale;
    try {
      return paint();
    } finally {
      _active = before;
      _activeScale = beforeScale;
    }
  }

  /// The canvas for a picture a film records while it paints a frame: in an
  /// export, one that moves its text as images ([FilmTextCanvas]); on
  /// screen, a plain canvas.
  static ui.Canvas recording(ui.PictureRecorder recorder, [ui.Rect? cull]) {
    final canvas = ui.Canvas(recorder, cull);
    final rasters = _active;
    if (rasters == null) return canvas;
    return FilmTextCanvas(canvas, rasters, baseScale: _activeScale);
  }

  /// Renders are made at the frame's scale rounded up to this step, so a
  /// slow zoom doesn't render the same words on every frame.
  static const _scaleStep = 0.25;

  /// How far a render may be scaled up before a bigger one is made.
  static const _upscale = 1.05;

  @override
  void drawParagraph(ui.Paragraph paragraph, ui.Offset offset) {
    final m = _canvas.getTransform();
    // A perspective transform: no single scale to render at.
    if (m[3] != 0 || m[7] != 0 || m[15] != 1) {
      _canvas.drawParagraph(paragraph, offset);
      return;
    }
    final scale =
        _baseScale *
        math.max(
          math.sqrt(m[0] * m[0] + m[1] * m[1]),
          math.sqrt(m[4] * m[4] + m[5] * m[5]),
        );
    if (scale <= 0) return;
    // Up to [_upscale] past a step uses that step's render: a card that
    // breathes (scale 1.001) keeps the crisp 1× words instead of flipping
    // to a softer 1.25× render and back, frame to frame.
    final s = math.max(
      _scaleStep,
      (scale / _upscale / _scaleStep).ceil() * _scaleStep,
    );
    final raster = _rasters._raster(paragraph, s, offset);
    if (raster == null) {
      _canvas.drawParagraph(paragraph, offset);
      return;
    }
    final box = raster.bounds.shift(offset);
    _canvas.drawImageRect(
      raster.image,
      ui.Rect.fromLTWH(
        0,
        0,
        raster.image.width.toDouble(),
        raster.image.height.toDouble(),
      ),
      ui.Rect.fromLTWH(
        box.left,
        box.top,
        raster.image.width / s,
        raster.image.height / s,
      ),
      _imagePaint,
    );
  }

  static final _imagePaint = ui.Paint()
    ..filterQuality = ui.FilterQuality.medium;

  // Everything else goes straight to the canvas.

  @override
  void clipPath(ui.Path path, {bool doAntiAlias = true}) =>
      _canvas.clipPath(path, doAntiAlias: doAntiAlias);

  @override
  void clipRRect(ui.RRect rrect, {bool doAntiAlias = true}) =>
      _canvas.clipRRect(rrect, doAntiAlias: doAntiAlias);

  @override
  void clipRSuperellipse(
    ui.RSuperellipse rsuperellipse, {
    bool doAntiAlias = true,
  }) => _canvas.clipRSuperellipse(rsuperellipse, doAntiAlias: doAntiAlias);

  @override
  void clipRect(
    ui.Rect rect, {
    ui.ClipOp clipOp = ui.ClipOp.intersect,
    bool doAntiAlias = true,
  }) => _canvas.clipRect(rect, clipOp: clipOp, doAntiAlias: doAntiAlias);

  @override
  void drawArc(
    ui.Rect rect,
    double startAngle,
    double sweepAngle,
    bool useCenter,
    ui.Paint paint,
  ) => _canvas.drawArc(rect, startAngle, sweepAngle, useCenter, paint);

  @override
  void drawAtlas(
    ui.Image atlas,
    List<ui.RSTransform> transforms,
    List<ui.Rect> rects,
    List<ui.Color>? colors,
    ui.BlendMode? blendMode,
    ui.Rect? cullRect,
    ui.Paint paint,
  ) => _canvas.drawAtlas(
    atlas,
    transforms,
    rects,
    colors,
    blendMode,
    cullRect,
    paint,
  );

  @override
  void drawCircle(ui.Offset c, double radius, ui.Paint paint) =>
      _canvas.drawCircle(c, radius, paint);

  @override
  void drawColor(ui.Color color, ui.BlendMode blendMode) =>
      _canvas.drawColor(color, blendMode);

  @override
  void drawDRRect(ui.RRect outer, ui.RRect inner, ui.Paint paint) =>
      _canvas.drawDRRect(outer, inner, paint);

  @override
  void drawImage(ui.Image image, ui.Offset offset, ui.Paint paint) =>
      _canvas.drawImage(image, offset, paint);

  @override
  void drawImageNine(
    ui.Image image,
    ui.Rect center,
    ui.Rect dst,
    ui.Paint paint,
  ) => _canvas.drawImageNine(image, center, dst, paint);

  /// Tests (#639): told of every image a film draws through this canvas,
  /// with how many video pixels each of its pixels covers at most (over 1,
  /// it's drawn bigger than it was decoded), and whether it was drawn
  /// through a perspective: a canvas doesn't track a clip set under one
  /// (Golden Vows' page turn), so such a measure counts clipped-off parts.
  @visibleForTesting
  static void Function(ui.Image image, double magnification, bool perspective)?
  debugImageDrawn;

  @override
  void drawImageRect(
    ui.Image image,
    ui.Rect src,
    ui.Rect dst,
    ui.Paint paint,
  ) {
    final hook = debugImageDrawn;
    if (hook != null) {
      final m = _canvas.getTransform();
      final perspective = m[3] != 0 || m[7] != 0 || m[15] != 1;
      hook(image, _magnification(src, dst), perspective);
    }
    _canvas.drawImageRect(image, src, dst, paint);
  }

  /// Video pixels per pixel of [src] drawn into [dst], along its more
  /// stretched direction, through the canvas's transform: the same over the
  /// whole of [dst] for a flat transform (0 when it's clipped off); under a
  /// perspective the most at any of a grid of points over [dst].
  double _magnification(ui.Rect src, ui.Rect dst) {
    if (src.isEmpty || dst.isEmpty) return 0;
    final m = _canvas.getTransform();
    ui.Offset at(double x, double y) {
      final w = m[3] * x + m[7] * y + m[15];
      return ui.Offset(
            (m[0] * x + m[4] * y + m[12]) / w,
            (m[1] * x + m[5] * y + m[13]) / w,
          ) *
          _baseScale;
    }

    // Video pixels per source pixel, along each of the source's axes.
    final kx = dst.width / src.width, ky = dst.height / src.height;
    double stretchAt(double x, double y) {
      final p = at(x, y);
      final ex = (at(x + 1, y) - p).distance;
      final ey = (at(x, y + 1) - p).distance;
      return math.max(ex * kx, ey * ky);
    }

    final flat = m[3] == 0 && m[7] == 0 && m[15] == 1;
    if (flat) {
      final seen = dst.intersect(_canvas.getLocalClipBounds());
      if (seen.width <= 0 || seen.height <= 0) return 0;
      return stretchAt(dst.left, dst.top);
    }
    const n = 12;
    var most = 0.0;
    for (var i = 0; i <= n; i++) {
      for (var j = 0; j <= n; j++) {
        final x = dst.left + dst.width * i / n;
        final y = dst.top + dst.height * j / n;
        most = math.max(most, stretchAt(x, y));
      }
    }
    return most;
  }

  @override
  void drawLine(ui.Offset p1, ui.Offset p2, ui.Paint paint) =>
      _canvas.drawLine(p1, p2, paint);

  @override
  void drawOval(ui.Rect rect, ui.Paint paint) => _canvas.drawOval(rect, paint);

  @override
  void drawPaint(ui.Paint paint) => _canvas.drawPaint(paint);

  @override
  void drawPath(ui.Path path, ui.Paint paint) => _canvas.drawPath(path, paint);

  @override
  void drawPicture(ui.Picture picture) => _canvas.drawPicture(picture);

  @override
  void drawPoints(
    ui.PointMode pointMode,
    List<ui.Offset> points,
    ui.Paint paint,
  ) => _canvas.drawPoints(pointMode, points, paint);

  @override
  void drawRRect(ui.RRect rrect, ui.Paint paint) =>
      _canvas.drawRRect(rrect, paint);

  @override
  void drawRSuperellipse(ui.RSuperellipse rsuperellipse, ui.Paint paint) =>
      _canvas.drawRSuperellipse(rsuperellipse, paint);

  @override
  void drawRawAtlas(
    ui.Image atlas,
    Float32List rstTransforms,
    Float32List rects,
    Int32List? colors,
    ui.BlendMode? blendMode,
    ui.Rect? cullRect,
    ui.Paint paint,
  ) => _canvas.drawRawAtlas(
    atlas,
    rstTransforms,
    rects,
    colors,
    blendMode,
    cullRect,
    paint,
  );

  @override
  void drawRawPoints(
    ui.PointMode pointMode,
    Float32List points,
    ui.Paint paint,
  ) => _canvas.drawRawPoints(pointMode, points, paint);

  @override
  void drawRect(ui.Rect rect, ui.Paint paint) => _canvas.drawRect(rect, paint);

  @override
  void drawShadow(
    ui.Path path,
    ui.Color color,
    double elevation,
    bool transparentOccluder,
  ) => _canvas.drawShadow(path, color, elevation, transparentOccluder);

  @override
  void drawVertices(
    ui.Vertices vertices,
    ui.BlendMode blendMode,
    ui.Paint paint,
  ) => _canvas.drawVertices(vertices, blendMode, paint);

  @override
  ui.Rect getDestinationClipBounds() => _canvas.getDestinationClipBounds();

  @override
  ui.Rect getLocalClipBounds() => _canvas.getLocalClipBounds();

  @override
  int getSaveCount() => _canvas.getSaveCount();

  @override
  Float64List getTransform() => _canvas.getTransform();

  @override
  void restore() => _canvas.restore();

  @override
  void restoreToCount(int count) => _canvas.restoreToCount(count);

  @override
  void rotate(double radians) => _canvas.rotate(radians);

  @override
  void save() => _canvas.save();

  @override
  void saveLayer(ui.Rect? bounds, ui.Paint paint) =>
      _canvas.saveLayer(bounds, paint);

  @override
  void scale(double sx, [double? sy]) => _canvas.scale(sx, sy);

  @override
  void skew(double sx, double sy) => _canvas.skew(sx, sy);

  @override
  void transform(Float64List matrix4) => _canvas.transform(matrix4);

  @override
  void translate(double dx, double dy) => _canvas.translate(dx, dy);
}

/// The paragraphs an export has rendered ([FilmTextCanvas]), kept across
/// its frames: the same words are rendered once, not on every frame.
///
/// Least recently drawn go first, past [_cacheSize] renders or [maxBytes]
/// (#641): with no byte limit a long film's renders piled up to ~250 MB
/// in Neon Night's save. A render let go is made again if drawn again,
/// the same pixels.
class FilmTextRasters {
  FilmTextRasters({this.maxBytes = defaultMaxBytes});

  /// Rendered paragraphs, newest last; at most [_cacheSize].
  final _cache = <(ui.Paragraph, double), _Raster>{};
  static const _cacheSize = 256;

  /// The renders' bytes at most (RGBA), beyond the newest one.
  static const defaultMaxBytes = 48 << 20;
  final int maxBytes;

  /// The renders' bytes now.
  int get bytes => _bytes;
  int _bytes = 0;

  /// Paragraphs rendered so far (cache misses), and the time it took
  /// (#633's export profile).
  int get renders => _renders;
  int _renders = 0;
  Duration get renderTime => _renderWatch.elapsed;
  final _renderWatch = Stopwatch();

  /// The largest render side, px.
  static const _maxSide = 4096;

  /// How many paragraphs are kept now.
  int get length => _cache.length;

  /// Frees the rendered paragraphs.
  void dispose() {
    for (final r in _cache.values) {
      _free(r);
    }
    _cache.clear();
    _bytes = 0;
  }

  _Raster? _raster(ui.Paragraph p, double s, ui.Offset offset) {
    final key = (p, s);
    final hit = _cache.remove(key);
    if (hit != null) return _cache[key] = hit;

    _renderWatch.start();
    try {
      return _render(key, p, s, offset);
    } finally {
      _renderWatch.stop();
    }
  }

  _Raster? _render(
    (ui.Paragraph, double) key,
    ui.Paragraph p,
    double s,
    ui.Offset offset,
  ) {
    final bounds = _bounds(p);
    if (bounds == null) return null;
    final w = (bounds.width * s).ceil(), h = (bounds.height * s).ceil();
    if (w <= 0 || h <= 0 || w > _maxSide || h > _maxSide) return null;
    final rec = ui.PictureRecorder();
    // The paragraph keeps its own coordinates (a shader in its paint is
    // placed as on screen); the render starts at its padded bounds.
    final origin = bounds.topLeft + offset;
    ui.Canvas(rec)
      ..scale(s)
      ..translate(-origin.dx, -origin.dy)
      ..drawParagraph(p, offset);
    final picture = rec.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    final size = w * h * 4;
    while (_cache.isNotEmpty &&
        (_cache.length >= _cacheSize || _bytes + size > maxBytes)) {
      _evict(_cache.keys.first);
    }
    FilmImageBytes.add(_group, size);
    _bytes += size;
    _renders++;
    return _cache[key] = _Raster(image, bounds);
  }

  void _evict((ui.Paragraph, double) key) {
    final r = _cache.remove(key)!;
    _bytes -= r.image.width * r.image.height * 4;
    _free(r);
  }

  /// The memory log's name for these images (#634).
  static const _group = 'texts';

  static void _free(_Raster r) {
    FilmImageBytes.remove(_group, r.image.width * r.image.height * 4);
    r.image.dispose();
  }

  /// Where [p]'s glyphs can reach, relative to its offset: its lines, with
  /// room for overhanging letters and shadows.
  static ui.Rect? _bounds(ui.Paragraph p) {
    final lines = p.computeLineMetrics();
    if (lines.isEmpty) return null;
    var left = double.infinity, right = -double.infinity, tallest = 0.0;
    for (final l in lines) {
      left = math.min(left, l.left);
      right = math.max(right, l.left + l.width);
      tallest = math.max(tallest, l.height);
    }
    final pad = math.max(8.0, tallest * 0.6);
    // Whole multiples of 4: at any render scale (a step of 0.25) the
    // paragraph's offset lands on a whole pixel of the render, so the words
    // sit exactly where they'd be drawn straight, and only then move.
    double down(double v) => (v / 4).floorToDouble() * 4;
    double up(double v) => (v / 4).ceilToDouble() * 4;
    return ui.Rect.fromLTRB(
      down(left - pad),
      down(-pad),
      up(right + pad),
      up(p.height + pad),
    );
  }
}

class _Raster {
  _Raster(this.image, this.bounds);

  final ui.Image image;

  /// The render's area relative to the paragraph's offset, at scale 1.
  final ui.Rect bounds;
}
