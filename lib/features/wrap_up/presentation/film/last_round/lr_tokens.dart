import 'package:flutter/painting.dart';

/// Last Round's palette (#476), read off the reference render. Film-local
/// like `NeonColors`: the film is a fixed composition that doesn't follow
/// the app theme.
abstract final class LrColors {
  /// Behind the bar photo (LAST_ROUND_PHOTO_BG_SPEC §2).
  static const base = Color(0xFF140805);

  /// The neon sign's tubes and the script.
  static const neonPink = Color(0xFFFF5A6E);
  static const neonPinkCore = Color(0xFFFFD3D8);
  static const neonYellow = Color(0xFFFFC24A);
  static const neonYellowCore = Color(0xFFFFF1C8);

  /// Chalkboards: slate, its wooden frame and the chalk.
  static const slate = Color(0xFF2A2A27);
  static const slateLight = Color(0xFF3A3A36);
  static const frame = Color(0xFF6B4524);
  static const frameDark = Color(0xFF3E2512);
  static const chalk = Color(0xFFEDEAE2);
  static const chalkYellow = Color(0xFFE8C46A);
  static const chalkDim = Color(0xFF77725F);

  /// Paper: prints, receipts, tags.
  static const print = Color(0xFFF4F1EA);
  static const printShade = Color(0xFFD9D4C8);
  static const receipt = Color(0xFFF3EFE6);
  static const ink = Color(0xFF231F1B);
  static const inkSoft = Color(0xFF5A544C);
  static const tape = Color(0xFFE9DFC0);
  static const kraft = Color(0xFFC9A46A);
  static const kraftDark = Color(0xFF8E6A3A);
  static const coaster = Color(0xFFE9DDBE);
  static const coasterRing = Color(0xFFC4AE80);

  /// The marker: circles, stars, the signature.
  static const marker = Color(0xFFD7263D);
  static const markerYellow = Color(0xFFF2C14E);

  /// The wall of shame's corkboard, pins and lights.
  static const cork = Color(0xFFB4884F);
  static const corkDark = Color(0xFF7C5A2E);
  static const bulb = Color(0xFFFFD98A);
  static const pins = [
    Color(0xFFD7263D),
    Color(0xFF2E9E5B),
    Color(0xFF3A6FD8),
    Color(0xFFF2C14E),
  ];

  /// The wooden wall band behind a pile of prints.
  static const wall = Color(0xFF3A1F10);
  static const wallLine = Color(0xFF24120A);

  /// The pints.
  static const beer = Color(0xFFF2A633);
  static const beerDeep = Color(0xFFD98418);
  static const foam = Color(0xFFFFF4DC);

  /// The Last Orders props.
  static const cardGreen = Color(0xFF2F5A3A);
  static const cardYellow = Color(0xFFD9B35A);
  static const notebook = Color(0xFFF1EEE6);
  static const pen = Color(0xFF2B55B5);
}
