import 'dart:ui';

import '../../../domain/entities/wrap_up_field_notes.dart';

/// Field Notes' design space (#494, FIELD_NOTES_SPEC.md): one 1080 × 1920
/// frame; the canvas scales it to the screen.
abstract final class FnFrame {
  static const double width = 1080;
  static const double height = 1920;
}

/// The engine's ink and paper tokens (`C`, spec §2).
abstract final class FnColors {
  /// Graphite / pencil.
  static const ink = Color(0xFF2A2723);

  /// Fountain-pen ink.
  static const inkBlue = Color(0xFF1F3247);

  /// Rust ink stamp.
  static const stamp = Color(0xFF93392A);
  static const stampGreen = Color(0xFF3F5A3A);
  static const kraft = Color(0xFFC7A57A);

  /// rgba(222,205,170,0.82)
  static const tape = Color.fromRGBO(222, 205, 170, 0.82);
  static const paper = Color(0xFFF3EAD9);
  static const paperShade = Color(0xFFE4D7BF);
  static const print = Color(0xFFFBFAF6);
  static const film = Color(0xFF1D1A17);
  static const filmText = Color(0xFFEFE6D2);
  static const pin = Color(0xFFB8913F);

  /// The frame behind everything (`#151311`).
  static const base = Color(0xFF151311);

  /// The fades to black (`rgba(14,12,10,…)`).
  static const black = Color(0xFF0E0C0A);
}

/// A time-of-day grade (`TOD`): a tint over the background only.
class FnGrade {
  const FnGrade(this.tint, this.blend, this.alpha, this.sky);

  final Color tint;
  final BlendMode blend;
  final double alpha;

  /// The placeholder photos' sky, top to bottom.
  final List<Color> sky;
}

abstract final class FnGrades {
  static const _soft = BlendMode.softLight;

  static const byTod = <WrapUpFnTod, FnGrade>{
    WrapUpFnTod.dawn: FnGrade(Color(0xFF8FA8C4), _soft, 0.38, [
      Color(0xFF5D7593),
      Color(0xFFB9C6D4),
      Color(0xFFEFD9C0),
    ]),
    WrapUpFnTod.morning: FnGrade(Color(0xFFE9DCC0), _soft, 0.12, [
      Color(0xFF9FC0DC),
      Color(0xFFD7E3EA),
      Color(0xFFF3EAD6),
    ]),
    WrapUpFnTod.noon: FnGrade(Color(0xFFFFF3D6), _soft, 0.10, [
      Color(0xFF7FA9D1),
      Color(0xFFBCD4E6),
      Color(0xFFEEF0E6),
    ]),
    WrapUpFnTod.golden: FnGrade(Color(0xFFE3A456), _soft, 0.34, [
      Color(0xFFD98D4C),
      Color(0xFFF0C27F),
      Color(0xFFF8E2B8),
    ]),
    WrapUpFnTod.fire: FnGrade(Color(0xFFCF6A33), _soft, 0.40, [
      Color(0xFF3A3550),
      Color(0xFFB0604A),
      Color(0xFFEFA86A),
    ]),
    WrapUpFnTod.night: FnGrade(Color(0xFF1A2542), BlendMode.multiply, 0.52, [
      Color(0xFF0D1426),
      Color(0xFF1F2D4D),
      Color(0xFF3D4A6A),
    ]),
  };

  /// The engine's `todOf(hour)`.
  static WrapUpFnTod todOf(double hour) {
    if (hour < 7) return WrapUpFnTod.dawn;
    if (hour < 11) return WrapUpFnTod.morning;
    if (hour < 16) return WrapUpFnTod.noon;
    if (hour < 19) return WrapUpFnTod.golden;
    if (hour < 21.5) return WrapUpFnTod.fire;
    return WrapUpFnTod.night;
  }
}

/// The design's faces (spec §3), bundled; every one renders Latin and
/// Cyrillic.
enum FnFont {
  /// Caveat 500: captions and lines.
  hand('FNHand'),

  /// Caveat 700: names and titles.
  handBold('FNHandBold'),

  /// Neucha: place names, film-strip captions, signatures.
  pencil('FNPencil'),

  /// IBM Plex Mono 500: dates, times, counts.
  label('FNLabel'),

  /// Oswald 600: stamps.
  stamp('FNStamp');

  const FnFont(this.family);

  final String family;
}

/// The backgrounds' seasons: `green` today; `sun` and `frost` later, with
/// the same file names and their own fraction tables.
enum FnSeason { green }

/// One background (`BG`): its file, its pixel size and the places things
/// are attached to, as fractions of the image.
class FnBackground {
  const FnBackground(
    this.file,
    this.w,
    this.h, {
    this.slot,
    this.print,
    this.pin,
    this.sky,
    this.upper,
    this.lower,
    this.fern,
    this.band,
    this.area,
    this.twine,
    this.paper,
    this.shore,
  });

  final String file;
  final double w;
  final double h;

  /// [left, top, right, bottom] fractions.
  final List<double>? slot;
  final List<double>? print;
  final List<double>? sky;
  final List<double>? upper;
  final List<double>? lower;
  final List<double>? area;
  final List<double>? paper;

