import '../film_music.dart';
import 'sk_tokens.dart';

/// Sunkissed's track (#551): a PLACEHOLDER — a plucked-string bed with a
/// soft pulse on every beat, made for the film
/// (`docs/design/sunkissed/tools/music.py`, credits in
/// `assets/audio/CREDITS.md`) until a licensed warm-weather track replaces
/// it before release.
///
/// It runs at 86 bpm in 4/4 (#557, was 100) — the film's own clock
/// (~0.7 s a beat, [SkFrame.beat]), so the server's cut plays as sent.
/// Beat 0 is the first downbeat. It runs 28 bars (78.1 s), longer than the
/// longest film (75 s); the film fades it out with its own ending.
abstract final class SkTrack {
  /// The track's tempo.
  static const double bpm = 86;

  static const String asset = 'assets/audio/sunkissed_plucked_bed.m4a';

  /// How long the bundled cut plays, s.
  static const double length = 78.14;

  /// The player for the track, on the film clock.
  static FilmMusicPlayer player() => JustAudioFilmMusicPlayer(asset);
}
