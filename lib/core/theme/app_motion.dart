import 'package:flutter/animation.dart';

/// Named motion tokens from `docs/design/README.md` § Motion. `riseIn`,
/// `awardPop` and `progress` back widgets in this PR (bottom-sheet chrome,
/// star toast, progress/checklist bars); the rest are consts for the
/// screen-restyle issues that use them.
abstract class AppMotion {
  /// Bottom sheets, comparison table appearing, wrap-up hero text (staggered
  /// via [riseInStagger]).
  static const riseInDuration = Duration(milliseconds: 325);
  static const riseInCurve = Cubic(.2, .8, .2, 1);
  static const riseInOffset = 16.0;
  static const riseInStagger = Duration(milliseconds: 150);

  /// Star award toast.
  static const awardPopDuration = Duration(milliseconds: 1650);
  static const awardPopCurve = Curves.easeOut;

  // --- Notification display times (#153) -------------------------------
  // The one rule every snackbar follows (via `showAppSnackbar`); nothing
  // stays on screen until tapped. Calibrated against Android's built-in
  // lengths (1.5s / 2.75s), Material 3's 4–10s snackbar guidance, and how
  // long short confirmations stay up in apps like Instagram and Spotify.
  // The star toast above is its own celebratory 1.65s motion.

  /// Info / confirmation — a glance is enough.
  static const snackbarInfoDuration = Duration(seconds: 3);

  /// Errors — slightly longer, they need reading.
  static const snackbarErrorDuration = Duration(seconds: 4);

  /// Anything with an action button (Upgrade, Retry) — time to reach it.
  /// Still auto-dismisses, except under a screen reader (see
  /// `showAppSnackbar`).
  static const snackbarActionDuration = Duration(seconds: 5);

  /// Wrap-up stat bars.
  static const barFillDuration = Duration(milliseconds: 1600);
  static const barFillCurve = Curves.easeOut;

  /// Checklist / expense bars when values change.
  static const progressDuration = Duration(milliseconds: 425);
  static const progressCurve = Cubic(.2, .8, .2, 1);

  /// Wrap-up photo beats, hero.
  static const kenBurnsDuration = Duration(seconds: 17);
  static const kenBurnsCurve = Curves.easeOut;

  /// Wrap-up map route.
  static const drawRouteDuration = Duration(milliseconds: 4500);
  static const drawRouteCurve = Curves.easeOut;

  /// Star specks on Landing / wrap-up map.
  static const twinkleMinDuration = Duration(milliseconds: 2600);
  static const twinkleMaxDuration = Duration(milliseconds: 4200);
  static const twinkleCurve = Curves.easeInOut;

  /// Polaroids, empty-state ✦.
  static const floatYMinDuration = Duration(seconds: 5);
  static const floatYMaxDuration = Duration(seconds: 7);
  static const floatYCurve = Curves.easeInOut;

  /// Landing hero polaroids (#195): float + sway around each photo's resting
  /// tilt. Two durations so the pair never moves in lockstep.
  static const polaroidDriftDuration = Duration(milliseconds: 6000);
  static const polaroidDriftSlowDuration = Duration(milliseconds: 7400);
  static const polaroidDriftFloat = 7.0;
  static const polaroidDriftSwayDegrees = 2.0;

  /// Landing CTA; paywall's "Start 7-day free trial" (the only glowing
  /// element on that screen).
  static const pulseGlowDuration = Duration(milliseconds: 3600);
  static const pulseGlowCurve = Curves.easeInOut;

  // --- Journal note page-turn (docs/design/JOURNAL_NOTE_PAGETURN_SPEC.md
  // §3, #205) -----------------------------------------------------------

  /// Backdrop fade-in when the note page is pushed.
  static const noteBackdropFadeDuration = Duration(milliseconds: 250);

  /// Wait after the push before the turn starts, so the closed page paints
  /// its first frame.
  static const pageTurnStartDelay = Duration(milliseconds: 60);

