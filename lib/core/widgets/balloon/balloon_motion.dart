import 'dart:math' as math;

import 'balloon_pose.dart';

/// The balloon's motion as pure functions of time (#618,
/// `docs/design/balloon-loading/BALLOON-LOADING.md` and the prototype's
/// RENDER block, which wins where the two differ). `t` is seconds since
/// the state started; nothing here keeps state, so a frame at `t` is always
/// the same frame.
abstract final class BalloonMotion {
  /// The master loop: every periodic term of [climb] divides it (the lowest
  /// common multiple of 3.6 s and 5.4 s), so `climb(t)` and
  /// `climb(t + loop)` are the same frame.
  static const loop = 10.8;

  /// The bob's period.
  static const bobPeriod = 3.6;

  /// The burner's and the sway's period.
  static const burnerPeriod = 5.4;

  /// The polaroid `collect` cycle (§2.3): every 5.4 s, from 2.7 s.
  static const collectPeriod = 5.4;
  static const collectOffset = 2.7;

  /// How long a polaroid flies to the basket.
  static const collectFly = 2.6;

  /// How long `descend` takes before it settles (§2.6).
  static const descendSeconds = 2.4;

  /// The lift-off handoff into the player (§2.5).
  static const liftOffSeconds = 0.8;

  /// The landing on the check (§3.3).
  static const landSeconds = 0.9;

  /// The burner's pilot light between flares.
  static const pilot = 0.12;

  static const _tau = math.pi * 2;

  // --- Curves (the prototype's helpers) --------------------------------

  static double clamp01(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);

  static double lerp(double a, double b, double x) => a + (b - a) * x;

  /// Smoothstep from [e0] to [e1].
  static double smooth(double e0, double e1, double x) {
    final u = clamp01((x - e0) / (e1 - e0));
    return u * u * (3 - 2 * u);
  }

  static double easeInOutSine(double x) =>
      -(math.cos(math.pi * clamp01(x)) - 1) / 2;

  static double easeInCubic(double x) {
    final c = clamp01(x);
    return c * c * c;
  }

  static double easeOutCubic(double x) {
    final c = 1 - clamp01(x);
    return 1 - c * c * c;
  }

  /// [a] mod [b], always 0 ≤ result < b.
  static double wrap(double a, double b) => ((a % b) + b) % b;

  // --- The burner ------------------------------------------------------

  /// A 0.6 s flare once per [period], on top of a [base] pilot light
  /// (§1): 0–1.
  static double flicker(
    double t, {
    double period = burnerPeriod,
    double offset = 0,
    double base = pilot,
  }) {
    final u = wrap(t - offset, period);
    if (u > 0.6) return base;
    final jitter =
        0.8 + 0.2 * math.sin(_tau * 11 * u) * math.sin(_tau * 7 * u + 1);
    return base + (1 - base) * math.sin(math.pi * u / 0.6) * jitter;
  }

  // --- Full screen (§2) --------------------------------------------------

  /// `climb` (and `idle`): bob, sway, burner, and the basket's dip as each
  /// polaroid lands (§2.2, §2.3). [height] is the screen's height.
  static BalloonPose climb(double t, {required double height}) {
    final bob = 0.008 * height * math.sin(_tau * t / bobPeriod);
    return BalloonPose(
      dy: bob + collectDip(t, height: height),
      rotation: 0.038 * math.sin(_tau * t / burnerPeriod + 0.6),
      burner: flicker(t),
    );
  }

  /// The basket's dip as a polaroid lands in it: 0 outside 2.55–3.15 s of
  /// each collect cycle, and before the first card has landed.
  static double collectDip(double t, {required double height}) {
    if (t < collectOffset + 2.55) return 0;
    final u = wrap(t - collectOffset, collectPeriod);
    if (u <= 2.55 || u >= 3.15) return 0;
    return 0.005 * height * math.sin(math.pi * (u - 2.55) / 0.6);
  }

  /// Reduce Motion (§5): fixed in place, alpha 0.86 → 1 and scale ±1.2 %
  /// over 4 s, the burner at pilot level.
  static BalloonPose breathing(
    double t, {
    double alphaFloor = 0.86,
    double scaleAmplitude = 0.012,
    double burner = pilot,
  }) {
    final s = math.sin(_tau * t / 4);
    return BalloonPose(
      burner: burner,
      alpha: alphaFloor + (1 - alphaFloor) * (0.5 + 0.5 * s),
      scale: 1 + scaleAmplitude * s,
    );
  }

