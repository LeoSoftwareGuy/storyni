import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/utils/app_haptics.dart';
import '../../../../../core/widgets/bottom_sheet_chrome.dart';
import '../../../../../core/widgets/glass/glass_text_button.dart';
import '../../../../../core/widgets/glass/glass_top_bar.dart';
import '../../controllers/day_range.dart';
import '../../controllers/day_range_format.dart';
import 'dates_field.dart';
import 'quick_picks_row.dart';
import 'range_calendar.dart';
import 'range_calendar_controller.dart';
import 'weekday_header.dart';

/// What saving a new range came to — decided by the caller, which knows the
/// memory's photos, notes and quests.
sealed class EditDatesOutcome {
  const EditDatesOutcome();
}

/// Saved; the sheet closes.
class EditDatesSaved extends EditDatesOutcome {
  const EditDatesSaved();
}

/// Not saved, and can't be until the range changes (a past memory's photos
/// or notes would fall outside it, #484). [message] says why.
class EditDatesBlocked extends EditDatesOutcome {
  const EditDatesBlocked(this.message);
  final String message;
}

/// Saving would delete content. [message] has the exact counts; a second
/// "Delete and save" confirms it (#271).
class EditDatesNeedsConfirm extends EditDatesOutcome {
  const EditDatesNeedsConfirm(this.message);
  final String message;
}

/// Not saved because something failed; the caller has shown the error.
class EditDatesFailed extends EditDatesOutcome {
  const EditDatesFailed();
}

/// Saves [range]. [confirmed]: the user already accepted the deletions.
typedef EditDatesSave =
    Future<EditDatesOutcome> Function(
      DayRange range, {
      required bool confirmed,
    });

/// The edit-dates sheet (create-memory spec § 2): Cancel · EDIT DATES · Save,
/// the memory's name, the Dates field, quick picks and the same drag-to-select
/// calendar as Create memory.
///
/// Save runs [onSave] — the caller's guard against leaving photos or notes
/// out and its delete preview — and closes on success. When it would delete
/// content the sheet shows the counts and arms a coral "Delete and save";
/// changing the range disarms it. A date edit never touches a kept film,
/// which holds its own copy of its dates.
class EditDatesSheet extends StatefulWidget {
  const EditDatesSheet({
    required this.name,
    required this.initial,
    required this.onSave,
    this.today,
    super.key,
  });

  /// The memory's name, shown under the header.
  final String name;

  /// The range the memory has now.
  final DayRange initial;

  final EditDatesSave onSave;

  /// Today for the quick picks and the today mark; the clock by default.
  final DateTime? today;

  /// Opens the sheet; completes with true once the dates were saved.
  static Future<bool?> show(
    BuildContext context, {
    required String name,
    required DayRange initial,
    required EditDatesSave onSave,
    DateTime? today,
  }) {
    return showAppBottomSheet<bool>(
      context: context,
      // A drag on the calendar must never drag the sheet away.
      enableDrag: false,
      builder: (context) => EditDatesSheet(
        name: name,
        initial: initial,
        onSave: onSave,
        today: today,
      ),
    );
  }

  @override
  State<EditDatesSheet> createState() => _EditDatesSheetState();
}

class _EditDatesSheetState extends State<EditDatesSheet> {
  final _calendar = RangeCalendarController();
  late DateTime? _start = widget.initial.start;
  late DateTime? _end = widget.initial.end;

  /// The range being dragged right now; null otherwise.
  DayRange? _preview;
  var _swapped = false;
  var _busy = false;

  /// Set once a save found content outside the range — the armed state.
  String? _confirmMessage;

  /// Set when a past memory's photos or notes fall outside the range.
  String? _blockedMessage;

  DateTime get _today => dayOnly(widget.today ?? DateTime.now());

  bool get _isComplete => _start != null && _end != null;

  void _onChanged(DateTime? start, DateTime? end, {bool swapped = false}) {
    setState(() {
      _start = start;
      _end = end;
      _swapped = swapped;
      _confirmMessage = null;
      _blockedMessage = null;
    });
  }

