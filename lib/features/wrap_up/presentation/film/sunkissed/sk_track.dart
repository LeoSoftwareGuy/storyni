import '../film_music.dart';

/// Sunkissed's track (#571): "Afrobeat" by kiravale, from Pixabay
/// (credits in `assets/audio/CREDITS.md`), replacing #551's placeholder.
///
/// It runs at 106 bpm and plays at its natural speed: the film keeps its
/// own 86 bpm clock (#557, `SkFrame.beat`), so its cuts aren't tied to the
/// music's beats (Leo, #571). The whole track (75.8 s) plays, longer than
/// the longest film (75 s); the film fades it out with its own ending.
abstract final class SkTrack {
  /// The track's own tempo; the film doesn't follow it.
  static const double bpm = 106;

  static const String asset = 'assets/audio/sunkissed_afrobeat.m4a';

  /// How long the bundled track plays, s.
  static const double length = 75.79;

  /// The player for the track, at its natural speed.
  static FilmMusicPlayer player() => JustAudioFilmMusicPlayer(asset);
}
