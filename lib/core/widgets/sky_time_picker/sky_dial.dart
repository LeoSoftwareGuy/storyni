import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../l10n/context_l10n.dart';
import '../../l10n/l10n_dates.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_haptics.dart';
import 'period_labels.dart';
import 'sky_dial_painter.dart';
import 'sky_palette.dart';
import 'time_minutes.dart';

/// The sky dial (spec § 3): a sun (06:00–20:00) or moon (20:00–06:00)
/// travels an arc over a small horizon with the balloon. Press or drag
/// anywhere to set a time in 5-minute steps; it works like a slider.
class SkyDial extends StatefulWidget {
  const SkyDial({
    required this.minutes,
    required this.isNone,
    required this.use24h,
    required this.onChanged,
    this.onChangeEnd,
    this.animateSky = true,
    super.key,
  });

  /// The time shown (kept while untimed, but then the body is hidden).
  final int minutes;
  final bool isNone;
  final bool use24h;

  /// A press, a drag step or a key moved the time to [minutes].
  final ValueChanged<int> onChanged;

  /// A drag was released.
  final VoidCallback? onChangeEnd;

  /// Cross-fade the sky colours over 300 ms on discrete changes (±, typing).
  /// Off while a quick pick glides, when the time itself tweens.
  final bool animateSky;

  @override
  State<SkyDial> createState() => _SkyDialState();
}

