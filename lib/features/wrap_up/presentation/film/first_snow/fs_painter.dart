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
import 'fs_transitions.dart';

/// First Snow's frame (#508): the engine's `renderFrame` — every frame a
/// pure function of film time `T`, so an MP4 renders `T = frame / fps`
/// and matches the phone. The scene at `T`; at a scene change a themed
/// transition (gust, frost, breath or shatter, #544) carries it across the
/// cut and the frost-glass balloon flies over it; with Reduce Motion the
/// next scene instead crossfades in over the last half beat (a sine
/// ease). The film fades up from navy over 0.6 beat and down to it over
/// its last 0.8; grain on top.
class FsFilmPainter {
  FsFilmPainter({
    required FirstSnowStory story,
    required FsTimeline timeline,
    required FsImageSource images,
    required FsText text,
    List<ui.Image> grain = const [],
    FsQuality quality = FsQuality.full,
    FsFlightMode flights = FsMotionSwitches.flights,
  }) : this._(
         story,
         timeline,
         images,
         text,
         grain,
         quality,
         FsMotionPlan.forTimeline(timeline, flights: flights),
       );

  FsFilmPainter._(
    this.story,
    this.timeline,
    FsImageSource images,
    FsText text,
    this.grain,
    this.quality,
    this.plan,
  ) : scenes = _scenesFor(images, text, quality, plan) {
    scenes.openingFlyAt = plan.openingFlyAt(timeline);
    transitions = FsTransitions(scenes.kit, scenes.ambient);
  }

  static FsScenes _scenesFor(
    FsImageSource images,
    FsText text,
    FsQuality quality,
    FsMotionPlan plan,
  ) {
    final kit = FsKit(images, text);
    return FsScenes(kit, FsAmbient(kit, plan.gusts, quality: quality));
  }

  /// The transitions between scenes, the gusts and the balloon's flights.
  final FsMotionPlan plan;
  late final FsTransitions transitions;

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
    final tr = reduce ? null : plan.at(t);
    if (tr != null) {
      transitions.composite(
        ctx,
        tr,
        t,
        b,
        (c, tt) => _sceneAt(c, tr.k - 1, tt, reduce),
        (c, tt) => _sceneAt(c, tr.k, tt, reduce),
      );
    } else {
      transitions.release();
      _scene(ctx, i, local, reduce);
    }
    final xf = timeline.crossfade;
    // Reduce Motion: every transition is a ½-beat crossfade (spec §10).
    if (reduce && i + 1 < timeline.scenes.length && sc.dur - local < xf) {
      final a = FsEase.sine(1 - (sc.dur - local) / xf);
      ctx.scoped(() {
        ctx.fade(a);
        ctx.layer(FsFrame.rect, () {
          ctx.fillRect(FsFrame.rect, FsColors.base);
          _scene(ctx, i + 1, local - sc.dur, reduce);
        });
      });
    }
    if (!reduce) {
      final light = FsTone.isLight(sc.scene.type);
      for (final f in plan.flights) {
        transitions.flight(ctx, f, t, b, light);
      }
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

  /// Scene [i] at film time [t].
  void _sceneAt(FsCtx ctx, int i, double t, bool reduce) =>
      _scene(ctx, i, t - timeline.scenes[i].start, reduce);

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
