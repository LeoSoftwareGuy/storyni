import 'dart:math' as math;
import 'dart:ui' as ui;

import '../export/film_text_canvas.dart';
import 'sk_balloon.dart';
import 'sk_images.dart';
import 'sk_layers.dart';
import 'sk_math.dart';
import 'sk_photo_mask.dart';
import 'sk_print.dart';
import 'sk_scene.dart';
import 'sk_scenes.dart';
import 'sk_story.dart';
import 'sk_tokens.dart';
import 'sk_transitions.dart';

/// Draws one frame of a Sunkissed film (#551; the engine's `renderFrame`):
/// a pure function of film time [t]. Around a cut both scenes render for
/// the 1.0 s window and the scene's transition composites them; a photo
/// carried across flies over the cut, and so does the balloon from the
/// finale into the ending. The film's vignette and grain go on top.
abstract final class SkFilm {
  static const _paper = ui.Color(0xFFF3DFC0);

  /// The balloon's path of a scene type, or null.
  static SkBalloonScene? balloonScene(SkSceneType type) => switch (type) {
    SkSceneType.opening => SkBalloonScene.opening,
    SkSceneType.day => SkBalloonScene.day,
    SkSceneType.route => SkBalloonScene.route,
    SkSceneType.rack => SkBalloonScene.rack,
    SkSceneType.water => SkBalloonScene.water,
    SkSceneType.night => SkBalloonScene.night,
    SkSceneType.finale => SkBalloonScene.finale,
    SkSceneType.ending => SkBalloonScene.ending,
    _ => null,
  };

  /// Scene [spec] at local time [u] as a picture, leaving out [hide].
  static ui.Picture scene(
    SkPlan plan,
    SkSceneSpec spec,
    double u,
    double t,
    SkImageSource images, {
    String? hide,
    bool lowTier = false,
    bool reduced = false,
  }) {
    final rec = ui.PictureRecorder();
    final canvas = FilmTextCanvas.recording(rec, SkFrame.rect);
    canvas.drawRect(SkFrame.rect, ui.Paint()..color = _paper);
    SkScenes.of(spec.type)?.draw(
      SkSceneContext(
        canvas: canvas,
        spec: spec,
        u: u,
        t: t,
        images: images,
        trip: plan.trip,
        hide: hide,
        lowTier: lowTier,
        reduced: reduced,
      ),
    );
    return rec.endRecording();
  }

  /// The pose of photo [id] in [spec] at local time [u], or null.
  static SkSlot? poseOf(SkSceneSpec spec, String id, double u) {
    final def = SkScenes.of(spec.type);
    if (def == null) return null;
    final k = spec.photos.indexWhere((p) => p.id == id);
    return def.slot(spec, u, k < 0 ? 0 : k);
  }

  /// Draws the film at film time [t] into [canvas] (540 × 960 logical).
  static void paint(
    ui.Canvas canvas,
    SkPlan plan,
    double t,
    SkImageSource images, {
    bool lowTier = false,
    int grainShift = 0,
    bool reduced = false,
  }) {
    if (plan.scenes.isEmpty) return;
    var amb = 0.0;
    final mask = SkPhotoMask.collect(() {
      amb = _scenes(canvas, plan, t, images, lowTier, reduced);
    });
    SkLayers.vignette(canvas);
    // The grain stays on frames and plates, thins out over photos and over
    // the day page's smooth sky (#569).
    SkLayers.grain(
      canvas,
      images,
      amb,
      grainShift,
      mask,
      skyShare(plan, t, reduced: reduced),
    );
  }

  /// How much of the frame at [t] is a day page's drawn sky (0–1): 1 on a
  /// day page, eased across the cuts into and out of one.
  static double skyShare(SkPlan plan, double t, {bool reduced = false}) {
    final scenes = plan.scenes;
    if (scenes.isEmpty) return 0;
    final time = skClamp(t, 0, plan.total - 1e-4);
    final i = plan.sceneAt(time);
    final sc = scenes[i];
    final tr = reduced ? SkFrame.beat / 2 : SkFrame.transition;
    double sky(SkSceneSpec s) => s.type == SkSceneType.day ? 1 : 0;
    if (i < scenes.length - 1 && time > sc.start + sc.dur - tr / 2) {
      final b = scenes[i + 1];
      return skLerp(sky(sc), sky(b), skSat((time - (b.start - tr / 2)) / tr));
    }
    if (i > 0 && time < sc.start + tr / 2) {
      final a = scenes[i - 1];
      return skLerp(sky(a), sky(sc), skSat((time - (sc.start - tr / 2)) / tr));
    }
    return sky(sc);
  }

