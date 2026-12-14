import 'dart:ui';

/// First Snow's design tokens (#508, FIRST_SNOW_SPEC.md §1–2, §8): the
/// frame, colours, type, plates and the plates' slots. Every position is
/// a fraction of the 1080 × 1920 frame ([FsFrame.at]).
abstract final class FsFrame {
  static const double width = 1080;
  static const double height = 1920;
  static const Rect rect = Rect.fromLTWH(0, 0, width, height);

  /// A slot point in frame pixels.
  static Offset at(FsPoint p) => Offset(p.x * width, p.y * height);

  static List<Offset> quad(List<FsPoint> q) => [for (final p in q) at(p)];
}

/// A point as fractions of the frame.
typedef FsPoint = ({double x, double y});

/// A print's centre (fractions of the frame) and tilt (rad).
typedef FsTilted = ({double x, double y, double rot});

/// A print's centre, tilt and width, as fractions of the frame.
typedef FsTiltedPrint = ({double x, double y, double rot, double w});

/// An ellipse as fractions of the frame (radii of its width), and its tilt.
typedef FsEllipse = ({double x, double y, double rx, double ry, int deg});

/// The engine's palette `C` (spec §1).
abstract final class FsColors {
  static const snow = Color(0xFFF6F9FC);
  static const snowShade = Color(0xFFDCE6F1);
  static const ice = Color(0xFFBFD8EA);
  static const iceDeep = Color(0xFF7FA6C6);
  static const silver = Color(0xFFC9D3DE);
  static const navy = Color(0xFF14213D);
  static const navy2 = Color(0xFF1D3157);
  static const blueHour = Color(0xFF2C4570);
  static const ink = Color(0xFF22385F);
  static const inkSoft = Color(0xFF3E5A86);
  static const dusk = Color(0xFFD9A0AE);
  static const gold = Color(0xFFEFC58C);
  static const amber = Color(0xFFFFB45E);
  static const amberDeep = Color(0xFFE6852F);
  static const cream = Color(0xFFFBEAD0);
  static const paper = Color(0xFFF4F1EA);

  /// The film's dark between scenes and its fades.
  static const base = Color(0xFF0D1424);

  /// Ink pressed into snow.
  static const pressedInk = Color.fromRGBO(26, 48, 90, 0.95);

  /// Print paper.
  static const printPaper = Color(0xFFF8F8F5);
  static const printInk = Color(0xFF2C3346);
  static const labelPaper = Color(0xFFEFEEE8);
  static const labelInk = Color(0xFF2B2F3A);
}

/// The film's faces (spec §2), bundled with Latin and Cyrillic.
enum FsFont {
  /// Pangolin: a finger in frost, pressed into snow.
  hand('FSHand'),

  /// Caveat 600: captions on prints.
  marker('FSMarker'),

  /// Cormorant Garamond 500 italic: lines and dates.
  serif('FSSerif', italic: true),

  /// Cormorant Garamond 500 upright: the Storyni mark.
  serifUp('FSSerif'),

  /// Cormorant SC 500: hero titles.
  caps('FSCaps'),

  /// PT Mono: labels, counters, counts.
  mono('FSMono');

  const FsFont(this.family, {this.italic = false});

  final String family;
  final bool italic;
}

/// The background plates (spec §8), decoded at the frame's size.
enum FsPlate {
  p01,
  p02,
  p03Pair('p03_pair'),
  p03Single('p03_single'),
  p04,
  p04Clean('p04_clean'),
  p05Clean('p05_clean'),
  p05Trail('p05_trail'),
  p06,
  p08x3('p08_3'),
  p08x4('p08_4'),
  p08x5('p08_5'),
  p08Bare('p08_bare'),
  p09,
  p09Frost('p09_frost'),
  p10;

  const FsPlate([this._file]);

  final String? _file;

  String get asset => 'assets/film/first_snow/${_file ?? name}.webp';
}

/// The pre-rendered textures (spec §8 "Procedural textures").
enum FsTexture {
  dot('dot_sprite'),
  flake('flake_sprite'),
  frostBorder('frost_border'),
  frostFull('frost_full'),
  // v2 motion (#544): tone-aware snow, gust streaks, breath.
  flakeDot('v2_flake_dot'),
  flakeShade('v2_flake_shade'),
  gustStreak('v2_gust_streak'),
  gustStreakShade('v2_gust_streak_shade'),
  breathFog('v2_breath_fog');