  /// Whole open timeline (hold + sweep): 120ms hold, then the 1050ms
  /// sweep. With [pageTurnStartDelay] the page is writable at ~1.23s.
  static const pageTurnOpenDuration = Duration(milliseconds: 1170);
  static const pageTurnOpenHold = Duration(milliseconds: 120);
  static const pageTurnOpenSweep = Duration(milliseconds: 1050);

  /// Writing-page shade lifts (1 → 0) and the turning page's front darkens
  /// (0 → 1) during the open sweep.
  static const pageTurnWritingShadeFade = Duration(milliseconds: 950);
  static const pageTurnFrontShadeFade = Duration(milliseconds: 900);

  /// Close: 850ms sweep back, no hold; the route pops at 880ms.
  static const pageTurnCloseDuration = Duration(milliseconds: 880);
  static const pageTurnCloseSweep = Duration(milliseconds: 850);

  /// Slow lift, fast sweep, soft land.
  static const pageTurnCurve = Cubic(.55, .06, .24, 1);

  /// Reduced motion: crossfade instead of the turn.
  static const pageTurnReducedMotionFade = Duration(milliseconds: 200);

  /// Note-page mic while listening: the ring pulses outward (0 → 13px).
  static const micPulseDuration = Duration(milliseconds: 1400);
  static const micPulseSpread = 13.0;

  /// Waveform fallback when the mic reports no usable level: each bar
  /// loops .3 ↔ 1, staggered.
  static const waveformLoopDuration = Duration(milliseconds: 900);

  // Journal timeline notes (#407, docs/design/journal-notes/ §7).
  /// A saved note's slot opens this long after the page scrolls to it...
  static const noteSlotOpenDelay = Duration(milliseconds: 420);
  static const noteSlotOpenDuration = Duration(milliseconds: 340);

  /// ...and the card drops in this long after the slot starts opening.
  static const noteDropDelay = Duration(milliseconds: 120);
  static const noteDropDuration = Duration(milliseconds: 700);
  static const noteDropOffset = 18.0;
  static const noteDropScale = .96;

  /// One orange ring around a saved note, after it lands.
  static const noteGlowDelay = Duration(milliseconds: 800);
  static const noteGlowDuration = Duration(milliseconds: 1400);
  static const noteGlowSpread = 14.0;

  /// How long a saved note keeps its primary border and JUST NOW.
  static const noteFreshFor = Duration(seconds: 3);

  /// Scrolling to a saved note: its slot ends up this far from the top.
  static const noteScrollDuration = Duration(milliseconds: 350);
  static const noteScrollTarget = 250.0;

  /// A deleted note fades while its height folds away.
  static const noteDeleteFadeDuration = Duration(milliseconds: 250);
  static const noteDeleteFoldDuration = Duration(milliseconds: 340);

  /// Under reduced motion every note motion is this crossfade.
  static const noteReducedMotionFade = Duration(milliseconds: 200);

  static const noteCurve = Cubic(.2, .8, .2, 1);

  /// The film's controls fade out this long after they appear (#479), so
  /// they never sit over the film — on a 9:16 phone (iPhone SE) there is no
  /// spare band for them. A tap brings them back.
  static const filmHudHideDelay = Duration(seconds: 3);

  /// The film controls' fade in and out (#479).
  static const filmHudFade = Duration(milliseconds: 250);

  /// A glass control's press and release (#663).
  static const glassPressDuration = Duration(milliseconds: 120);
  static const glassPressScale = .94;
  static const glassItemPressScale = .95;
  static const glassFilmPressScale = .96;
  static const glassWidePressScale = .97;

  /// The note card's border as typing starts and ends (#663).
  static const noteCardFocusDuration = Duration(milliseconds: 150);

  /// The Journal's bar widening as its Film label changes.
  static const glassBarDuration = Duration(milliseconds: 200);

  /// The pinned top bar's scroll fade (#663).
  static const glassFadeDuration = Duration(milliseconds: 200);
}
