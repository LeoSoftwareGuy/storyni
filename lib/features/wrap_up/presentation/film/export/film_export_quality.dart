/// Save video's one quality, the same for every film and every user
/// (#617): 1080 × 1920 at 60 fps, H.264 at 12 Mbps, AAC music.
///
/// 60 fps keeps First Snow's drifting prints and captions smooth (at 30
/// they stepped), and 12 Mbps keeps 10–25 % more photo detail than 8 on
/// Sunkissed's grain-heavy frames (Leo's iPhone tests).
abstract final class FilmExportQuality {
  static const fps = 60;

  /// Video bits a second.
  static const bitrate = 12000000;
}
