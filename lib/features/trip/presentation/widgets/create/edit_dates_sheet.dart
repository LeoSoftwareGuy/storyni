import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/utils/app_haptics.dart';
import '../../../../../core/widgets/bottom_sheet_chrome.dart';
import '../../controllers/day_range.dart';
import '../../controllers/day_range_format.dart';
import 'dates_field.dart';
import 'quick_picks_row.dart';
import 'range_calendar.dart';
import 'range_calendar_controller.dart';
import 'weekday_header.dart';

/// The edit-dates sheet (create-memory spec § 2): Cancel · EDIT DATES · Save,
/// the memory's name, the Dates field, quick picks and the same drag-to-select
/// calendar as Create memory.
///
/// It only picks a range and returns it; saving — the guard against leaving
/// photos or notes out, the delete warning — stays with the caller. A date
/// edit never touches a kept film, which holds its own copy of its dates.
class EditDatesSheet extends StatefulWidget {
  const EditDatesSheet({
    required this.name,
    required this.initial,
    this.today,
    super.key,
  });

  /// The memory's name, shown under the header.
  final String name;

  /// The range the memory has now.
  final DayRange initial;

  /// Today for the quick picks and the today mark; the clock by default.
  final DateTime? today;

  /// Opens the sheet; completes with the picked range, or null on Cancel.
  static Future<DayRange?> show(
    BuildContext context, {
    required String name,
    required DayRange initial,
    DateTime? today,
  }) {
    return showAppBottomSheet<DayRange>(
      context: context,
      // A drag on the calendar must never drag the sheet away.
      enableDrag: false,
      builder: (context) =>
          EditDatesSheet(name: name, initial: initial, today: today),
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

  DateTime get _today => dayOnly(widget.today ?? DateTime.now());

  bool get _isComplete => _start != null && _end != null;

  void _onChanged(DateTime? start, DateTime? end, {bool swapped = false}) {
    setState(() {
      _start = start;
      _end = end;
      _swapped = swapped;
    });
  }

  void _onQuickPick(QuickPick pick) {
    final range = quickPickRange(pick, base: _start ?? _today, today: _today);
    AppHaptics.light();
    _onChanged(range.start, range.end);
    _calendar.scrollToDay(range.start);
  }

  void _save() {
    if (!_isComplete) return;
    Navigator.of(context).pop(DayRange(_start!, _end!));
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
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Row(
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.common_cancel),
              ),
              Expanded(
                child: Text(
                  l10n.editDates_title.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: AppTypography.mono.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
              TextButton(
                key: const Key('edit-dates-save'),
                // Disabled until the range is complete (a lone first tap
                // is still waiting for its second).
                onPressed: _isComplete ? _save : null,
                child: Text(l10n.common_save),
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
      ],
    );
  }
}
