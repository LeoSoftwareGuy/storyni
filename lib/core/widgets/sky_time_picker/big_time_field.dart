import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

class _Segment extends StatefulWidget {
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

  @override
  State<_Segment> createState() => _SegmentState();
}

class _SegmentState extends State<_Segment> {
  static const _width = 86.0;

  final _text = TextEditingController();
  final _focus = FocusNode();

  bool get _active => widget.entry.editing == widget.segment;
  bool get _typing => widget.entry.editing != null;

  @override
  void initState() {
    super.initState();
    widget.entry.addListener(_sync);
    _focus.addListener(_onFocus);
  }

  /// The segment being typed into lost the focus some other way than to
  /// the other segment (the keyboard put away): typing is over.
  void _onFocus() {
    if (_focus.hasFocus || !_active) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _active && !_focus.hasFocus) {
        widget.entry.finishTyping();
      }
    });
  }

  @override
  void didUpdateWidget(_Segment oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entry != widget.entry) {
      oldWidget.entry.removeListener(_sync);
      widget.entry.addListener(_sync);
    }
  }

  @override
  void dispose() {
    widget.entry.removeListener(_sync);
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _text.dispose();
    super.dispose();
  }

  /// Keeps the field's text on the draft and the focus on the segment being
  /// typed into. While typing, both segments stay fields, so moving from
  /// hours to minutes (or back) only moves the focus — the keyboard never
  /// closes in between (#531).
  void _sync() {
    if (!mounted) return;
    final draft = _active ? widget.entry.draft : '';
    if (_text.text != draft) {
      _text.value = TextEditingValue(
        text: draft,
        selection: TextSelection.collapsed(offset: draft.length),
      );
    }
    if (_active && !_focus.hasFocus) _focus.requestFocus();
  }

  TextStyle get _style => AppTypography.serif(
    fontSize: 60,
    height: 1,
    color: widget.entry.isNone ? AppColors.textTertiary : AppColors.textPrimary,
  );

  @override
  Widget build(BuildContext context) {
    if (!_typing) {
      return Semantics(
        button: true,
        label: widget.semanticLabel,
        excludeSemantics: true,
        onTap: () => widget.entry.startEditing(widget.segment),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.entry.startEditing(widget.segment),
          child: SizedBox(
            width: _width,
            height: 72,
            child: Center(child: Text(widget.text, style: _style)),
          ),
        ),
      );
    }
    final active = _active;
    return Semantics(
      label: active ? widget.fieldLabel : widget.semanticLabel,
      textField: true,
      child: SizedBox(
        width: _width,
        height: 72,
        child: TextField(
          controller: _text,
          focusNode: _focus,
          autofocus: active,
          // Both segments are one tap region: tapping the other one
          // switches, anything else ends the typing.
          groupId: widget.entry,
          onTapOutside: (_) => widget.entry.finishTyping(),
          onTap: () {
            if (!_active) widget.entry.startEditing(widget.segment);
          },
          showCursor: active,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(2),
          ],
          style: _style.copyWith(color: AppColors.textPrimary),
          cursorColor: AppColors.primary,
          onChanged: widget.entry.changeDraft,
          onSubmitted: (_) => widget.entry.commit(),
          decoration: InputDecoration(
            isDense: true,
            hintText: widget.text,
            hintStyle: _style.copyWith(
              color: active
                  ? AppColors.tint(AppColors.textPrimary, .35)
                  : AppColors.textPrimary,
            ),
            filled: active,
            fillColor: AppColors.tint(AppColors.primary, .16),
            contentPadding: const EdgeInsets.symmetric(vertical: 4),
            enabledBorder: active ? _border : _quiet,
            focusedBorder: active ? _border : _quiet,
          ),
        ),
      ),
    );
  }

  static final _border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
  );

  static final _quiet = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide.none,
  );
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
