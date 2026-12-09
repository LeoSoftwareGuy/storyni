import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_haptics.dart';
import '../widgets/create/sky_stations.dart';
import 'journey_balloon_layer.dart';
import 'journey_timeline.dart';
import 'whoosh_player.dart';

/// Where the create-memory journey is, from Home's point of view.
enum JourneyPhase { idle, takeoff, journey, cancel, finish }

/// The two one-time sequences around the create-memory journey: the
/// **take-off** (Home balloon button → step 1) and the **finish** (step 5
/// → Home, the balloon flying back into the button). Create-memory spec § 5.
///
/// It lives above both Home and the journey screen: Home's shell attaches
/// it (it owns the tickers and the balloon button's position); the journey
/// screen, the nav button, Home's sink and the new card's landing all read
/// its animations. With nothing attached — a bare journey page in a test —
/// every animation reads "settled" and the journey behaves as it did before
/// the choreography.
class JourneyChoreography {
  JourneyChoreography({required this.whoosh});

  final WhooshPlayer whoosh;

  BuildContext? Function()? _context;
  Rect Function()? _measureButton;
  Set<String> Function()? _homeTripIds;
  VoidCallback? _onToast;
  Future<void> Function()? _onFinished;
  AnimationController? _takeoff;
  AnimationController? _finish;
  OverlayEntry? _entry;
  final _changes = ValueNotifier<int>(0);

  void _notify() => _changes.value++;

  var phase = JourneyPhase.idle;
  var curves = const JourneyCurves(reduced: false);

  /// The balloon button's layout rectangle and the screen's width, taken
  /// when a sequence starts (Home may be sunk by then, so not re-measured).
  var buttonRect = Rect.zero;
  var screenWidth = SkyMetrics.designWidth;

  Set<String>? _existingTripIds;
  var _cancelSinkFrom = 0.0;
  var _cancelButtonFrom = 1.0;
  Completer<void>? _pageGone;
  var _toastShown = false;
  var _liftOffTapped = true;

  bool get isAttached => _takeoff != null;

  /// Rebuilds whatever reads the choreography on every frame of a sequence
  /// and on every phase change.
  Listenable get listenable =>
      isAttached ? Listenable.merge([_changes, _takeoff, _finish]) : _changes;

  /// 0 → 1 across the take-off; 1 whenever there is none.
  double get takeoffValue =>
      phase == JourneyPhase.takeoff ? _takeoff!.value : 1;

  /// 0 → 1 across the finish; 0 before it starts.
  double get finishValue => phase == JourneyPhase.finish ? _finish!.value : 0;

  /// Takes the sequences over a [vsync], with the callbacks only Home can
  /// give: its [context], where to measure the balloon button, the "memory
  /// created" toast, and what to do once the finish is over.
  void attach({
    required TickerProvider vsync,
    required BuildContext? Function() context,
    required Rect Function() measureButton,
    required Set<String> Function() existingTripIds,
    required VoidCallback onToast,
    required Future<void> Function() onFinished,
  }) {
    _context = context;
    _measureButton = measureButton;
    _homeTripIds = existingTripIds;
    _onToast = onToast;
    _onFinished = onFinished;
    _takeoff = AnimationController(vsync: vsync)
      ..addListener(_onTakeoffTick)
      ..addStatusListener(_onTakeoffStatus);
    _finish = AnimationController(vsync: vsync)
      ..addListener(_onFinishTick)
      ..addStatusListener(_onFinishStatus);
  }

  void detach() {
    _removeEntry();
    _takeoff?.dispose();
    _finish?.dispose();
    _takeoff = _finish = null;
    phase = JourneyPhase.idle;
  }

  // --- Take-off ------------------------------------------------------------

  /// Starts the take-off. The caller pushes the journey screen at once.
  void startTakeoff({required bool reduced}) {
    final context = _context?.call();
    if (!isAttached || context == null || !context.mounted) return;
    curves = JourneyCurves(reduced: reduced);
    _measure(context);
    _finish!.value = 0;
    _takeoff!
      ..duration = curves.takeoffDuration
      ..value = 0;
    phase = JourneyPhase.takeoff;
    _existingTripIds = null;
    if (!reduced) {
      _insertEntry(context);
      AppHaptics.light();
      _liftOffTapped = false;
    }
    unawaited(whoosh.play());
    _notify();
    unawaited(_takeoff!.forward(from: 0));
  }

  /// The second light tap, as the balloon lifts off.
  void _onTakeoffTick() {
    if (!_liftOffTapped && _takeoff!.value >= .15) {
      _liftOffTapped = true;
      AppHaptics.light();
    }
  }

