import 'dart:ui' as ui;

import 'sk_balloon.dart';
import 'sk_camera.dart';
import 'sk_images.dart';
import 'sk_print.dart';
import 'sk_story.dart';

/// Where a photo's print sits on screen at a moment of its scene, so a
/// photo carried across a cut can fly from one scene's slot to the next's
/// (spec §3, "Carry-over"; the engine's `slot`).
class SkSlot {
  const SkSlot(
    this.x,
    this.y,
    this.w,
    this.rot, [
    this.kind = SkPrintKind.print,
  ]);

  final double x;
  final double y;
  final double w;
  final double rot;
  final SkPrintKind kind;
}

/// What a scene draws with at one moment of film time.
class SkSceneContext {
  SkSceneContext({
    required this.canvas,
    required this.spec,
    required this.u,
    required this.t,
    required this.images,
    required this.trip,
    this.hide,
    this.lowTier = false,
    this.reduced = false,
  });

  final ui.Canvas canvas;
  final SkSceneSpec spec;

  /// Local scene time, in seconds; `t` is film time.
  final double u;
  final double t;
  final SkImageSource images;
  final SkTrip trip;

  /// A photo the scene leaves out: it is flying across the cut.
  final String? hide;

  /// The light particle tier (fewer glitter, fireflies; lighter caustics).
  final bool lowTier;

  /// Reduce Motion: ambient time is frozen, the balloon is parked, the
  /// camera is held (the spec's `still`).
  final bool reduced;

  double get d => spec.dur;

  /// [photo] as a print draws it.
  SkPrintPhoto print(SkPhoto photo) => SkPrintPhoto(
    image: images.photo(photo.id),
    orientation: photo.orientation,
    caption: photo.caption,
  );

  /// The balloon of this scene, if it has one, under the current
  /// transform.
  void balloon(SkBalloonScene scene, {bool skip = false}) {
    if (!spec.balloon || (skip && !reduced)) return;
    // Reduce Motion parks the balloon at the middle of its path.
    final b = SkBalloon.pose(scene, reduced ? d * 0.5 : u, d);
    if (b == null) return;
    SkBalloon.draw(
      canvas,
      b.x,
      b.y,
      b.s,
      t,
      alpha: b.alpha,
      shadow: b.shadow,
      dark: b.dark,
      reduceMotion: reduced,
    );
  }
}

/// One scene type: its camera, where its prints sit and how it draws
/// (the engine's `SC.<scene>`).
abstract class SkSceneDef {
  const SkSceneDef();

  /// The camera at local time [u].
  SkCamera cam(SkSceneSpec spec, double u);

  /// The screen pose of photo [k] at local time [u], or null when the
  /// scene has no such slot.
  SkSlot? slot(SkSceneSpec spec, double u, int k) => null;

  void draw(SkSceneContext c);
}