  const FsTexture(this._file);

  final String _file;

  String get asset => 'assets/film/first_snow/$_file.png';
}

/// Where the plates' own photos, prints and paths are (`slots.json`), as
/// fractions of the frame.
abstract final class FsSlots {
  /// The footprint trail's path on `p05_trail`, bottom-left to the balloon.
  static const trail = <FsPoint>[
    (x: 0.00648, y: 1.01052),
    (x: 0.05861, y: 0.94094),
    (x: 0.11722, y: 0.86036),
    (x: 0.17574, y: 0.77245),
    (x: 0.22787, y: 0.69922),
    (x: 0.27991, y: 0.62599),
    (x: 0.32556, y: 0.56005),
    (x: 0.37111, y: 0.50880),
    (x: 0.41667, y: 0.46484),
    (x: 0.48176, y: 0.41724),
    (x: 0.54685, y: 0.38062),
    (x: 0.61194, y: 0.34766),
    (x: 0.67704, y: 0.31984),
  ];

  /// The hole in `p02` (the hero's photo).
  static const hero = <FsPoint>[
    (x: 0.24222, y: 0.31688),
    (x: 0.75907, y: 0.31688),
    (x: 0.75907, y: 0.68240),
    (x: 0.24222, y: 0.68240),
  ];

  /// The two prints' holes in `p03_pair`.
  static const pair = <List<FsPoint>>[
    [
      (x: 0.08074, y: 0.28026),
      (x: 0.48306, y: 0.28026),
      (x: 0.48306, y: 0.70359),
      (x: 0.08074, y: 0.70359),
    ],
    [
      (x: 0.51306, y: 0.27734),
      (x: 0.92843, y: 0.27734),
      (x: 0.92843, y: 0.70729),
      (x: 0.51306, y: 0.70729),
    ],
  ];

  /// The pair's paper label strips.
  static const pairStrips = <List<FsPoint>>[
    [
      (x: 0.08074, y: 0.73073),
      (x: 0.48176, y: 0.73073),
      (x: 0.48176, y: 0.75854),
      (x: 0.08074, y: 0.75854),
    ],
    [
      (x: 0.51824, y: 0.73073),
      (x: 0.92056, y: 0.73073),
      (x: 0.92056, y: 0.75854),
      (x: 0.51824, y: 0.75854),
    ],
  ];

  /// The five polaroid holes in `p08_5`, left to right.
  static const icicle = <List<FsPoint>>[
    [
      (x: 0.00000, y: 0.42677),
      (x: 0.15889, y: 0.43776),
      (x: 0.14324, y: 0.59083),
      (x: 0.00000, y: 0.58203),
    ],
    [
      (x: 0.17315, y: 0.45604),
      (x: 0.39065, y: 0.46776),
      (x: 0.38148, y: 0.60984),
      (x: 0.16407, y: 0.60109),
    ],
    [
      (x: 0.41796, y: 0.47219),
      (x: 0.62241, y: 0.47219),
      (x: 0.62500, y: 0.61281),
      (x: 0.41926, y: 0.61281),
    ],
    [
      (x: 0.64454, y: 0.46339),
      (x: 0.85417, y: 0.45604),
      (x: 0.86194, y: 0.60401),
      (x: 0.66407, y: 0.60693),
    ],
    [
      (x: 0.86463, y: 0.43552),
      (x: 1.00000, y: 0.42969),
      (x: 1.00000, y: 0.58203),
      (x: 0.88407, y: 0.58792),
    ],
  ];

  /// The five frames of `p01`'s film strip, top to bottom.
  static const strip = <List<FsPoint>>[
    [
      (x: 0.62056, y: 0.03302),
      (x: 0.91731, y: 0.07776),
      (x: 0.83778, y: 0.24474),
      (x: 0.54102, y: 0.20000),
    ],
    [
      (x: 0.51991, y: 0.21755),
      (x: 0.81676, y: 0.26224),
      (x: 0.73722, y: 0.42922),
      (x: 0.44037, y: 0.38448),
    ],
    [
      (x: 0.41935, y: 0.40203),
      (x: 0.71620, y: 0.44677),
      (x: 0.63667, y: 0.61370),
      (x: 0.33981, y: 0.56901),
    ],
    [
      (x: 0.31880, y: 0.58651),
      (x: 0.61556, y: 0.63125),
      (x: 0.53602, y: 0.79823),
      (x: 0.23926, y: 0.75349),
    ],
    [
      (x: 0.21815, y: 0.77104),
      (x: 0.51500, y: 0.81578),
      (x: 0.43546, y: 0.98271),
      (x: 0.13861, y: 0.93797),
    ],
  ];

