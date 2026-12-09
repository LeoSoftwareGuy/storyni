import 'package:flutter/material.dart';

import '../../l10n/context_l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../shake_on_change.dart';
import 'step_button.dart';
import 'time_entry_controller.dart';
import 'time_minutes.dart';

/// `− [HH] : [MM] +` with an AM / PM pair on a 12-hour clock (spec § 2).
/// Tapping the hours or minutes turns that segment into a number field.
class BigTimeField extends StatelessWidget {
  const BigTimeField({
    required this.entry,
    required this.onStep,
    this.onStepRelease,
    this.onMeridiemChanged,
    super.key,
  });

  final TimeEntryController entry;

  /// A − / + press ended.
  final VoidCallback? onStepRelease;

  /// AM / PM was tapped.
  final VoidCallback? onMeridiemChanged;

  /// A − / + press or repeat: the minutes to move by.
  final void Function(int delta, {required bool repeat}) onStep;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final none = entry.isNone;
    final minutes = entry.minutes;
    final hourText = none
        ? '––'
        : displayHour(
            minutes,
            use24h: entry.use24h,
          ).toString().padLeft(entry.use24h ? 2 : 1, '0');
    final minuteText = none ? '––' : (minutes % 60).toString().padLeft(2, '0');
    final pm = isPm(minutes);
    final material = MaterialLocalizations.of(context);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      // The 12-hour row (AM / PM pair) is wider than a narrow phone: it
      // scales down rather than overflow.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StepButton(
              direction: -1,
              label: l10n.timePicker_earlier,
              enabled: !none,
              onStep: onStep,
              onRelease: onStepRelease,
            ),
            const SizedBox(width: 8),
            ShakeOnChange(
              trigger: entry.errorCount,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Segment(
                    entry: entry,
                    segment: TimeSegment.hour,
                    text: hourText,
                    semanticLabel: none
                        ? l10n.timePicker_hoursNotSet
                        : l10n.timePicker_hoursLabel(hourText),
                    fieldLabel: l10n.timePicker_hoursField,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 2,
                      right: 2,
                      bottom: 6,
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        ':',
                        style: AppTypography.serif(
                          fontSize: 54,
                          height: 1,
                          color: none
                              ? AppColors.textTertiary
                              : AppColors.primaryLight,
                        ),
                      ),
                    ),
                  ),
                  _Segment(
                    entry: entry,
                    segment: TimeSegment.minute,
                    text: minuteText,
                    semanticLabel: none
                        ? l10n.timePicker_minutesNotSet
                        : l10n.timePicker_minutesLabel(minuteText),
                    fieldLabel: l10n.timePicker_minutesField,
                  ),
                ],
              ),
            ),
            if (!entry.use24h && !none) ...[
              const SizedBox(width: 6),
              Semantics(
                container: true,
                label: l10n.timePicker_meridiemGroup,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MeridiemButton(
                      label: material.anteMeridiemAbbreviation,
                      selected: !pm,
                      onTap: () {
                        entry.setPm(pm: false);
                        onMeridiemChanged?.call();
                      },
                    ),
                    const SizedBox(height: 4),
                    _MeridiemButton(
                      label: material.postMeridiemAbbreviation,
                      selected: pm,
                      onTap: () {
                        entry.setPm(pm: true);
                        onMeridiemChanged?.call();
                      },
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(width: 8),
            StepButton(
              direction: 1,
              label: l10n.timePicker_later,
              enabled: !none,
              onStep: onStep,
              onRelease: onStepRelease,
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.entry,
    required this.segment,
    required this.text,
    required this.semanticLabel,
    required this.fieldLabel,
  });

  final TimeEntryController entry;
  final TimeSegment segment;
  final String text;
  final String semanticLabel;
  final String fieldLabel;

  static const _width = 86.0;

  TextStyle get _style => AppTypography.serif(
    fontSize: 60,
    height: 1,
    color: entry.isNone ? AppColors.textTertiary : AppColors.textPrimary,
  );

  @override
  Widget build(BuildContext context) {
    // Typed on the sheet's own number pad (#537): no text field, so no
    // system keyboard moves the sheet.
    final active = entry.editing == segment;
    final draft = entry.draft;
    return Semantics(
      button: !active,
      textField: active,
      focused: active,
      label: active ? fieldLabel : semanticLabel,
      value: active ? draft : null,
      excludeSemantics: true,
      onTap: active ? null : () => entry.startEditing(segment),
      child: GestureDetector(
        key: Key('time-segment-${segment.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => entry.startEditing(segment),
        child: Container(
          width: _width,
          height: 72,
          alignment: Alignment.center,
          decoration: active
              ? BoxDecoration(
                  color: AppColors.tint(AppColors.primary, .16),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary, width: 1.5),
                )
              : null,
          child: Text(
            active && draft.isNotEmpty ? draft : text,
            style: active && draft.isEmpty
                ? _style.copyWith(
                    color: AppColors.tint(AppColors.textPrimary, .35),
                  )
                : active
                ? _style.copyWith(color: AppColors.textPrimary)
                : _style,
          ),
        ),
      ),
    );
  }
}

class _MeridiemButton extends StatelessWidget {
  const _MeridiemButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 40,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: selected
                ? AppColors.primary
                : AppColors.tint(AppColors.surface, .9),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.surfaceBorder,
            ),
          ),
          child: Text(
            label,
            style: AppTypography.mono.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
              color: selected ? AppColors.background : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