  /// [x, y] fractions.
  final List<double>? pin;
  final List<double>? fern;
  final double? band;
  final double? shore;

  /// The clothesline's twine, in image pixels.
  final List<List<double>>? twine;
}

/// The background each scene draws on.
enum FnBg {
  trailhead,
  plan,
  trail,
  hero,
  blanket,
  clothes,
  notes,
  paper,
  routemap,
  campmorning,
  campfire,
  lake,
  mosaic,
  closing,
}

/// The `BG` table, keyed by scene and season: a new season adds its own
/// table and folder, no code changes.
abstract final class FnBackgrounds {
  static const tables = <FnSeason, Map<FnBg, FnBackground>>{
    FnSeason.green: _green,
  };

  static String asset(FnSeason season, FnBg bg) =>
      'assets/film/field_notes/${season.name}/${tables[season]![bg]!.file}';

  static const _green = <FnBg, FnBackground>{
    FnBg.trailhead: FnBackground(
      '01_trailhead.jpg',
      1536,
      2752,
      slot: [0.385, 0.578, 0.614, 0.711],
      print: [0.368, 0.566, 0.630, 0.749],
      pin: [771 / 1536, 1577 / 2752],
      sky: [0.06, 0.04, 0.94, 0.36],
    ),
    FnBg.plan: FnBackground(
      '02_plan.jpg',
      1536,
      2752,
      upper: [0.130, 0.160, 0.882, 0.496],
      lower: [0.130, 0.505, 0.882, 0.836],
      fern: [1000 / 1536, 2080 / 2752],
    ),
    FnBg.trail: FnBackground('03_setting_off.jpg', 1536, 2752, band: 0.46),
    FnBg.hero: FnBackground('04_hero_lightleak.jpg', 1536, 2752),
    FnBg.blanket: FnBackground(
      '05_picnic_blanket.jpg',
      1536,
      2752,
      area: [0.12, 0.13, 0.90, 0.80],
    ),
    FnBg.clothes: FnBackground(
      '06_clothesline_pano.jpg',
      2752,
      1536,
      twine: [
        [283, 726],
        [512, 807],
        [1024, 923],
        [1330, 950],
        [1536, 945],
        [2048, 870],
        [2304, 796],
        [2490, 728],
      ],
    ),
    FnBg.notes: FnBackground(
      '07_field_notes.jpg',
      1536,
      2752,
      slot: [0.350, 0.188, 0.651, 0.362],
      print: [0.329, 0.175, 0.674, 0.410],
      area: [0.111, 0.505, 0.905, 0.952],
    ),
    FnBg.paper: FnBackground('08_film_roll_paper.jpg', 1536, 2752),
    FnBg.routemap: FnBackground(
      '13_route_map.jpg',
      1536,
      2752,
      paper: [88 / 1536, 462 / 2752, 1455 / 1536, 2375 / 2752],
      area: [130 / 1536, 505 / 2752, 1410 / 1536, 2330 / 2752],
    ),
    FnBg.campmorning: FnBackground(
      '14_camp_morning.jpg',
      1536,
      2752,
      sky: [0.0, 0.0, 1.0, 0.46],
    ),
    FnBg.campfire: FnBackground(
      '09_campfire.jpg',
      1536,
      2752,
      sky: [0.16, 0.05, 0.84, 0.42],
    ),
    FnBg.lake: FnBackground('10_lake.jpg', 1536, 2752, shore: 0.47),
    FnBg.mosaic: FnBackground('11_mosaic_mountains.jpg', 1536, 2752),
    FnBg.closing: FnBackground(
      '12_closing.jpg',
      1536,
      2752,
      slot: [0.372, 0.618, 0.632, 0.773],
      print: [0.354, 0.605, 0.650, 0.814],
      pin: [773 / 1536, 1685 / 2752],
      sky: [0.0, 0.0, 1.0, 0.45],
    ),
  };
}

/// The engine's `coverOf`: [bg] cover-fitted into the frame.
class FnCover {
  factory FnCover(FnBackground bg) {
    final s = [
      FnFrame.width / bg.w,
      FnFrame.height / bg.h,
    ].reduce((a, b) => a > b ? a : b);
    final dw = bg.w * s;
    final dh = bg.h * s;
    return FnCover._(
      s,
      dw,
      dh,
      (FnFrame.width - dw) / 2,
      (FnFrame.height - dh) / 2,
    );
  }

  const FnCover._(this.s, this.dw, this.dh, this.ox, this.oy);

  final double s;
  final double dw;
  final double dh;
  final double ox;
  final double oy;

  Rect get rect => Rect.fromLTWH(ox, oy, dw, dh);

  /// The engine's `P`: a fraction of the image in frame pixels.
  Offset at(double fx, double fy) => Offset(ox + fx * dw, oy + fy * dh);

  /// The engine's `R`: a fraction rectangle in frame pixels.
  Rect rectOf(List<double> r) =>
      Rect.fromPoints(at(r[0], r[1]), at(r[2], r[3]));
}