  /// `p09`'s six wiped patches: centre, radii (fractions of the width), tilt
  /// in degrees.
  static const window = <FsEllipse>[
    (x: 0.27995, y: 0.23193, rx: 0.16667, ry: 0.14062, deg: -6),
    (x: 0.72917, y: 0.23413, rx: 0.16667, ry: 0.14062, deg: 6),
    (x: 0.28646, y: 0.49268, rx: 0.16667, ry: 0.15365, deg: -4),
    (x: 0.72917, y: 0.49121, rx: 0.17969, ry: 0.15365, deg: -6),
    (x: 0.27344, y: 0.76367, rx: 0.16667, ry: 0.15885, deg: 0),
    (x: 0.72917, y: 0.76880, rx: 0.17318, ry: 0.15625, deg: 4),
  ];

  /// Scattered prints' centres and tilts for 4, 5 and 6 prints (`SCAT`).
  static const scattered = <int, List<FsTilted>>{
    4: [
      (x: 0.27778, y: 0.29167, rot: -0.06),
      (x: 0.71296, y: 0.31250, rot: 0.05),
      (x: 0.28704, y: 0.58854, rot: 0.04),
      (x: 0.71296, y: 0.60417, rot: -0.05),
    ],
    5: [
      (x: 0.26852, y: 0.24479, rot: -0.06),
      (x: 0.71296, y: 0.27083, rot: 0.05),
      (x: 0.27778, y: 0.51562, rot: 0.04),
      (x: 0.72222, y: 0.53646, rot: -0.04),
      (x: 0.49074, y: 0.78125, rot: 0.03),
    ],
    6: [
      (x: 0.27778, y: 0.21875, rot: -0.06),
      (x: 0.71759, y: 0.23438, rot: 0.05),
      (x: 0.26852, y: 0.46875, rot: 0.04),
      (x: 0.72222, y: 0.48438, rot: -0.04),
      (x: 0.27778, y: 0.71875, rot: -0.03),
      (x: 0.72222, y: 0.72917, rot: 0.05),
    ],
  };

  /// The warm evening's prints on `p10`: centre, tilt, width (of the
  /// frame's) (`WARM_SLOTS`).
  static const warm = <FsTiltedPrint>[
    (x: 0.26389, y: 0.27500, rot: -0.277, w: 0.37963),
    (x: 0.64815, y: 0.15937, rot: 0.17, w: 0.27778),
    (x: 0.69630, y: 0.37708, rot: 0.165, w: 0.35185),
    (x: 0.30833, y: 0.53854, rot: -0.37, w: 0.30556),
  ];

  /// The 11 real icicle tips on `p08_*`, where drops fall from.
  static const tips = <FsPoint>[
    (x: 0.03906, y: 0.17188),
    (x: 0.10156, y: 0.15356),
    (x: 0.21224, y: 0.41357),
    (x: 0.30990, y: 0.25977),
    (x: 0.38802, y: 0.18799),
    (x: 0.46484, y: 0.24365),
    (x: 0.55339, y: 0.14624),
    (x: 0.62760, y: 0.15356),
    (x: 0.72396, y: 0.31982),
    (x: 0.85026, y: 0.41211),
    (x: 0.91797, y: 0.13525),
  ];

  /// The finale's stray prints (N mod 6 of them), drifting in front.
  static const strays = <FsTilted>[
    (x: 0.13889, y: 0.18750, rot: -0.3),
    (x: 0.86111, y: 0.17188, rot: 0.25),
    (x: 0.09259, y: 0.79167, rot: 0.3),
    (x: 0.88889, y: 0.85417, rot: -0.2),
    (x: 0.86111, y: 0.58854, rot: 0.15),
  ];
}
