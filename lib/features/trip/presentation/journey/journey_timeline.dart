import 'package:flutter/animation.dart';

/// The take-off and finish timelines of the create-memory journey
/// (create-memory spec § 5), as [Interval]s of one controller each.
///
/// Under reduce motion both collapse to short crossfades; see
/// [JourneyTimeline.reducedTakeoff] and [JourneyTimeline.reducedFinish].
abstract final class JourneyTimeline {
  static const rise = Cubic(.2, .8, .2, 1);
  static const fallAway = Cubic(.5, 0, .75, 0);

  // --- Take-off: 1000 ms ------------------------------------------------
  static const takeoffDuration = Duration(milliseconds: 1000);
  static const reducedTakeoff = Duration(milliseconds: 200);

  /// The Home balloon button squishes 1 → .88 → 1.
  static const takeoffSquish = Interval(0, .3);

  /// The button's balloon fades to 22 % as the colour balloon fades in.
  static const takeoffButtonFade = Interval(0, .3, curve: Curves.easeOut);
  static const takeoffBalloonIn = Interval(0, .15);

  /// X and Y of the flight take separate curves, so it goes up first, then
  /// left.
  static const takeoffFlightX = Interval(.15, .9, curve: Cubic(.5, 0, .3, 1));
  static const takeoffFlightY = Interval(
    .15,
    .9,
    curve: Cubic(.12, .75, .3, 1),
  );

  /// Comes towards you, then settles into the band.
  static const takeoffScaleUp = Interval(.15, .525);
  static const takeoffScaleDown = Interval(.525, .9);

  /// Home dims and sinks back.
  static const takeoffSink = Interval(.15, .6, curve: rise);
  static const takeoffSkyUnroll = Interval(.55, .9, curve: rise);
  static const takeoffBackground = Interval(.6, .85);
  static const takeoffContent = Interval(.7, 1, curve: rise);

  /// The footer follows 60 ms later.
  static const takeoffFooter = Interval(.76, 1, curve: rise);

  // --- Cancel: 350 ms ----------------------------------------------------
  /// Leaving the journey without creating (✕, back): Home rises from its
  /// sink and the button's balloon comes back, alongside the page's pop.
  static const cancelDuration = Duration(milliseconds: 350);
  static const cancelRise = Curves.easeOutCubic;

  // --- Finish: 2320 ms ---------------------------------------------------
  static const finishDuration = Duration(milliseconds: 2320);
  static const reducedFinish = Duration(milliseconds: 400);

  static double _f(int ms) => ms / 2320;

  static final finishSwell = Interval(0, _f(250), curve: Curves.easeOut);
  static final finishClimbX = Interval(
    _f(250),
    _f(1000),
    curve: const Cubic(.45, 0, .6, .4),
  );
  static final finishClimbY = Interval(
    _f(250),
    _f(1000),
    curve: const Cubic(.45, 0, .7, .4),
  );
  static final finishContentFall = Interval(
    _f(100),
    _f(480),
    curve: fallAway,
  );
  static final finishBackgroundFade = Interval(
    _f(300),
    _f(600),
    curve: fallAway,
  );
  static final finishSkyFade = Interval(_f(380), _f(660), curve: fallAway);

  /// The journey screen leaves at 700 ms.
  static final finishPageGone = _f(700);
  static final finishHomeRise = Interval(_f(550), _f(1000), curve: rise);
  static final finishCardLand = Interval(_f(800), _f(1180), curve: rise);
  static final finishReturnX = Interval(
    _f(1050),
    _f(2150),
    curve: const Cubic(.35, .1, .25, 1),
  );
  static final finishReturnY = Interval(
    _f(1050),
    _f(2150),
    curve: const Cubic(.3, .15, .25, 1),
  );
  static final finishReturnWindow = Interval(_f(1050), _f(2150));
  static final finishCatch = Interval(
    _f(2100),
    _f(2300),
    curve: Curves.easeOut,
  );

  /// The squish runs on to the end of the finish (a little under 300 ms).
  static final finishCatchSquish = Interval(_f(2100), 1);
  static final finishToast = _f(1500);

  /// How a squish curve value `t` (0 → 1) scales: 1 → .88 → 1.
  static double squishScale(double t) => 1 - .12 * (1 - (2 * t - 1).abs());
}

/// The curves a journey uses: the full timelines, or — under reduce motion —
/// short crossfades with no flight, sink or return (spec § 6).
class JourneyCurves {
  const JourneyCurves({required this.reduced});

  final bool reduced;

  Duration get takeoffDuration => reduced
      ? JourneyTimeline.reducedTakeoff
      : JourneyTimeline.takeoffDuration;
  Duration get finishDuration =>
      reduced ? JourneyTimeline.reducedFinish : JourneyTimeline.finishDuration;

  static const _all = Interval(0, 1);
  static const _firstHalf = Interval(0, .5);
  static const _secondHalf = Interval(.5, 1);

  // --- Take-off ----------------------------------------------------------
  Interval get takeoffButtonFade =>
      reduced ? _all : JourneyTimeline.takeoffButtonFade;
  Interval get takeoffSkyUnroll =>
      reduced ? _all : JourneyTimeline.takeoffSkyUnroll;
  Interval get takeoffBackground =>
      reduced ? _all : JourneyTimeline.takeoffBackground;
  Interval get takeoffContent =>
      reduced ? _all : JourneyTimeline.takeoffContent;
  Interval get takeoffFooter => reduced ? _all : JourneyTimeline.takeoffFooter;

  // --- Finish --------------------------------------------------------------
  Interval get finishContentFall =>
      reduced ? _firstHalf : JourneyTimeline.finishContentFall;
  Interval get finishBackgroundFade =>
      reduced ? _firstHalf : JourneyTimeline.finishBackgroundFade;
  Interval get finishSkyFade =>
      reduced ? _firstHalf : JourneyTimeline.finishSkyFade;
  Interval get finishCardLand =>
      reduced ? _secondHalf : JourneyTimeline.finishCardLand;
  Interval get finishCatch =>
      reduced ? _secondHalf : JourneyTimeline.finishCatch;

  /// When the journey screen can leave, as a fraction of the finish.
  double get pageGoneAt => reduced ? .5 : JourneyTimeline.finishPageGone;

  /// When the "memory created" toast shows.
  double get toastAt => reduced ? .5 : JourneyTimeline.finishToast;
}
