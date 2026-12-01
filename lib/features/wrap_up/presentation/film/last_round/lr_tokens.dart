import 'package:flutter/painting.dart';

/// Last Round's palette (#476): the prototype's (`last-round.jsx` `C`,
/// LAST_ROUND_SPEC §3.1). Film-local like `NeonColors`: the film is a
/// fixed composition that doesn't follow the app theme.
abstract final class LrColors {
  /// The canvas fill.
  static const night = Color(0xFF0E0604);

  /// Behind the bar photo (LAST_ROUND_PHOTO_BG_SPEC §2).
  static const base = Color(0xFF140805);

  /// The neon sign's tubes, the script's glow; its hot core.
  static const neon = Color(0xFFFF2E2E);
  static const neonCore = Color(0xFFFFE3DC);

  /// The core stroke of every tube.
  static const tubeCore = Color(0xFFFFF1EC);

  /// The basket and flame tubes, the first chapter's accent, the progress
  /// bar, beer light.
  static const amber = Color(0xFFFFB347);

  /// Marker circles, the signature, the sticker's line art, the star.
  static const red = Color(0xFFD6262B);

  /// The Finale headline's outline.
  static const headlineStroke = Color(0xFFA3121A);

  /// Chalkboards: the board, its wooden frame, the chalk.
  static const slate = Color(0xFF1B1D1A);
  static const frame = Color(0xFF6A3E20);
  static const frameDark = Color(0xFF3E2210);
  static const chalk = Color(0xFFF1ECE0);
  static const chalkYellow = Color(0xFFF4D77A);

  /// Chalk numerals by chapter: amber, coral, chalk yellow, cream…
  static const accents = [amber, Color(0xFFFF6A4D), chalkYellow, cream];

  /// Instant prints (a gradient), receipts and slips, their ink.
  static const print = Color(0xFFFBF9F3);
  static const printShade = Color(0xFFECE6DA);
  static const receipt = Color(0xFFF4F0E6);
  static const ink = Color(0xFF2A2420);
  static const inkSoft = Color(0xFF6B625A);
  static const tape = Color(0xC7ECE0C4);

  /// The beer mat (a radial gradient).
  static const kraft = Color(0xFFCFAB7A);
  static const kraftMid = Color(0xFFA98454);
  static const kraftDark = Color(0xFF8E6B40);

  /// The square coaster on the chalkboard card.
  static const coaster = Color(0xFFEEDDBA);
  static const coasterShade = Color(0xFFD4BC8E);

  /// The receipt clip.
  static const brass = Color(0xFFB08850);
  static const brassDark = Color(0xFF6E5228);

  /// The end line under "Storyni".
  static const cream = Color(0xFFEAD9B8);

  /// The black band under a chapter card.
  static const band = Color(0xFF140B06);
  static const bandDark = Color(0xFF060302);

  /// The wall of shame: cork, its frame, the cardboard sign and its
  /// marker, the push pins.
  static const cork = Color(0xFFB07A44);
  static const corkDark = Color(0xFF946234);
  static const corkFrame = Color(0xFF5A3418);
  static const sign = Color(0xFFCDA373);
  static const signDark = Color(0xFFA97C4C);
  static const signInk = Color(0xFF1E1611);
  static const bulb = Color(0xFFFFC260);
  static const pins = [
    Color(0xFFD6262B),
    Color(0xFF2F6FD0),
    Color(0xFFF2C230),
    Color(0xFF2F9A55),
  ];

  /// The wooden wall band behind the burst (its lip).
  static const wall = Color(0xFF33190D);
  static const wallLine = Color(0xFF1C0D07);

  /// The pints: beer top to bottom, foam top to bottom.
  static const beer = Color(0xFFF7A526);
  static const beerDeep = Color(0xFFC8670E);
  static const foam = Color(0xFFFFF8E8);
  static const foamShade = Color(0xFFEEDDB8);

  /// The peak's props: the coasters, the notebook, the pen.
  static const cardGreen = Color(0xFF3E5B3A);
  static const cardGreenLine = Color(0xFFD8C79A);
  static const cardYellow = Color(0xFFE8C26E);
  static const notebook = Color(0xFFF3EFE6);
  static const pen = Color(0xFF2848A8);

  /// Doodles and stickers on the peak's prints.
  static const stickerPink = Color(0xFFFF5FA2);
  static const stickerYellow = Color(0xFFF2C230);
}
