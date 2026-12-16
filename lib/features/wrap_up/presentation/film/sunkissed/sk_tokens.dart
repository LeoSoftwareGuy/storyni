import 'dart:ui';

/// Sunkissed's design tokens (#551, `docs/design/sunkissed/SUNKISSED.md`
/// §0 and `src/engine.js`): the frame, the palette and the plates,
/// cut-outs and sprites. The engine's logical frame is 540 × 960; every
/// position in the spec is a fraction of it, and the painter scales the
/// frame to the screen. Where the spec and the engine disagree the engine
/// wins (the design README).
abstract final class SkFrame {
  static const double width = 540;
  static const double height = 960;
  static const Rect rect = Rect.fromLTWH(0, 0, width, height);

  /// One beat, in seconds (86 bpm, ~0.7 s: #557 slowed the film ~15 %
  /// from 100 bpm after the Oman phone test).
  static const double beat = 60 / 86;

  /// A transition's window, centred on the cut (#557: 1.2 s, was 1.0).
  static const double transition = 1.2;
}

/// The engine's palette `C`.
abstract final class SkColors {
  static const gold = Color(0xFFE9B04C);
  static const coral = Color(0xFFE46F55);
  static const cream = Color(0xFFFBF1DE);
  static const paper = Color(0xFFFBF8F1);
  static const turquoise = Color(0xFF2FA89F);
  static const ink = Color(0xFF4A3022);
  static const inkSoft = Color(0xFF6B4A36);
}

/// The 13 plates, one per scene type (§2), at 720 × 1290. Plates 01, 06,
/// 08 and 11 have their props removed and the gap inpainted: the props
/// are [SkCutout]s, drawn at their own parallax depth.
enum SkPlate {
  p01,
  p02,
  p03,
  p04,
  p05,
  p06,
  p07,
  p08,
  p09,
  p10,
  p11,
  p12,
  p13;

  String get asset => 'assets/film/sunkissed/plates/$name.webp';

  /// The plates a film loads: plate 03 is no longer drawn, the day page's
  /// sky is (#569, `SkSky`).
  static const loaded = [
    p01,
    p02,
    p04,
    p05,
    p06,
    p07,
    p08,
    p09,
    p10,
    p11,
    p12,
    p13,
  ];
}

/// A foreground prop (Rule 4): its plate rect (fractions of the frame)
/// and its parallax depth `f`.
enum SkCutout {
  // Every prop sits on its plate's surface, its shadow and ring baked into
  // the plate: f = 1.0, so it moves exactly with the plate (#569; the
  // design's 1.06–1.12 slid them off their shadows). Their motion is their
  // own: ice glints, the condensation drop, the candle's flicker.
  glasses(SkPlate.p01, Rect.fromLTWH(0.0, 0.0667, 0.4319, 0.2566), 1.0),
  lemon(SkPlate.p01, Rect.fromLTWH(0.7986, 0.6930, 0.2014, 0.1574), 1.0),
  coffee(SkPlate.p06, Rect.fromLTWH(0.3208, 0.0, 0.3583, 0.1946), 1.0),
  camera(SkPlate.p08, Rect.fromLTWH(0.1375, 0.6891, 0.7292, 0.2574), 1.0),
  candle(SkPlate.p11, Rect.fromLTWH(0.3778, 0.8341, 0.2444, 0.1419), 1.0);

  const SkCutout(this.plate, this.rect, this.depth);

  final SkPlate plate;

  /// Where the prop sits on its plate, as fractions of the frame.
  final Rect rect;

  /// The parallax depth `f`: 1 = the plate's own.
  final double depth;

  String get asset => 'assets/film/sunkissed/cutouts/$name.webp';
}

/// The procedural textures the engine builds at start-up, exported 1:1 by
/// the design (so a port loads them rather than rebuilding them).
enum SkSprite {
  leaf,
  glow,
  cloud,
  caustic,
  fog,
  grain0,
  grain1,
  grain2,
  grain3;

  /// The file: `grain0` is `grain_0.png`.
  String get asset =>
      'assets/film/sunkissed/sprites/${name.replaceFirstMapped(RegExp(r'^grain(\d)$'), (m) => 'grain_${m[1]}')}.png';

  /// The four 192 px grain tiles.
  static const grains = [grain0, grain1, grain2, grain3];
}

/// The hand lettering (Caveat 500 / 700). Sunkissed reuses Field Notes'
/// bundled Caveat files (`FNHand`, `FNHandBold`), which carry Cyrillic;
/// the design's Latin-only woff2 subset isn't bundled.
abstract final class SkFonts {
  static const medium = 'FNHand';
  static const bold = 'FNHandBold';

  static String family(int weight) => weight >= 600 ? bold : medium;
}
