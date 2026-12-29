import 'dart:math' as math;
import 'dart:ui';

/// Where one element of the director animation is at a moment: a box by its
/// centre, a turn, a scale and an opacity.
class DirectorBox {
  const DirectorBox(
    this.center,
    this.size, {
    this.degrees = 0,
    this.scale = 1,
    this.opacity = 1,
  });

  final Offset center;
  final Size size;
  final double degrees;
  final double scale;
  final double opacity;

  DirectorBox at(double opacity, {double? scale}) => DirectorBox(
    center,
    size,
    degrees: degrees,
    scale: scale ?? this.scale,
    opacity: opacity,
  );

  /// Moves [u] of the way to [to], at [opacity].
  DirectorBox toward(DirectorBox to, double u, double opacity) => DirectorBox(
    Offset.lerp(center, to.center, u)!,
    Size.lerp(size, to.size, u)!,
    degrees: lerpDouble(degrees, to.degrees, u)!,
    opacity: opacity,
  );
}

/// The Storyni Director at work on a sample memory (#672,
/// STORYNI-DIRECTOR.md §2; the prototype's `directorPose`): loose photos and
/// a handwritten note gather into a film page, and viewfinder corners frame
/// it. A pure function of [t] seconds and the stage, looping every [loop].
class DirectorPose {
  factory DirectorPose(double seconds, Size stage) {
    final t = seconds % loop;
    final sw = stage.width;
    final sh = stage.height;
    final ph = sh;
    final pw = (ph * 9 / 16).roundToDouble();
    final cx = sw / 2;
    final cy = sh / 2;

    final card = math.min(pw * .62, sw * .27);
    final cardSize = Size(card, card * 1.2);
    final page = DirectorBox(Offset(cx, cy), Size(pw, ph));
    final looseA = DirectorBox(
      Offset(cx - sw * .31, sh * .40),
      cardSize,
      degrees: -9,
    );
    final looseB = DirectorBox(
      Offset(cx + sw * .31, sh * .37),
      cardSize,
      degrees: 8,
    );
    final looseC = DirectorBox(
      Offset(cx, sh * .33),
      cardSize * 1.12,
      degrees: -3,
    );
    final windowC = DirectorBox(
      looseC.center.translate(0, -looseC.size.height * .07),
      Size(looseC.size.width * .88, looseC.size.height * .74),
      degrees: -3,
    );
    final noteSize = Size(
      math.min(sw * .62, pw * 1.5),
      math.max(34, sh * .2),
    );
    final loosePaper = DirectorBox(
      Offset(cx + sw * .03, sh * .80),
      noteSize,
      degrees: 2,
    );
    final looseWords = DirectorBox(
      loosePaper.center,
      Size(noteSize.width * .86, noteSize.height),
      degrees: 2,
    );
    final title = DirectorBox(
      Offset(cx, cy + ph * .30),
      Size(pw * .82, ph * .22),
    );

    final gather = _ease((t - gatherFrom) / (gatherTo - gatherFrom));
    final finish = _smooth(gatherTo, 2.0, t);
    final out = _smooth(4.2, 4.6, t);
    // From here the loose cards fade back in where they started.
    final returning = t >= 4.5;
    final back = _smooth(4.5, loop, t);
    final gathering = t >= gatherFrom;

    DirectorBox gathered(DirectorBox from, DirectorBox to, double opacity) =>
        returning ? from.at(back) : from.toward(to, gather, opacity);

    final aside = 1 - _smooth(.6, 1, gather);
    final wordSize = math.max(9.0, noteSize.height * .26);
    final pageOpacity = finish * (1 - out);

    final viewfinder = _ease((t - 1.7) / .6);
    final gap = lerpDouble(pw * .22, pw * .05, viewfinder)!;
    final arm = math.max(10.0, pw * .14);
    final cornerOpacity = _smooth(1.7, 2.1, t) * (1 - out) * .9;

    return DirectorPose._(
      cardA: gathered(
        looseA,
        DirectorBox(
          Offset(cx - pw * .12, cy - ph * .04),
          cardSize * .6,
          degrees: -4,
        ),
        aside,
      ),
      cardB: gathered(
        looseB,
        DirectorBox(
          Offset(cx + pw * .12, cy - ph * .07),
          cardSize * .6,
          degrees: 4,
        ),
        aside,
      ),
      cardC: looseC.at(gathering ? back : 1),
      heroFrame: looseC.toward(
        page,
        gather,
        gathering ? 1 - _smooth(0, .45, gather) : 0,
      ),
      hero: windowC.toward(page, gather, gathering ? 1 - out : 0),
      heroRadius: lerpDouble(2, pageRadius, gather)!,
      heroZoom: 1 + .05 * _smooth(gatherTo, 4.2, t),
      notePaper: gathered(loosePaper, title, 1 - _smooth(.2, .7, gather)),
      noteWords: gathered(looseWords, title, 1 - _smooth(.35, .75, gather)),
      noteFont: returning ? wordSize : lerpDouble(wordSize, pw * .105, gather)!,
      title: looseWords.toward(
        title,
        gather,
        returning ? 0 : _smooth(.45, .95, gather) * (1 - out),
      ),
      titleFont: lerpDouble(wordSize, pw * .105, gather)!,
      page: page.at(pageOpacity),
      kicker: DirectorBox(
        title.center.translate(0, -title.size.height * .62),
        Size(title.size.width, pw * .07),
        opacity: pageOpacity,
      ),
      kickerFont: pw * .056,
      stamp: DirectorBox(
        Offset(cx + pw * .36, cy - ph * .40),
        Size(pw * .13, pw * .13 * 1.4),
        scale: .6 + .4 * _ease(finish),
        opacity: pageOpacity * .9,
      ),
      corners: [
        for (final (dx, dy) in cornerDirections)
          DirectorBox(
            Offset(
              cx + dx * (pw / 2 + gap - arm / 2),
              cy + dy * (ph / 2 + gap - arm / 2),
            ),
            Size.square(arm),
            opacity: cornerOpacity,
          ),
      ],
    );
  }

