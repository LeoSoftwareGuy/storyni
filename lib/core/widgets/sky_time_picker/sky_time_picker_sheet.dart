import 'package:flutter/material.dart';

import '../../l10n/context_l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_haptics.dart';
import 'big_time_field.dart';
import 'period_labels.dart';
import 'sky_dial.dart';
import 'sky_time_picker.dart';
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
    super.key,
  });

  final TimePickerUse use;
  final TimeOfDay? initial;
  final String? itemTitle;
  final bool use24h;

  @override
  State<SkyTimePickerSheet> createState() => _SkyTimePickerSheetState();
}

class _SkyTimePickerSheetState extends State<SkyTimePickerSheet> {
  late final TimeEntryController _entry = TimeEntryController(
    initialMinutes: widget.initial == null ? null : minutesOf(widget.initial!),
    use24h: widget.use24h,
  )..addListener(_onEntryChanged);

  var _seenClamps = 0;

  @override
  void dispose() {
    _entry
      ..removeListener(_onEntryChanged)
      ..dispose();
    super.dispose();
  }

  // One heavy haptic per clamp (spec § 5).
  void _onEntryChanged() {
    if (_entry.clampedCount != _seenClamps) {
      _seenClamps = _entry.clampedCount;
      AppHaptics.validation();
    }
  }

  void _onStep(int delta, {required bool repeat}) {
    if (_entry.step(delta)) AppHaptics.tick();
  }

  void _done() {
    // Whatever is still being typed counts.
    _entry.commit();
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
                          ExcludeSemantics(
                            child: Text(
                              _title(l10n).toUpperCase(),
                              style: AppTypography.mono,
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
                      BigTimeField(entry: _entry, onStep: _onStep),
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
                      SkyDial(
                        minutes: _entry.minutes,
                        isNone: _entry.isNone,
                        use24h: _entry.use24h,
                        onChanged: _entry.setMinutes,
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
