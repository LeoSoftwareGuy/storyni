import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/balloon/balloon_motion.dart';
import 'film_building_scene.dart';

/// Why a film build failed, as the building screen tells it (#618).
enum FilmBuildFailure {
  /// The phone is offline: "Check your connection and try again."
  offline,

  /// Anything else: the headline and Try again alone (Leo, #618).
  other,
}

/// The full-screen balloon while a film is made (#618,
/// `docs/design/balloon-loading/BALLOON-LOADING.md` §2): indeterminate, no
/// percentage. The headline stays; the small line rotates every 4 s, says
/// "Taking a little longer than usual" from 45 s, and "Almost ready" only
/// once [composing] (the server has answered and the phone is preparing the
/// film). When [ready] it lifts off into the film's first frame and calls
/// [onHandoff]; [failure] brings it down with Try again. Close (×) leaves
/// without cancelling the build.
class FilmBuildingScreen extends StatefulWidget {
  const FilmBuildingScreen({
    required this.startedAt,
    required this.onClose,
    required this.onRetry,
    required this.onHandoff,
    this.composing = false,
    this.ready = false,
    this.failure,
    super.key,
  });

  /// When the build started: a reopened screen picks up at this moment.
  final DateTime startedAt;

  final bool composing;

  /// The film's first frame is ready behind the screen.
  final bool ready;

  final FilmBuildFailure? failure;

  final VoidCallback onClose;
  final VoidCallback onRetry;

  /// The lift-off is over: the player takes over and plays.
  final VoidCallback onHandoff;

  /// Never shown for less than this from tapping Film, so it doesn't flash.
  static const minShown = 1.2;

  /// After this the small line stops rotating.
  static const longAfter = 45.0;

  /// The small line's slot.
  static const lineSeconds = 4.0;

  /// The longest lift-off waits for a polaroid to land.
  static const maxPolaroidWait = 1.2;

  /// Reduce Motion's handoff: a crossfade.
  static const reducedHandoff = 0.4;

  /// Tests replace the clock.
  static DateTime Function() now = DateTime.now;

  @override
  State<FilmBuildingScreen> createState() => _FilmBuildingScreenState();
}

