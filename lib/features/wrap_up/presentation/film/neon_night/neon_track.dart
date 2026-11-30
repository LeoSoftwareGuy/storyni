import '../film_music.dart';
import 'neon_beat.dart';

/// Neon Night's track (#388): "Melodic Techno 04" by vjgalaxy (credits in
/// `assets/audio/CREDITS.md`), one continuous cut that plays from the top
/// with the film.
///
/// It replaces #363's "Summer Party", which was cut into ten bar pieces
/// strung together to fit each film. Every join (and each piece's AAC
/// padding) pulled the audio off the film clock, so the music re-synced
/// with audible jumps. One asset has no joins.
///
/// The cut starts on a downbeat (the original's 2:07.625), so the film's
/// beat 0 is a kick: 2 quiet bars, then the drop at bar 3. It runs 42
/// bars (78.75 s), longer than the longest film (75 s); the film fades it
/// out with its own ending.
abstract final class NeonTrack {
  /// The track's tempo: the film runs on this clock when it plays the
  /// music.
  static const double bpm = 128;

  static const NeonBeat beat = NeonBeat(bpm);

  static const String asset = 'assets/audio/neon_night_melodic_techno.m4a';

  /// How long the bundled cut plays, s.
  static const double length = 78.75;

  /// The player for the track, on the film clock.
  static FilmMusicPlayer player() => JustAudioFilmMusicPlayer(asset);
}