  void _onTakeoffStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (phase == JourneyPhase.takeoff) {
      phase = JourneyPhase.journey;
      _removeEntry();
      _notify();
    } else if (phase == JourneyPhase.cancel) {
      phase = JourneyPhase.idle;
      _notify();
    }
  }

  // --- Cancel --------------------------------------------------------------

  /// The journey screen is leaving without a memory (✕, a back swipe, the
  /// system back): Home rises from wherever it has sunk to and the button's
  /// balloon comes back. A no-op during the finish, which brings Home back
  /// itself, and when nothing is playing.
  void cancelJourney() {
    if (!isAttached) return;
    if (phase != JourneyPhase.takeoff && phase != JourneyPhase.journey) {
      return;
    }
    _removeEntry();
    _cancelSinkFrom = homeSink;
    _cancelButtonFrom = buttonOpacity;
    _existingTripIds = null;
    if (curves.reduced) {
      phase = JourneyPhase.idle;
      _notify();
      return;
    }
    // The take-off's controller is free now; it times the return.
    phase = JourneyPhase.cancel;
    _takeoff!
      ..duration = JourneyTimeline.cancelDuration
      ..value = 0;
    _notify();
    unawaited(_takeoff!.forward(from: 0));
  }

  double get _cancelValue =>
      JourneyTimeline.cancelRise.transform(_takeoff!.value);

  // --- Finish --------------------------------------------------------------

  /// Marks that a memory is about to be created: any card for a trip Home
  /// doesn't have yet is the new one and waits, hidden, to land.
  void expectLanding() {
    _existingTripIds = _homeTripIds?.call() ?? const {};
    _notify();
  }

  /// The memory was not created after all.
  void cancelLanding() {
    _existingTripIds = null;
    _notify();
  }

  /// Starts the finish. The returned future completes when the journey
  /// screen should leave (at 700 ms); the rest plays on over Home.
  Future<void> startFinish() {
    final context = _context?.call();
    if (!isAttached || context == null || !context.mounted) {
      return Future.value();
    }
    _measure(context);
    _finish!
      ..duration = curves.finishDuration
      ..value = 0;
    phase = JourneyPhase.finish;
    _toastShown = false;
    _pageGone = Completer<void>();
    _insertEntry(context);
    AppHaptics.strong();
    unawaited(whoosh.play());
    _notify();
    unawaited(_finish!.forward(from: 0));
    return _pageGone!.future;
  }

  void _onFinishTick() {
    if (phase != JourneyPhase.finish) return;
    final value = _finish!.value;
    if (!(_pageGone?.isCompleted ?? true) && value >= curves.pageGoneAt) {
      _pageGone!.complete();
    }
    if (!_toastShown && value >= curves.toastAt) {
      _toastShown = true;
      _onToast?.call();
    }
  }

  void _onFinishStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || phase != JourneyPhase.finish) {
      return;
    }
    if (!(_pageGone?.isCompleted ?? true)) _pageGone!.complete();
    if (!_toastShown) {
      _toastShown = true;
      _onToast?.call();
    }
    phase = JourneyPhase.idle;
    _existingTripIds = null;
    _removeEntry();
    _notify();
    final done = _onFinished;
    if (done != null) unawaited(done());
  }

  /// A tap anywhere: jump to the end of whatever is playing, and let the
  /// tap through.
  void skip() {
    switch (phase) {
      case JourneyPhase.takeoff || JourneyPhase.cancel:
        _takeoff!.value = 1;
      case JourneyPhase.finish:
        _finish!.value = 1;
      case JourneyPhase.idle || JourneyPhase.journey:
        break;
    }
  }

  // --- What the screens read -------------------------------------------------

  /// How far Home has sunk back: 0 at rest, 1 under the journey.
  double get homeSink {
    switch (phase) {
      case JourneyPhase.idle:
        return 0;
      case JourneyPhase.takeoff:
        return curves.reduced
            ? 0
            : JourneyTimeline.takeoffSink.transform(_takeoff!.value);
      case JourneyPhase.journey:
        return curves.reduced ? 0 : 1;
      case JourneyPhase.cancel:
        return _cancelSinkFrom * (1 - _cancelValue);
      case JourneyPhase.finish:
        return curves.reduced
            ? 0
            : 1 - JourneyTimeline.finishHomeRise.transform(_finish!.value);
    }
  }

  /// The balloon button's balloon: 22 % while it is away, back to 100 % as
  /// the button catches it.
  double get buttonOpacity => switch (phase) {
    JourneyPhase.idle => 1,
    JourneyPhase.takeoff =>
      1 - .78 * curves.takeoffButtonFade.transform(_takeoff!.value),
    JourneyPhase.journey => .22,
    JourneyPhase.cancel =>
      _cancelButtonFrom + (1 - _cancelButtonFrom) * _cancelValue,
    JourneyPhase.finish =>
      .22 + .78 * curves.finishCatch.transform(_finish!.value),
  };

  /// The button's squish: as the balloon leaves, and as it comes home.
  double get buttonScale {
    if (curves.reduced) return 1;
    return switch (phase) {
      JourneyPhase.takeoff => JourneyTimeline.squishScale(
        JourneyTimeline.takeoffSquish.transform(_takeoff!.value),
      ),
      JourneyPhase.finish => JourneyTimeline.squishScale(
        JourneyTimeline.finishCatchSquish.transform(_finish!.value),
      ),
      _ => 1,
    };
  }

  /// How far the card for [tripId] has landed (0 hidden → 1 landed), or null
  /// if it is not the card waiting to land.
  double? landingProgress(String tripId) {
    final existing = _existingTripIds;
    if (existing == null || existing.contains(tripId)) return null;
    if (phase != JourneyPhase.finish) return 0;
    return curves.finishCardLand.transform(_finish!.value);
  }

  // --- Overlay balloon -------------------------------------------------------

  void _measure(BuildContext context) {
    buttonRect = _measureButton!();
    screenWidth = MediaQuery.sizeOf(context).width;
  }

  void _insertEntry(BuildContext context) {
    _removeEntry();
    final entry = OverlayEntry(
      builder: (_) =>
          IgnorePointer(child: JourneyBalloonLayer(choreography: this)),
    );
    _entry = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
  }

  void _removeEntry() {
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }
}

/// The one choreography, shared by Home's shell, the nav button, the
/// journey screen and Home's cards. Tests override it with a fake player.
final journeyChoreographyProvider = Provider<JourneyChoreography>((ref) {
  final choreography = JourneyChoreography(whoosh: JustAudioWhooshPlayer());
  ref.onDispose(() {
    choreography.detach();
    unawaited(choreography.whoosh.dispose());
  });
  return choreography;
});