class _FilmBuildingScreenState extends State<FilmBuildingScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final ValueNotifier<double> _t;
  late double _openedAt;
  double? _failedAt;
  double? _readyAt;
  double? _liftAt;
  bool _handedOff = false;

  double get _elapsed =>
      FilmBuildingScreen.now().difference(widget.startedAt).inMicroseconds /
      Duration.microsecondsPerSecond;

  @override
  void initState() {
    super.initState();
    _openedAt = math.max(0, _elapsed);
    _t = ValueNotifier(_openedAt);
    _ticker = createTicker((elapsed) {
      _t.value =
          _openedAt + elapsed.inMicroseconds / Duration.microsecondsPerSecond;
      _step();
    });
    unawaited(_ticker.start());
    _sync();
  }

  @override
  void didUpdateWidget(FilmBuildingScreen old) {
    super.didUpdateWidget(old);
    if (old.startedAt != widget.startedAt) {
      // Try again: a new build, from t = 0.
      _openedAt = math.max(0, _elapsed);
      _failedAt = _readyAt = _liftAt = null;
      _handedOff = false;
      _ticker
        ..stop()
        ..start();
      _t.value = _openedAt;
    }
    _sync();
  }

  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  double get _liftSeconds => _reduced
      ? FilmBuildingScreen.reducedHandoff
      : BalloonMotion.liftOffSeconds;

  /// Notes when the failure and the ready signal arrived, on this clock.
  void _sync() {
    final t = _t.value;
    if (widget.failure == null) {
      _failedAt = null;
    } else {
      _failedAt ??= t;
    }
    if (widget.ready && widget.failure == null) _readyAt ??= t;
  }

  void _step() {
    final t = _t.value;
    final readyAt = _readyAt;
    if (_liftAt == null && readyAt != null && widget.failure == null) {
      final waitedLongEnough =
          t - readyAt >= FilmBuildingScreen.maxPolaroidWait;
      final cardLanding =
          !_reduced &&
          FilmBuildingScene.polaroidInFlight(t) &&
          !waitedLongEnough;
      if (t >= FilmBuildingScreen.minShown && !cardLanding) {
        setState(() => _liftAt = t);
      }
    }
    final lift = _liftAt;
    if (lift != null && !_handedOff && t - lift >= _liftSeconds) {
      _handedOff = true;
      widget.onHandoff();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  FilmBuildingFrame _frame(double t) {
    final lift = _liftAt;
    final failedAt = _failedAt;
    return FilmBuildingFrame(
      t: t,
      reduced: _reduced,
      failedFor: failedAt == null ? null : t - failedAt,
      liftOff: lift == null ? null : ((t - lift) / _liftSeconds).clamp(0, 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final failed = widget.failure != null;
    final headline = failed
        ? l10n.filmBuild_failHeadline
        : l10n.filmBuild_headline;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: CustomPaint(
                key: const Key('film-building-scene'),
                painter: _ScenePainter(_t, _frame),
              ),
            ),
          ),
          // Close first in focus order (§8).
          Positioned(
            top: math.max(56, padding.top + 8),
            right: 16,
            child: _CloseButton(onTap: widget.onClose),
          ),
          Positioned(
            left: 28,
            right: 28,
            top: 0.66 * size.height,
            child: ValueListenableBuilder<double>(
              valueListenable: _t,
              builder: (context, t, _) => Opacity(
                opacity: _textOpacity(t),
                child: Column(
                  children: [
                    Semantics(
                      liveRegion: true,
                      header: true,
                      child: Text(
                        headline,
                        key: const Key('film-building-headline'),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        textWidthBasis: TextWidthBasis.longestLine,
                        style: AppTypography.filmBuildHeadline,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 21),
                      child: _line(context, t),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (failed)
            Positioned(
              left: 24,
              right: 24,
              bottom: 34 + padding.bottom,
              child: ValueListenableBuilder<double>(
                valueListenable: _t,
                builder: (context, t, child) =>
                    Opacity(opacity: _failTextOpacity(t), child: child),
                child: SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    key: const Key('film-building-try-again'),
                    onPressed: widget.onRetry,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.background,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    child: Text(
                      l10n.filmBuild_tryAgain,
                      style: AppTypography.buttonLabel.copyWith(
                        fontSize: 15.5,
                        color: AppColors.background,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The failure's words fade in 1.6–2.2 s into `descend` (at once under
  /// Reduce Motion); the lift-off fades them out over 0.25 s.
  double _textOpacity(double t) {
    final lift = _liftAt;
    if (lift != null) return 1 - BalloonMotion.smooth(0, 0.25, t - lift);
    return widget.failure == null ? 1 : _failTextOpacity(t);
  }

  double _failTextOpacity(double t) {
    final failedAt = _failedAt;
    if (failedAt == null || _reduced) return 1;
    return BalloonMotion.smooth(1.6, 2.2, t - failedAt);
  }

  Widget _line(BuildContext context, double t) {
    final l10n = context.l10n;
    final style = AppTypography.filmBuildLine;
    if (widget.failure != null) {
      return widget.failure == FilmBuildFailure.offline
          ? Text(
              l10n.filmBuild_failLine,
              key: const Key('film-building-line'),
              textAlign: TextAlign.center,
              style: style,
            )
          : const SizedBox.shrink();
    }
    // "Almost ready" only on the real signal, never on a timer (§2.4).
    if (widget.composing) {
      return Text(
        l10n.filmBuild_lineAlmost,
        key: const Key('film-building-line'),
        textAlign: TextAlign.center,
        style: style,
      );
    }
    if (t >= FilmBuildingScreen.longAfter) {
      return Text(
        l10n.filmBuild_lineLong,
        key: const Key('film-building-line'),
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    final lines = [
      l10n.filmBuild_linePhotos,
      l10n.filmBuild_lineNotes,
      l10n.filmBuild_lineMoments,
      l10n.filmBuild_lineScenes,
      l10n.filmBuild_lineMusic,
    ];
    final slot = (t / FilmBuildingScreen.lineSeconds).floor();
    final u = t - slot * FilmBuildingScreen.lineSeconds;
    final opacity =
        BalloonMotion.smooth(0, 0.3, u) * (1 - BalloonMotion.smooth(3.7, 4, u));
    // Not announced: it would be chatty every 4 s (§8).
    return ExcludeSemantics(
      child: Opacity(
        opacity: opacity,
        child: Text(
          lines[slot % lines.length],
          key: const Key('film-building-line'),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.time, this.frameAt) : super(repaint: time);

  final ValueNotifier<double> time;
  final FilmBuildingFrame Function(double t) frameAt;

  @override
  void paint(Canvas canvas, Size size) =>
      FilmBuildingScene.paint(canvas, size, frameAt(time.value));

  @override
  bool shouldRepaint(_ScenePainter old) => true;
}

/// 44 × 44, navy at 45 % with a muted 22 % border (§2.1).
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l10n.filmBuild_close,
      sortKey: const OrdinalSortKey(0),
      child: Material(
        color: AppColors.buildCloseFill,
        shape: CircleBorder(
          side: BorderSide(color: AppColors.tint(AppColors.textSecondary, .22)),
        ),
        child: InkWell(
          key: const Key('film-building-close'),
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const SizedBox.square(
            dimension: 44,
            child: ExcludeSemantics(
              child: Icon(Icons.close, color: AppColors.textPrimary, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}