  /// The scenes of the frame at [t]; returns the ambient time it used.
  static double _scenes(
    ui.Canvas canvas,
    SkPlan plan,
    double t,
    SkImageSource images,
    bool lowTier,
    bool reduced,
  ) {
    final scenes = plan.scenes;
    final time = skClamp(t, 0, plan.total - 1e-4);
    final i = plan.sceneAt(time);
    final sc = scenes[i];
    // Reduce Motion: ½-beat crossfades, no flights, ambient time frozen
    // (the plan's cameras are held: SkPlan.asStill).
    final tr = reduced ? SkFrame.beat / 2 : SkFrame.transition;
    final amb = reduced ? 0.0 : time;
    SkSceneSpec? a;
    SkSceneSpec? b;
    if (i < scenes.length - 1 && time > sc.start + sc.dur - tr / 2) {
      a = sc;
      b = scenes[i + 1];
    } else if (i > 0 && time < sc.start + tr / 2) {
      a = scenes[i - 1];
      b = sc;
    }
    if (a != null && b != null) {
      final p = skSat((time - (b.start - tr / 2)) / tr);
      // Reduced: nothing flies, so no photo is hidden from its scenes.
      final carry = reduced ? null : b.carryIn;
      final pa = scene(
        plan,
        a,
        time - a.start,
        amb,
        images,
        hide: carry,
        lowTier: lowTier,
        reduced: reduced,
      );
      final pb = scene(
        plan,
        b,
        time - b.start,
        amb,
        images,
        hide: carry,
        lowTier: lowTier,
        reduced: reduced,
      );
      if (reduced) {
        SkTransitions.crossfade(canvas, pa, pb, p);
      } else {
        SkTransitions.composite(
          canvas,
          pa,
          pb,
          p,
          b.transitionIn,
          lowTier: lowTier,
        );
      }
      pa.dispose();
      pb.dispose();
      if (carry != null) _flight(canvas, plan, a, b, carry, p, images);
      if (!reduced && b.balloonCarry) _balloonFlight(canvas, a, b, p, time);
    } else {
      final pic = scene(
        plan,
        sc,
        time - sc.start,
        amb,
        images,
        lowTier: lowTier,
        reduced: reduced,
      );
      canvas.drawPicture(pic);
      pic.dispose();
    }
    return amb;
  }

  /// The carried photo, from [a]'s exit pose to [b]'s entry pose: eased,
  /// a 60 px arc up, ×1.18 at mid-flight, +14° spin, a deeper shadow; the
  /// print changes kind at the midpoint.
  static void _flight(
    ui.Canvas canvas,
    SkPlan plan,
    SkSceneSpec a,
    SkSceneSpec b,
    String id,
    double p,
    SkImageSource images,
  ) {
    const tr = SkFrame.transition;
    final from = poseOf(a, id, a.dur - tr / 2);
    final to = poseOf(b, id, tr / 2);
    if (from == null || to == null) return;
    final photo = [...b.photos, ...a.photos].firstWhere(
      (x) => x.id == id,
      orElse: () => SkPhoto(id: id),
    );
    final e = SkEase.io(p);
    final arc = math.sin(math.pi * e);
    final kind = e < 0.5 ? from.kind : to.kind;
    SkPrint.draw(
      canvas,
      SkPrintPhoto(
        image: images.photo(id),
        orientation: photo.orientation,
        caption: photo.caption,
      ),
      skLerp(from.x, to.x, e),
      skLerp(from.y, to.y, e) - arc * 60,
      skLerp(from.w, to.w, e) * (1 + arc * 0.18),
      skLerp(from.rot, to.rot, e) + arc * 0.25 * (from.x < to.x ? 1 : -1),
      style: SkPrintStyle(
        kind: kind,
        shadow: 14 + arc * 26,
        fall: arc * 18,
        caption: kind == SkPrintKind.print ? photo.place : null,
        capP: 1,
      ),
    );
  }

  /// The balloon crossing the finale → ending cut.
  static void _balloonFlight(
    ui.Canvas canvas,
    SkSceneSpec a,
    SkSceneSpec b,
    double p,
    double t,
  ) {
    const tr = SkFrame.transition;
    final sa = balloonScene(a.type);
    final sb = balloonScene(b.type);
    if (sa == null || sb == null) return;
    final f = SkBalloon.pose(sa, a.dur - tr / 2, a.dur);
    final g = SkBalloon.pose(sb, tr / 2, b.dur);
    if (f == null || g == null) return;
    final e = SkEase.sine(p);
    SkBalloon.draw(
      canvas,
      skLerp(f.x, g.x, e),
      skLerp(f.y, g.y, e),
      skLerp(f.s, g.s, e),
      t,
    );
  }
}