  void _onQuickPick(QuickPick pick) {
    final range = quickPickRange(pick, base: _start ?? _today, today: _today);
    AppHaptics.light();
    _onChanged(range.start, range.end);
    _calendar.scrollToDay(range.start);
  }

  Future<void> _save({required bool confirmed}) async {
    if (!_isComplete || _busy) return;
    setState(() => _busy = true);
    final outcome = await widget.onSave(
      DayRange(_start!, _end!),
      confirmed: confirmed,
    );
    if (!mounted) return;
    switch (outcome) {
      case EditDatesSaved():
        Navigator.of(context).pop(true);
        return;
      case EditDatesBlocked(:final message):
        setState(() {
          _busy = false;
          _blockedMessage = message;
        });
      case EditDatesNeedsConfirm(:final message):
        setState(() {
          _busy = false;
          _confirmMessage = message;
        });
      case EditDatesFailed():
        setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final committed = _isComplete ? DayRange(_start!, _end!) : null;
    final onlyStart = _start != null && _end == null;
    final firstDayText = _start == null
        ? ''
        : formatRangeFull(l10n.localeName, DayRange(_start!, _start!));
    final (hint, hintColor) = switch (_preview) {
      DayRange() => (null, null),
      _ when _swapped => (
        l10n.createMemory_hintSwapped,
        AppColors.primaryLight,
      ),
      _ when onlyStart => (
        l10n.createMemory_hintFirstDay(firstDayText),
        AppColors.primaryLight,
      ),
      _ => (null, null),
    };

    return Column(
      mainAxisSize: MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: GlassTopBar.sideInset,
          ),
          child: Row(
            children: [
              GlassTextButton(
                label: l10n.common_cancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: GlassTopBar.titleGap),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.editDates_title.toUpperCase(),
                    style: AppTypography.mono.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: GlassTopBar.titleGap),
              GlassTextButton(
                key: const Key('edit-dates-save'),
                label: l10n.common_save,
                isPrimary: true,
                // Disabled until the range is complete (a lone first tap
                // is still waiting for its second).
                onPressed:
                    _isComplete &&
                        !_busy &&
                        _confirmMessage == null &&
                        _blockedMessage == null
                    ? () => _save(confirmed: false)
                    : null,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, AppSpacing.xs, 22, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.serif(
                  fontSize: 22,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DatesField(
                range: _preview ?? committed,
                pendingStart: onlyStart ? _start : null,
                hint: hint,
                hintColor: hintColor,
              ),
              const SizedBox(height: AppSpacing.sm),
              QuickPicksRow(
                start: _start,
                end: _end,
                today: _today,
                onPick: _onQuickPick,
              ),
              const SizedBox(height: AppSpacing.md),
              const WeekdayHeader(),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: RangeCalendar(
              start: _start,
              end: _end,
              today: widget.today,
              controller: _calendar,
              headerColor: AppColors.tint(AppColors.surface, .97),
              onChanged: _onChanged,
              onPreview: (range) => setState(() => _preview = range),
            ),
          ),
        ),
        if (_blockedMessage != null || _confirmMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, AppSpacing.sm, 22, 0),
            child: Text(
              _blockedMessage ?? _confirmMessage!,
              key: Key(
                _blockedMessage != null
                    ? 'manage-dates-blocked'
                    : 'edit-dates-consequence',
              ),
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                letterSpacing: 0,
                color: _blockedMessage != null
                    ? AppColors.dangerText
                    : AppColors.textMuted,
              ),
            ),
          ),
        if (_confirmMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, AppSpacing.sm, 22, 0),
            child: ElevatedButton(
              key: const Key('edit-dates-delete-and-save'),
              onPressed: _busy ? null : () => _save(confirmed: true),
              // Mirrors Delete memory's armed state: solid coral.
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentCoral,
                foregroundColor: AppColors.background,
                minimumSize: const Size.fromHeight(48),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.manage_deleteAndSave),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}