class _SkyDialState extends State<SkyDial> with TickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  final _clock = ValueNotifier<double>(0);
  final _focus = FocusNode();
  int? _pointer;
  var _dragging = false;
  int? _lastStep;
  var _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _loop.addListener(() => _clock.value = _loop.value * 3);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _clock.dispose();
    _focus.dispose();
    super.dispose();
  }

  int _minutesFor(PointerEvent e) => SkyGeometry.minutesAt(e.localPosition.dx);

  void _down(PointerDownEvent e) {
    if (_pointer != null) return;
    _pointer = e.pointer;
    _focus.requestFocus();
    final minutes = _minutesFor(e);
    setState(() => _dragging = true);
    if (widget.isNone) AppHaptics.light();
    _lastStep = minutes;
    _sent = minutes;
    AppHaptics.dialTick();
    widget.onChanged(minutes);
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    final minutes = _minutesFor(e);
    if (minutes == _lastStep) return;
    _lastStep = minutes;
    _sent = minutes;
    AppHaptics.dialTick();
    widget.onChanged(minutes);
  }

  void _end() {
    if (_pointer == null) return;
    _pointer = null;
    _lastStep = null;
    setState(() => _dragging = false);
    AppHaptics.light();
    widget.onChangeEnd?.call();
  }

  // Keys can arrive faster than the parent rebuilds; step from the last
  // value sent, not the stale one still shown.
  int? _sent;

  @override
  void didUpdateWidget(SkyDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sent = null;
  }

  void _nudge(int delta) {
    final from = _sent ?? (widget.isNone ? 720 : widget.minutes);
    final next = wrapMinutes(from + delta);
    _sent = next;
    widget.onChanged(next);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowDown) {
      _nudge(-SkyGeometry.step);
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowUp) {
      _nudge(SkyGeometry.step);
    } else if (key == LogicalKeyboardKey.pageDown) {
      _nudge(-60);
    } else if (key == LogicalKeyboardKey.pageUp) {
      _nudge(60);
    } else if (key == LogicalKeyboardKey.home) {
      _sent = 0;
      widget.onChanged(0);
    } else if (key == LogicalKeyboardKey.end) {
      _sent = SkyGeometry.lastStep;
      widget.onChanged(SkyGeometry.lastStep);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  String _semanticValue(AppLocalizations l10n) {
    if (widget.isNone) return l10n.timePicker_dialNoTime;
    final time = L10nDates.clock(
      l10n.localeName,
      use24h: widget.use24h,
    ).format(DateTime(2000, 1, 1, widget.minutes ~/ 60, widget.minutes % 60));
    return l10n.timePicker_dialValue(
      time,
      periodLabel(l10n, periodOf(widget.minutes)).toLowerCase(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shown = widget.isNone ? 720 : widget.minutes;
    final (top, horizon) = SkyPalette.at(shown);
    final skyDuration = _dragging || _reduceMotion || !widget.animateSky
        ? Duration.zero
        : const Duration(milliseconds: 300);

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Semantics(
        slider: true,
        label: l10n.timePicker_dialLabel,
        value: _semanticValue(l10n),
        increasedValue: _semanticValue(l10n),
        decreasedValue: _semanticValue(l10n),
        onIncrease: () => _nudge(SkyGeometry.step),
        onDecrease: () => _nudge(-SkyGeometry.step),
        excludeSemantics: true,
        child: Focus(
          focusNode: _focus,
          onKeyEvent: _key,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: (_) => _end(),
            onPointerCancel: (_) => _end(),
            child: ListenableBuilder(
              listenable: _focus,
              builder: (context, child) => DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _focus.hasFocus && !_dragging
                        ? AppColors.primaryLight
                        : AppColors.surfaceBorder,
                    width: _focus.hasFocus && !_dragging ? 2 : 1,
                  ),
                ),
                child: child,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  width: SkyGeometry.width,
                  height: SkyGeometry.height,
                  child: _DialScene(
                    minutes: shown,
                    isNone: widget.isNone,
                    dragging: _dragging,
                    reduceMotion: _reduceMotion,
                    clock: _clock,
                    top: top,
                    horizon: horizon,
                    skyDuration: skyDuration,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DialScene extends StatelessWidget {
  const _DialScene({
    required this.minutes,
    required this.isNone,
    required this.dragging,
    required this.reduceMotion,
    required this.clock,
    required this.top,
    required this.horizon,
    required this.skyDuration,
  });

  final int minutes;
  final bool isNone;
  final bool dragging;
  final bool reduceMotion;
  final ValueListenable<double> clock;
  final Color top;
  final Color horizon;
  final Duration skyDuration;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final nightness = isNone ? 0.0 : SkyPalette.nightness(minutes);
    final body = SkyGeometry.bodyAt(minutes);
    final altitude = SkyGeometry.altitudeAt(minutes);
    return Stack(
      children: [
        // The sky eases between colours on discrete changes; while dragging
        // it follows the finger at once.
        Positioned.fill(
          child: RepaintBoundary(
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: top),
              duration: skyDuration,
              builder: (context, animatedTop, _) =>
                  TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: horizon),
                    duration: skyDuration,
                    builder: (context, animatedHorizon, _) => CustomPaint(
                      painter: SkyDialPainter(
                        top: animatedTop ?? top,
                        horizon: animatedHorizon ?? horizon,
                        nightness: nightness,
                        untimed: isNone,
                        twinkle: reduceMotion ? null : clock,
                        still: reduceMotion,
                      ),
                    ),
                  ),
            ),
          ),
        ),
        if (!isNone)
          Positioned(
            left: SkyGeometry.xOf(minutes) - 24,
            top: SkyGeometry.yOf(minutes) - 24,
            child: _Body(
              body: body,
              altitude: altitude,
              held: dragging,
              reduceMotion: reduceMotion,
            ),
          ),
        Positioned(
          left: 0,
          top: SkyGeometry.horizonY - 10,
          width: SkyGeometry.width,
          height: SkyGeometry.height - SkyGeometry.horizonY + 10,
          child: IgnorePointer(
            child: SvgPicture.asset(
              'assets/images/time_picker/horizon.svg',
              fit: BoxFit.fill,
            ),
          ),
        ),
        Positioned(
          left: 46,
          top: SkyGeometry.horizonY - 31,
          width: 22,
          height: 31,
          child: _Bobbing(
            still: reduceMotion,
            child: SvgPicture.asset('assets/images/create/balloon.svg'),
          ),
        ),
        for (final hour in const [0, 6, 12, 18, 24])
          Positioned(
            left: SkyGeometry.xOf(hour * 60) - 10,
            top: SkyGeometry.horizonY + 20,
            width: 20,
            child: Text(
              hour.toString().padLeft(2, '0'),
              textAlign: TextAlign.center,
              textScaler: TextScaler.noScaling,
              style: AppTypography.mono.copyWith(
                fontSize: 9,
                letterSpacing: 0,
                color: AppColors.textMuted,
              ),
            ),
          ),
        if (isNone)
          Positioned(
            left: 0,
            right: 0,
            top: 44,
            child: Column(
              children: [
                Text(
                  l10n.timePicker_untimed,
                  style: AppTypography.bodyInput.copyWith(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.timePicker_untimedHint,
                  style: AppTypography.caption.copyWith(
                    fontSize: 11,
                    letterSpacing: 0,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The sun or moon: 48 px, 1.18× with a ring while held.
class _Body extends StatelessWidget {
  const _Body({
    required this.body,
    required this.altitude,
    required this.held,
    required this.reduceMotion,
  });

  final SkyBody body;
  final double altitude;
  final bool held;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final tint = SkyPalette.sunCore(altitude);
    return AnimatedScale(
      scale: held ? 1.18 : 1,
      duration: Duration(milliseconds: reduceMotion ? 0 : 120),
      curve: Curves.ease,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          children: [
            SvgPicture.asset(
              body == SkyBody.sun
                  ? 'assets/images/time_picker/sun.svg'
                  : 'assets/images/time_picker/moon.svg',
              width: 48,
              height: 48,
            ),
            if (body == SkyBody.sun)
              // The sun's core, tinted from orange (low) to gold (high).
              Positioned(
                left: 13,
                top: 13,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tint,
                    boxShadow: [BoxShadow(color: tint, blurRadius: 18)],
                  ),
                ),
              ),
            if (held)
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.tint(AppColors.paper, .6),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The balloon bobs 2 px up and down on a 4 s loop.
class _Bobbing extends StatefulWidget {
  const _Bobbing({required this.still, required this.child});

  final bool still;
  final Widget child;

  @override
  State<_Bobbing> createState() => _BobbingState();
}

class _BobbingState extends State<_Bobbing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.still) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(_Bobbing oldWidget) {
    super.didUpdateWidget(oldWidget);
    didChangeDependencies();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        // 0 → -2 px at the half, back to 0, eased.
        final tri = 1 - (2 * _controller.value - 1).abs();
        return Transform.translate(
          offset: Offset(0, -2 * Curves.easeInOut.transform(tri)),
          child: child,
        );
      },
    );
  }
}
