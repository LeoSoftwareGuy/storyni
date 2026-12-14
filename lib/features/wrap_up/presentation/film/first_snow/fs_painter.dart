import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui';

import 'first_snow_story.dart';
import 'fs_draw.dart';
import 'fs_images.dart';
import 'fs_motion.dart';
import 'fs_random.dart';
import 'fs_scenes.dart';
import 'fs_text.dart';
import 'fs_timeline.dart';
import 'fs_tokens.dart';

/// First Snow's frame (#508): the engine's `renderFrame` — every frame a
/// pure function of film time `T`, so an MP4 renders `T = frame / fps`
/// and matches the phone. The scene at `T`; over the last half beat of a
/// scene the next one crossfades in (a sine ease); the film fades up from
/// navy over 0.6 beat and down to it over its last 0.8; grain on top.
class FsFilmPainter {
  FsFilmPainter({
    required this.story,
    required this.timeline,
    required FsImageSource images,
    required FsText text,
    this.grain = const [],
    this.quality = FsQuality.full,
  }) : scenes = _scenesFor(images, text, timeline, quality);

  static FsScenes _scenesFor(
    FsImageSource images,
    FsText text,
    FsTimeline timeline,
    FsQuality quality,
  ) {
    final kit = FsKit(images, text);
    final gusts = FsGusts.forFilm(
      total: timeline.total,
      beat: timeline.beat.beat,
    );
    return FsScenes(kit, FsAmbient(kit, gusts, quality: quality));
  }

  /// How many particles it draws — chosen once from the device when the
  /// film starts, never per frame (a frame is a pure function of film
  /// time). An MP4 export uses [FsQuality.full].
  final FsQuality quality;

  final FirstSnowStory story;
  final FsTimeline timeline;
  final FsScenes scenes;

  /// The engine's four noise tiles, swapped 24 times a second.
  final List<ui.Image> grain;

  void paint(Canvas canvas, double time, {bool reduce = false}) {
    final ctx = FsCtx(canvas);
    final b = timeline.beat.beat;
    if (timeline.scenes.isEmpty) {
      ctx.fillRect(FsFrame.rect, FsColors.base);
      return;
    }
    final t = FsEase.clamp(time, 0, math.max(0, timeline.total - 1e-3));
    ctx.fillRect(FsFrame.rect, FsColors.base);
    final i = timeline.indexAt(t);
    final sc = timeline.scenes[i];
    final local = t - sc.start;
    _scene(ctx, i, local, reduce);
    final xf = timeline.crossfade;
    if (i + 1 < timeline.scenes.length && sc.dur - local < xf) {
      final a = FsEase.sine(1 - (sc.dur - local) / xf);
      ctx.scoped(() {
        ctx.fade(a);
        ctx.layer(FsFrame.rect, () {
          ctx.fillRect(FsFrame.rect, FsColors.base);
          _scene(ctx, i + 1, local - sc.dur, reduce);
        });
      });
    }
    if (i == timeline.scenes.length - 1) {
      final f = FsEase.seg(local, sc.dur - 0.8 * b, sc.dur);
      if (f > 0) ctx.fillRect(FsFrame.rect, FsColors.base.withValues(alpha: f));
    }
    if (i == 0) {
      final f = 1 - FsEase.seg(local, 0, 0.6 * b);
      if (f > 0) ctx.fillRect(FsFrame.rect, FsColors.base.withValues(alpha: f));
    }
    _grain(canvas, t);
  }

  void _scene(FsCtx ctx, int i, double t, bool reduce) {
    final s = timeline.scenes[i];
    ctx.scoped(
      () => scenes.draw(
        ctx,
        story,
        s.scene,
        i,
        t,
        timeline.beat.beat,
        time: s.start + t,
        reduce: reduce,
      ),
    );
  }

  void _grain(Canvas canvas, double t) {
    if (grain.isEmpty) return;
    final tile = grain[(t * 24).floor() % grain.length];
    canvas.drawRect(
      FsFrame.rect,
      Paint()
        ..blendMode = BlendMode.overlay
        ..color = const Color.fromRGBO(0, 0, 0, 0.07)
        ..shader = ImageShader(
          tile,
          TileMode.repeated,
          TileMode.repeated,
          Float64List.fromList([
            1,
            0,
            0,
            0,
            0,
            1,
            0,
            0,
            0,
            0,
            1,
            0,
            0,
            0,
            0,
            1,
          ]),
        ),
    );
  }
}

/// The engine's grain (`noiseTile`): four 256 px grey noise tiles from
/// `rng('grain' + i)`, made once.
abstract final class FsGrain {
  static List<ui.Image>? _cached;

  static List<ui.Image>? get cached => _cached;

  static Future<List<ui.Image>> make() async {
    final hit = _cached;
    if (hit != null) return hit;
    final tiles = <ui.Image>[];
    for (var i = 0; i < 4; i++) {
      final r = fsRng('grain$i');
      final px = Uint8List(256 * 256 * 4);
      for (var p = 0; p < px.length; p += 4) {
        final v = (128 + (r.next() - 0.5) * 120).floor().clamp(0, 255);
        px[p] = v;
        px[p + 1] = v;
        px[p + 2] = v;
        px[p + 3] = 255;
      }
      final done = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        px,
        256,
        256,
        ui.PixelFormat.rgba8888,
        done.complete,
      );
      tiles.add(await done.future);
    }
    return _cached = tiles;
  }
}
