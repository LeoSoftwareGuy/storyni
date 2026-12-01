import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Last Round's type (#476; LAST_ROUND_SPEC §3.2, `last-round.jsx`), all
/// bundled, all rendering Latin and Cyrillic:
/// - the neon script (the title, "Storyni"): Neonderthaw, falling back to
///   Marck Script for Cyrillic;
/// - chalk and marker (headlines, numerals' words, captions): Permanent
///   Marker, falling back to Caveat (bold) for Cyrillic;
/// - receipts, tags, labels and the chalk numerals: IBM Plex Mono.
abstract final class LrType {
  static const scriptFamily = 'Neonderthaw';
  static const scriptFallback = ['MarckScript'];
  static const handFamily = 'PermanentMarker';
  static const handFallback = ['Caveat'];
  static const monoFamily = 'IBMPlexMono';

  /// The prototype's `fit`: the size at which [text] ([k] em a character)
  /// fills [maxWidth], at most [maxSize]. For lines on several rows, the
  /// longest.
  static double fit(String text, double maxWidth, double maxSize, double k) {
    final longest = text
        .split('\n')
        .fold(0, (n, l) => math.max(n, l.runes.length));
    return math.min(maxSize, maxWidth / (math.max(1, longest) * k));
  }

  /// Chalk on a board, marker on a print (`Chalk` / `Marker`).
  static TextStyle hand(
    double size, {
    Color? color,
    Paint? foreground,
    double height = 1.0,
    List<Shadow>? shadows,
  }) => TextStyle(
    fontFamily: handFamily,
    fontFamilyFallback: handFallback,
    fontSize: size,
    // The Caveat fallback is variable: bold reads like a marker.
    fontWeight: FontWeight.w700,
    fontVariations: const [FontVariation.weight(700)],
    color: foreground == null ? color : null,
    foreground: foreground,
    height: height,
    shadows: shadows,
  );

  /// Chalk's soft edge (`0 0 1px` in its own colour).
  static List<Shadow> chalkEdge(Color color) => [
    Shadow(color: color, blurRadius: 1),
    const Shadow(color: Color(0x0FFFFFFF), blurRadius: 10),
  ];

  /// The neon script: [glow] scales the prototype's text-shadow
  /// `0 0 3px neon, 0 0 10g, 0 0 26g, 0 0 60g neon@60%`.
  static TextStyle script(
    double size, {
    required Color core,
    required Color glow,
    double glowScale = 1,
  }) => TextStyle(
    fontFamily: scriptFamily,
    fontFamilyFallback: scriptFallback,
    fontSize: size,
    color: core,
    height: 1.1,
    shadows: [
      Shadow(color: glow, blurRadius: 3),
      Shadow(color: glow, blurRadius: 10 * glowScale),
      Shadow(color: glow, blurRadius: 26 * glowScale),
      Shadow(color: glow.withValues(alpha: .6), blurRadius: 60 * glowScale),
    ],
  );

  /// Receipts, tags and labels: IBM Plex Mono 500 / 600 / 700.
  static TextStyle mono(
    double size, {
    Color? color,
    Paint? foreground,
    int weight = 500,
    double letterSpacing = 2,
    double height = 1.3,
  }) => TextStyle(
    fontFamily: monoFamily,
    fontSize: size,
    fontWeight: switch (weight) {
      >= 700 => FontWeight.w700,
      >= 600 => FontWeight.w600,
      _ => FontWeight.w500,
    },
    color: foreground == null ? color : null,
    foreground: foreground,
    letterSpacing: letterSpacing,
    height: height,
  );
}