  const DirectorPose._({
    required this.cardA,
    required this.cardB,
    required this.cardC,
    required this.heroFrame,
    required this.hero,
    required this.heroRadius,
    required this.heroZoom,
    required this.notePaper,
    required this.noteWords,
    required this.noteFont,
    required this.title,
    required this.titleFont,
    required this.page,
    required this.kicker,
    required this.kickerFont,
    required this.stamp,
    required this.corners,
  });

  /// Seconds.
  static const double loop = 5;
  static const double gatherFrom = .6;
  static const double gatherTo = 1.6;

  /// What Reduce Motion shows: the finished, framed page.
  static const double still = 3;

  static const double pageRadius = 14;

  /// Top-left, top-right, bottom-right, bottom-left.
  static const cornerDirections = [
    (-1.0, -1.0),
    (1.0, -1.0),
    (1.0, 1.0),
    (-1.0, 1.0),
  ];

  /// The two photos tucked behind the hero, and the hero's loose card.
  final DirectorBox cardA;
  final DirectorBox cardB;
  final DirectorBox cardC;

  /// The hero's white card, fading as its photo grows into the page.
  final DirectorBox heroFrame;
  final DirectorBox hero;
  final double heroRadius;
  final double heroZoom;

  final DirectorBox notePaper;

  /// The note's words in ink, and the cream title they become.
  final DirectorBox noteWords;
  final double noteFont;
  final DirectorBox title;
  final double titleFont;

  /// The finished page: its grade and border.
  final DirectorBox page;
  final DirectorBox kicker;
  final double kickerFont;
  final DirectorBox stamp;
  final List<DirectorBox> corners;

  static double _smooth(double from, double to, double x) {
    final u = ((x - from) / (to - from)).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  /// easeInOutCubic.
  static double _ease(double x) {
    final u = x.clamp(0.0, 1.0);
    return u < .5 ? 4 * u * u * u : 1 - math.pow(-2 * u + 2, 3) / 2;
  }
}
