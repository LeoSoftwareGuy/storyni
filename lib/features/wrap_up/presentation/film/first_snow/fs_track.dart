import '../film_music.dart';
import 'fs_timeline.dart';

/// First Snow's track (#508): a PLACEHOLDER — a quiet music-box bed made
/// for the film (`docs/design/first-snow/tools/music.py`, credits in
/// `assets/audio/CREDITS.md`) until a licensed winter track replaces it
/// before release.
///
/// It runs at 92 bpm in 4/4, the film's own clock, so the server's cut
/// plays as sent. Beat 0 is the first downbeat: 2 quieter bars under the
/// opening. It runs 30 bars (78.3 s), longer than the longest film (75 s);
/// the film fades it out with its own ending.
abstract final class FsTrack {
  /// The track's tempo: the film's clock when it plays the music.
  static const double bpm = 92;

  static const FsBeat beat = FsBeat(bpm);

  static const String asset = 'assets/audio/first_snow_music_box.m4a';

  /// How long the bundled cut plays, s.
  static const double length = 78.26;

  /// The player for the track, on the film clock.
  static FilmMusicPlayer player() => JustAudioFilmMusicPlayer(asset);
}
