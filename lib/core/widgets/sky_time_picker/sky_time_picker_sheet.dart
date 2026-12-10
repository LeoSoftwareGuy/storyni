import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/context_l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../l10n/l10n_dates.dart';
import '../../utils/announce.dart';
import '../../utils/app_haptics.dart';
import 'big_time_field.dart';
import 'no_time_row.dart';
import 'period_labels.dart';
import 'quick_picks_grid.dart';
import 'sky_dial.dart';
import 'sky_time_picker.dart';
import 'time_digit_pad.dart';
import 'time_entry_controller.dart';
import 'time_minutes.dart';

/// The sheet's content (spec § 2): Cancel · mono label · Done, the item's
/// title, the big time and the period line. Opened by [showSkyTimePicker].
class SkyTimePickerSheet extends StatefulWidget {
  const SkyTimePickerSheet({
    required this.use,
    required this.initial,
    required this.use24h,
    this.itemTitle,
    this.now,
    super.key,
  });

  /// The clock for the Now quick pick; the real one by default.
  final DateTime Function()? now;

  final TimePickerUse use;
  final TimeOfDay? initial;
  final String? itemTitle;
  final bool use24h;

  @override
  State<SkyTimePickerSheet> createState() => _SkyTimePickerSheetState();
}

class _SkyTimePickerSheetState extends State<SkyTimePickerSheet>
    with SingleTickerProviderStateMixin {
  // Only a quest can be untimed; a note or photo without a time starts at
  // noon.
  late final TimeEntryController _entry = TimeEntryController(
    initialMinutes: widget.initial != null
        ? minutesOf(widget.initial!)
        : widget.use == TimePickerUse.quest
        ? null
        : 720,
    use24h: widget.use24h,
  )..addListener(_onEntryChanged);

  /// The quick pick glide: the minutes tween over 300 ms (spec § 6).
  late final AnimationController _glide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  )..addListener(_onGlideTick);
  var _glideFrom = 0;
  var _glideTo = 0;
  var _applyingGlide = false;

  var _seenClamps = 0;

  /// Takes a hardware keyboard's keys while the pad is up.
  final _keys = FocusNode(debugLabel: 'time-picker-keys');
  TimeSegment? _wasEditing;
  String? _lastAnnounced;

  bool get _canBeUntimed => widget.use == TimePickerUse.quest;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // What is already true isn't announced again.
    _lastAnnounced ??= _announcement(null);
  }

  @override
  void dispose() {
    _keys.dispose();
    _glide.dispose();
    _entry
      ..removeListener(_onEntryChanged)
      ..dispose();
    super.dispose();
  }

  void _onEntryChanged() {
    // One heavy haptic per clamp (spec § 5).
    if (_entry.clampedCount != _seenClamps) {
      _seenClamps = _entry.clampedCount;
      AppHaptics.validation();
    }
    // Any other input than the glide itself ends the glide.
    if (!_applyingGlide && _glide.isAnimating) _glide.stop();
    // Typing finished: say the new time once.
    if (_wasEditing != null && _entry.editing == null) _announce();
    // The pad took over: hardware keys type too.
    if (_wasEditing == null && _entry.editing != null) {
      _keys.requestFocus();
    }
    _wasEditing = _entry.editing;
  }

  void _onGlideTick() {
    final t = Curves.easeOutCubic.transform(_glide.value);
    _applyingGlide = true;
    _entry.setMinutes((_glideFrom + (_glideTo - _glideFrom) * t).round());
    _applyingGlide = false;
    if (_glide.isCompleted) _announce();
  }

  /// What a screen reader says for the current state (spec § 8).
  String _announcement(AppLocalizations? l10n) {
    final text = l10n ?? context.l10n;
    if (_entry.isNone) return text.timePicker_announceNoTime;
    final time = L10nDates.clock(
      text.localeName,
      use24h: _entry.use24h,
    ).format(DateTime(2000, 1, 1, _entry.minutes ~/ 60, _entry.minutes % 60));
    return text.timePicker_announceTime(time);
  }

  /// Announces the committed change — once per gesture, only if it differs
  /// from what was last said.
  void _announce() {
    if (!mounted) return;
    final message = _announcement(null);
    if (message == _lastAnnounced) return;
    _lastAnnounced = message;
    announce(context, message);
  }

  void _quickPick(TimeQuickPick pick) {
    AppHaptics.light();
    final target = pick.minutes ?? _minutesNow();
    _glide.stop();
    if (_entry.isNone || MediaQuery.disableAnimationsOf(context)) {
      _entry.setMinutes(target);
      _announce();
      return;
    }
    _glideFrom = _entry.minutes;
    _glideTo = target;
    // The glide never turns a time into "untimed", and starts from the
    // current time.
    _glide.forward(from: 0);
  }

  int _minutesNow() {
    final now = (widget.now ?? DateTime.now)();
    return now.hour * 60 + now.minute;
  }

  void _setNone(bool value) {
    AppHaptics.tick();
    _glide.stop();
    _entry.isNone = value;
    _announce();
  }

  void _onStep(int delta, {required bool repeat}) {
    if (_entry.step(delta)) AppHaptics.tick();
  }

  /// A hardware keyboard while typing: digits, Backspace, Enter commits,
  /// Escape cancels (spec § 4).
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (_entry.editing == null) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final char = event.character;
    if (char != null && RegExp(r'^[0-9]$').hasMatch(char)) {
      _entry.typeDigit(int.parse(char));
      return KeyEventResult.handled;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.backspace) {
      _entry.backspace();
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _entry.commit();
    } else if (key == LogicalKeyboardKey.escape) {
      _entry.cancelEditing();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _done() {
    // Whatever is still being typed counts.
    _entry.finishTyping();
    AppHaptics.done();
    final minutes = _entry.result;
    Navigator.of(context).pop(
      TimePickResult(time: minutes == null ? null : timeOfMinutes(minutes)),
    );
  }

  String _title(AppLocalizations l10n) => switch (widget.use) {
    TimePickerUse.quest => l10n.timePicker_titleQuest,
    TimePickerUse.note => l10n.timePicker_titleNote,
    TimePickerUse.photo => l10n.timePicker_titlePhoto,
  };

  String _periodLine(AppLocalizations l10n) {
    if (_entry.error != null) {
      return switch (_entry.error!) {
        TimeEntryError.hoursMax24 => l10n.timePicker_errorHours24,
        TimeEntryError.hoursRange12 => l10n.timePicker_errorHours12,
        TimeEntryError.minutesMax => l10n.timePicker_errorMinutes,
      };
    }
    if (_entry.isNone) return l10n.timePicker_untimed;
    return switch (_entry.editing) {
      TimeSegment.hour => l10n.timePicker_typeHour,
      TimeSegment.minute => l10n.timePicker_typeMinutes,
      null => periodLabel(l10n, periodOf(_entry.minutes)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final insets = MediaQuery.viewInsetsOf(context);
    final safe = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.only(bottom: insets.bottom),
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        label: _title(l10n),
        explicitChildNodes: true,
        // A popup route has no Material above it, which text fields and
        // ink need.
        child: Material(
          type: MaterialType.transparency,
          child: DecoratedBox(
            decoration: BoxDecoration(
              // The surface token (#131736), solid over the blurred scrim.
              color: Color.alphaBlend(AppColors.surface, AppColors.background),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              border: Border.all(color: AppColors.surfaceBorder),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                22,
                AppSpacing.sm + 2,
                22,
                (insets.bottom > 0 ? 0 : safe.bottom) + 30,
              ),
              child: ListenableBuilder(
                listenable: _entry,
                builder: (context, _) {
                  final error = _entry.error != null;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.tint(AppColors.textSecondary, .3),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _HeaderButton(
                            label: l10n.common_cancel,
                            color: AppColors.textSecondary,
                            alignment: Alignment.centerLeft,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                          // Shrinks, never overflows, at large text sizes or in
                          // a longer language (#515).
                          Flexible(
                            child: ExcludeSemantics(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _title(l10n).toUpperCase(),
                                  maxLines: 1,
                                  style: AppTypography.mono,
                                ),
                              ),
                            ),
                          ),
                          _HeaderButton(
                            label: l10n.common_done,
                            color: AppColors.primary,
                            alignment: Alignment.centerRight,
                            onPressed: _done,
                          ),
                        ],
                      ),
                      if (widget.itemTitle != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Text(
                            widget.itemTitle!,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.serif(
                              fontSize: 14,
                              fontStyle: FontStyle.italic,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      BigTimeField(
                        entry: _entry,
                        onStep: _onStep,
                        onStepRelease: _announce,
                        onMeridiemChanged: _announce,
                      ),
                      const SizedBox(height: 6),
                      // A polite live region: typing errors and the period.
                      Semantics(
                        liveRegion: error,
                        child: Text(
                          _periodLine(l10n).toUpperCase(),
                          key: const Key('time-picker-period'),
                          textAlign: TextAlign.center,
                          style: AppTypography.mono.copyWith(
                            fontSize: 10,
                            color: error
                                ? AppColors.accentCoral
                                : AppColors.textTertiary,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      // The dial stays in view while the time is typed; a
                      // hardware keyboard types too (#537).
                      Focus(
                        focusNode: _keys,
                        onKeyEvent: _onKey,
                        child: Center(
                          child: SkyDial(
                            minutes: _entry.minutes,
                            isNone: _entry.isNone,
                            use24h: _entry.use24h,
                            onChanged: _entry.setMinutes,
                            onChangeEnd: _announce,
                            animateSky: !_glide.isAnimating,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      // While the hours or minutes are typed, the number pad
                      // rises from the bottom of the sheet over the quick
                      // picks. The zone keeps one height either way, so
                      // nothing above it moves (#537).
                      _PicksOrPad(
                        typing: _entry.editing != null,
                        picks: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            QuickPicksGrid(
                              selected: _entry.isNone
                                  ? null
                                  : TimeQuickPick.values
                                        .where(
                                          (p) => p.minutes == _entry.minutes,
                                        )
                                        .firstOrNull,
                              use24h: _entry.use24h,
                              onPick: _quickPick,
                            ),
                            if (_canBeUntimed) ...[
                              const SizedBox(height: 14),
                              NoTimeRow(
                                isOn: _entry.isNone,
                                onChanged: _setNone,
                              ),
                            ],
                          ],
                        ),
                        pad: TimeDigitPad(
                          onDigit: _entry.typeDigit,
                          onBackspace: _entry.backspace,
                          onDone: _entry.finishTyping,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The quick picks and "No time" row, with the number pad rising over them
/// from the bottom while typing. The picks stay laid out underneath and the
/// zone is never shorter than the pad, so the sheet keeps its height.
class _PicksOrPad extends StatelessWidget {
  const _PicksOrPad({
    required this.typing,
    required this.picks,
    required this.pad,
  });

  final bool typing;
  final Widget picks;
  final Widget pad;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: TimeDigitPad.minHeight),
          child: Align(
            alignment: Alignment.topCenter,
            child: ExcludeSemantics(
              excluding: typing,
              child: IgnorePointer(ignoring: typing, child: picks),
            ),
          ),
        ),
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: reduce ? 100 : 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final fade = FadeTransition(opacity: animation, child: child);
              if (reduce) return fade;
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, .35),
                  end: Offset.zero,
                ).animate(animation),
                child: fade,
              );
            },
            child: typing ? pad : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.label,
    required this.color,
    required this.alignment,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final Alignment alignment;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(64, 44),
        alignment: alignment,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        foregroundColor: color,
      ),
      child: Text(
        label,
        style: AppTypography.buttonLabel.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
