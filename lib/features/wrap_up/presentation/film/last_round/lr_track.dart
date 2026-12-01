import 'lr_beat.dart';

/// Last Round's music (#476): one licensed warm pub/indie track, played
/// as a separate track on the film clock. Leo supplies it; until then the
/// film plays silent on the reference clock and [asset] is null.
///
/// Everything the film needs from the track is here, so another track
/// only changes these numbers: its tempo, where its first downbeat is (the
/// film's beat 0), and the beat of the Finale's hit (the pints clink).
abstract final class LastRoundTrack {
  /// The track's tempo; the reference render's until the track arrives.
  static const double bpm = LrBeat.referenceBpm;

  static const LrBeat beat = LrBeat(bpm);

  /// Where the film's beat 0 sits in the track, s.
  static const double firstDownbeat = 0;

  /// The Finale's hit, in the Finale's local beats: the pints clink and
  /// the balloon glows up (LAST_ROUND_SPEC §5.8)…
  static const double finaleHitBeat = 8;

  /// …and clink again.
  static const double secondClinkBeat = 12;

  /// The bundled track, or null while there is none.
  static const String? asset = null;
}
