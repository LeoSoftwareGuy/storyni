import 'dart:math' as math;

/// Last Round's beat clock (#476). Every scene is laid out in beats; this
/// turns beats into film seconds and back, so a track with another [bpm]
/// only rescales the film.
///
/// The reference render (docs/design/last-round/) cuts on a 0.5 s grid:
/// 120 bpm, beat 0 at T = 0.
class LrBeat {
  const LrBeat([this.bpm = referenceBpm]) : assert(bpm > 0, 'bpm: $bpm');

  /// The reference render's tempo.
  static const double referenceBpm = 120;

  /// The film is rendered (and exported) at 30 frames a second.
  static const int fps = 30;

  final double bpm;

  /// One beat, s: 0.5 at 120 bpm.
  double get beat => 60 / bpm;

  /// One 4/4 bar, s.
  double get bar => 4 * beat;

  double beatToSec(num beats) => beats * beat;

  double secToBeat(double seconds) => seconds / beat;

  /// The prototype's `beatEnv`: 1 on each beat, decaying with a 0.14 s
  /// time constant.
  double pulse(double t) {
    final b = t / beat;
    final f = b - b.floorToDouble();
    return math.exp(-f * beat / 0.14);
  }

  /// A one-shot envelope: 0 before [at], 1 on it, decaying with time
  /// constant [tau] (s) after.
  static double flare(double t, double at, double tau) =>
      t < at ? 0 : math.exp(-(t - at) / tau);

  /// The frame film time [t] falls in: grain changes once per frame.
  static int frameAt(double t) => (t * fps + 1e-9).floor();
}
