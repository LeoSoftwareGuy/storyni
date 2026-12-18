import '../film_music.dart';
import 'fs_timeline.dart';

/// First Snow's track (#592): "Acoustic Folk" by thesilentthunder (Pixabay,
/// id 597954; credits in `assets/audio/CREDITS.md`), replacing #508's
/// synthesized music-box placeholder.
///
/// The film keeps its own clock ([bpm] is its reference tempo, 92; a film
/// runs at 86–92 bpm, #557). The track is ~120 bpm, so it plays at its
/// natural speed ([speedFor] is 1) and cuts aren't tied to its beats, as
/// Sunkissed's. The bundled cut is the first 80 s, longer than the longest
/// film (75 s); the film fades it out with its own ending.
abstract final class FsTrack {
  /// The film's reference tempo, not the music's.
  static const double bpm = 92;

  static const FsBeat beat = FsBeat(bpm);

  static const String asset = 'assets/audio/first_snow_acoustic_folk.m4a';

  /// How long the bundled cut plays, s.
  static const double length = 80;

  /// The music's playback speed for a film at [filmBpm]: always natural.
  static double speedFor(double filmBpm) => 1;

  /// The player for the track, on the film clock.
  static FilmMusicPlayer player() => JustAudioFilmMusicPlayer(asset);
}