  /// `descend` (§2.6): the burner goes out, the balloon drifts down 13 % of
  /// the screen over 2.4 s and settles, breathing, never frozen. Reduce
  /// Motion shows it settled at once.
  static BalloonPose descend(
    double t, {
    required double height,
    bool reduced = false,
  }) {
    if (reduced) return BalloonPose(dy: 0.13 * height, alpha: 0.9);
    final fall = easeInOutSine(t / descendSeconds);
    final settledBob =
        0.003 * height * math.sin(_tau * t / 5) * smooth(2, 3, t);
    return BalloonPose(
      dy: 0.13 * height * fall + settledBob,
      rotation: 0.017 * math.sin(_tau * t / 6.2),
      burner: flicker(t) * (1 - smooth(0, 1.2, t)),
      alpha: 1 - 0.1 * fall,
    );
  }

  /// `lift_off` (§2.5) at [v] = time in lift-off / 0.8 s, from the pose
  /// the balloon had when it started: up and out of frame (75 % of the
  /// screen) while it shrinks to 85 %. Reduce Motion doesn't lift: the
  /// screen crossfades instead.
  static BalloonPose liftOff(
    double v,
    BalloonPose from, {
    required double height,
  }) => from.copyWith(
    dy: from.dy - 0.75 * height * easeInCubic(v),
    scale: from.scale * (1 - 0.15 * clamp01(v)),
  );

  // --- Inline (§4) -------------------------------------------------------

  /// The 24–32 pt balloon: a small bob and the burner, nothing else.
  /// Reduce Motion: alpha breathing only.
  static BalloonPose inline(
    double t, {
    required double size,
    bool reduced = false,
  }) {
    if (reduced) return breathing(t, scaleAmplitude: 0);
    return BalloonPose(
      dy: 1.2 * (size / 28) * math.sin(_tau * t / bobPeriod),
      burner: flicker(t, offset: 0.4),
    );
  }

  // --- On the flight path (§3, for the saving sheet, #617) ---------------
  //
  // These poses' [BalloonPose.dy] is the basket bottom's offset from its
  // point on the path (up is −), not an offset from a resting position.

  /// The basket's gap above the path while travelling.
  static const pathGap = 9.0;

  /// The landing mark's radius: the basket settles on top of it.
  static const checkRadius = 11.0;

  /// `travel(progress)`: the caller places the balloon at `progress`; this
  /// adds the bob, sway, lean into travel and the burner. Reduce Motion:
  /// no bob, sway or lean, alpha breathing.
  static BalloonPose travel(double t, {bool reduced = false}) {
    if (reduced) {
      return breathing(
        t,
        alphaFloor: 0.88,
        scaleAmplitude: 0,
        burner: 0.1,
      ).copyWith(dy: -pathGap);
    }
    return BalloonPose(
      dy: -pathGap + 2.5 * math.sin(_tau * t / bobPeriod),
      rotation: 0.035 + 0.02 * math.sin(_tau * t / burnerPeriod),
      burner: flicker(t, offset: 1),
    );
  }

  /// `land` at [v] = time in land / 0.9 s (relative to the landing mark's
  /// centre): settles onto the check with a small squash. [t] is the
  /// state's clock for the bob that fades out. Reduce Motion: already on
  /// the check (the caller fills the check alone).
  static BalloonPose land(double v, double t, {bool reduced = false}) {
    if (reduced) {
      return breathing(
        t,
        alphaFloor: 0.88,
        scaleAmplitude: 0,
        burner: 0.1,
      ).copyWith(dy: -checkRadius);
    }
    final c = clamp01(v);
    final bob = 2.5 * math.sin(_tau * t / bobPeriod) * (1 - c);
    return BalloonPose(
      dy: -lerp(pathGap + checkRadius, checkRadius, easeOutCubic(c)) + bob,
      rotation:
          0.035 * (1 - c) + 0.02 * math.sin(_tau * t / burnerPeriod) * (1 - c),
      burner: flicker(t, offset: 1),
      squash: 0.04 * math.sin(math.pi * clamp01((c - 0.55) / 0.45)),
    );
  }

  /// `done`: sitting on the check with a 1 pt bob (4 s) and its burner.
  static BalloonPose landed(double t, {bool reduced = false}) {
    if (reduced) {
      return breathing(
        t,
        alphaFloor: 0.88,
        scaleAmplitude: 0,
        burner: 0.1,
      ).copyWith(dy: -checkRadius);
    }
    return BalloonPose(
      dy: -checkRadius + math.sin(_tau * t / 4),
      burner: flicker(t, offset: 1, base: 0.1),
    );
  }
}
