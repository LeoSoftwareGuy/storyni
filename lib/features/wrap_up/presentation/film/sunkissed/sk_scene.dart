import 'dart:math' as math;
import 'dart:ui' as ui;

import 'sk_balloon.dart';
import 'sk_camera.dart';
import 'sk_images.dart';
import 'sk_math.dart';
import 'sk_print.dart';
import 'sk_story.dart';
import 'sk_text.dart';
import 'sk_tokens.dart';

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

/// How much of its idle drift a carried print has at local time [u]
/// (#557): none while its flight lands (the first half of the transition
/// window), easing to all of it over the next second — so the print the
/// flight set down is exactly where the scene draws it.
double skCarryDrift(double u) =>
    SkEase.sine(skSat((u - SkFrame.transition / 2) / 1.0));

/// The longest stop label or day-page place (#557), in characters.
const skLabelChars = 22;

/// The name a stop or a day page writes for [photo] (#557): its place,
/// else a short caption (at most [skLabelChars], "…"). A photo [carried]
/// in from the scene before writes its place only when that scene showed
/// a caption instead — never the same words twice in a row (the hero's
/// caption on the route page).
String? skPlaceLabel(SkPhoto photo, {bool carried = false}) {
  final place = photo.place;
  final shown = photo.caption;
  if (carried) {
    return place != null && place != shown
        ? SkText.short(place, skLabelChars)
        : null;
  }
  final text = place ?? shown;
  return text == null ? null : SkText.short(text, skLabelChars);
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
  }) {
    // Words measure their place on screen from here (#557, safe area).
    SkText.frameBase = canvas.getTransform();
  }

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

  /// The scene's handwritten note line (#557), if it has one: Caveat in
  /// at most two lines of [maxWidth] centred on [x], the first baseline at
  /// [y], written on from [from] (seconds into the scene) over 0.8–1.8 s
  /// (about 30 characters a second) and never later than 55 % of the
  /// scene, so it stays to be read; under the current transform — so it
  /// moves with the scene's camera — and inside the safe area.
  void noteLine(
    double x,
    double y, {
    required double from,
    double maxWidth = SkFrame.width * 0.7,
    double size = 34,
    ui.Color color = SkColors.ink,
    ui.Color? shadow = const ui.Color.fromRGBO(255, 244, 228, 0.95),
  }) {
    final text = spec.line;
    if (text == null || text.isEmpty) return;
    final write = skClamp(text.length / 30, 0.8, 1.8);
    final start = math.min(from, d * 0.55 - write);
    SkText.lines(
      canvas,
      text,
      x,
      y,
      size,
      skSeg(u, start, start + write),
      maxWidth: maxWidth,
      color: color,
      shadow: shadow,
    );
  }

  /// The balloon of this scene, if it has one, under the current
  /// transform.
  /// [alpha] scales its own (Reduce Motion's parked balloon still fades).
  void balloon(SkBalloonScene scene, {bool skip = false, double alpha = 1}) {
    if (!spec.balloon || (skip && !reduced)) return;
    // Reduce Motion parks the balloon at the middle of its path.
    final b = SkBalloon.pose(scene, reduced ? d * 0.5 : u, d);
    if (b == null || alpha <= 0) return;
    SkBalloon.draw(
      canvas,
      b.x,
      b.y,
      b.s,
      t,
      alpha: b.alpha * alpha,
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
