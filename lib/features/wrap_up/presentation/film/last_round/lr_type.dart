import 'package:flutter/painting.dart';

/// Last Round's type (#476), all bundled, all rendering Latin and
/// Cyrillic:
/// - chalk and marker: Permanent Marker, falling back to Caveat (bold) for
///   Cyrillic;
/// - the neon script: Yellowtail, falling back to Marck Script;
/// - receipts, tabs and labels: JetBrains Mono.
abstract final class LrType {
  static const chalkFamily = 'PermanentMarker';
  static const chalkFallback = ['Caveat'];
  static const scriptFamily = 'Yellowtail';
  static const scriptFallback = ['MarckScript'];
  static const monoFamily = 'JetBrainsMono';

  /// Chalk on a board, marker on a print.
  static TextStyle chalk(
    double size, {
    Color? color,
    Paint? foreground,
    double letterSpacing = 1,
    double height = 1.0,
    bool onPhoto = false,
  }) => TextStyle(
    fontFamily: chalkFamily,
    fontFamilyFallback: chalkFallback,
    fontSize: size,
    // The Caveat fallback is variable: bold reads like a marker.
    fontWeight: FontWeight.w700,
    fontVariations: const [FontVariation.weight(700)],
    color: foreground == null ? color : null,
    foreground: foreground,
    letterSpacing: letterSpacing,
    height: height,
    // Straight on the bar photo, chalk gets a soft dark halo so it keeps
    // its contrast (≥ 4.5:1) whatever lies behind it.
    shadows: onPhoto ? onPhotoShadows : null,
  );

  static const onPhotoShadows = [
    Shadow(color: Color(0xCC0A0402), blurRadius: 22),
    Shadow(color: Color(0x990A0402), blurRadius: 6, offset: Offset(0, 2)),
  ];

  /// The chapter numeral on the chalkboard: chunky, drawn as an outline
  /// and hatched (digits only, so no Cyrillic is needed).
  static TextStyle numeral(double size, {Color? color, Paint? foreground}) =>
      TextStyle(
        fontFamily: 'BigShouldersDisplay',
        fontSize: size,
        fontWeight: FontWeight.w900,
        fontVariations: const [FontVariation.weight(900)],
        color: foreground == null ? color : null,
        foreground: foreground,
        height: 1,
      );

  /// The neon script ("Friday Drinks", "Storyni").
  static TextStyle script(double size, {Color? color, Paint? foreground}) =>
      TextStyle(
        fontFamily: scriptFamily,
        fontFamilyFallback: scriptFallback,
        fontSize: size,
        color: foreground == null ? color : null,
        foreground: foreground,
        height: 1.1,
      );

  /// Receipts, tabs and labels.
  static TextStyle mono(
    double size, {
    Color? color,
    int weight = 500,
    double letterSpacing = 1,
    double height = 1.25,
  }) => TextStyle(
    fontFamily: monoFamily,
    fontSize: size,
    fontWeight: FontWeight.values[(weight ~/ 100 - 1).clamp(0, 8)],
    fontVariations: [FontVariation.weight(weight.toDouble())],
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}
