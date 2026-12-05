import '../film_music.dart';
import 'fn_timeline.dart';

/// Field Notes' track (#494): "Folk Hip Hop" by vibehorn (credits in
/// `assets/audio/CREDITS.md`), one continuous cut that plays from the top
/// with the film.
///
/// It runs at 99 bpm in 4/4 (the backbeat on 2 and 4), inside the spec's
/// 90–110, so the film runs on its clock: the server's cut (made at 96 bpm)
/// plays as sent, every scene about 3 % quicker (spec: "a different track
/// only changes bpm, and the film rescales"). The cut starts on the first
/// downbeat, so the film's beat 0 is one: 4 quiet bars under the opening,
/// then the band. It runs 33 bars (80 s), longer than the longest film
/// (75 s); the film fades it out with its own ending.
abstract final class FnTrack {
  /// The track's tempo: the film's clock when it plays the music.
  static const double bpm = 99;

  static const FnBeat beat = FnBeat(bpm);

  static const String asset = 'assets/audio/field_notes_folk_hip_hop.m4a';

  /// How long the bundled cut plays, s.
  static const double length = 80;

  /// The player for the track, on the film clock.
  static FilmMusicPlayer player() => JustAudioFilmMusicPlayer(asset);
}
