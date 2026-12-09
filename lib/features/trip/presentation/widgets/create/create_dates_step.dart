import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/announce.dart';
import '../../../../../core/utils/app_haptics.dart';
import '../../controllers/create_memory_controller.dart';
import '../../controllers/create_memory_state.dart';
import '../../controllers/day_range.dart';
import '../../controllers/day_range_format.dart';
import 'create_step_header.dart';
import 'dates_field.dart';
import 'quick_picks_row.dart';
import 'range_calendar.dart';
import 'range_calendar_controller.dart';
import '../../../../../core/widgets/shake_on_change.dart';
import 'weekday_header.dart';

/// Step 4 — Dates (required): one field, quick picks and one calendar for
/// the whole range. Only the calendar scrolls.
class CreateDatesStep extends ConsumerStatefulWidget {
  const CreateDatesStep({this.today, super.key});

  /// Today for the quick picks and the today mark; the clock by default.
  final DateTime? today;

  @override
  ConsumerState<CreateDatesStep> createState() => _CreateDatesStepState();
}

class _CreateDatesStepState extends ConsumerState<CreateDatesStep> {
  final _calendar = RangeCalendarController();

  /// The range being dragged right now; null otherwise.
  DayRange? _preview;

  DateTime get _today => dayOnly(widget.today ?? DateTime.now());

  void _onChanged(DateTime? start, DateTime? end, {bool swapped = false}) {
    ref
        .read(createMemoryControllerProvider.notifier)
        .setDates(start, end, swapped: swapped);
    final l10n = context.l10n;
    if (start != null && end == null) {
      announce(
        context,
        l10n.createMemory_announceFirstDay(
          formatRangeFull(l10n.localeName, DayRange(start, start)),
        ),
      );
    } else if (start != null && end != null) {
      final range = DayRange(start, end);
      announce(
        context,
        l10n.createMemory_announceRange(
          formatRangeFull(l10n.localeName, range),
          l10n.createMemory_daysCount(range.lengthInDays),
        ),
      );
    }
  }

  void _onQuickPick(QuickPick pick) {
    final draft = ref.read(createMemoryControllerProvider);
    final range = quickPickRange(
      pick,
      base: draft.start ?? _today,
      today: _today,
    );
    AppHaptics.light();
    _onChanged(range.start, range.end);
    _calendar.scrollToDay(range.start);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = ref.watch(createMemoryControllerProvider);
    final committed = draft.hasDates
        ? DayRange(draft.start!, draft.end!)
        : null;
    final onlyStart = draft.start != null && draft.end == null;
    final firstDayText = draft.start == null
        ? ''
        : formatRangeFull(
            l10n.localeName,
            DayRange(draft.start!, draft.start!),
          );

    final errorText = switch (draft.datesProblem) {
      DatesProblem.missing => l10n.createMemory_errorDatesEmpty,
      DatesProblem.onlyStart => l10n.createMemory_errorDatesOnlyStart(
        firstDayText,
      ),
      null => null,
    };
    final (hint, hintColor) = switch ((_preview, draft)) {
      (DayRange(), _) => (null, null),
      (_, CreateMemoryState(datesSwapped: true)) => (
        l10n.createMemory_hintSwapped,
        AppColors.primaryLight,
      ),
      _ when onlyStart => (
        l10n.createMemory_hintFirstDay(firstDayText),
        AppColors.primaryLight,
      ),
      _ when committed == null => (l10n.createMemory_hintEmpty, null),
      _ => (null, null),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, AppSpacing.xs + 2, 22, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CreateStepHeader(
                eyebrow: l10n.createMemory_eyebrowDates,
                title: TextSpan(text: l10n.createMemory_datesTitle),
              ),
              ShakeOnChange(
                trigger: draft.shakes,
                child: DatesField(
                  range: _preview ?? committed,
                  pendingStart: onlyStart ? draft.start : null,
                  hint: hint,
                  hintColor: hintColor,
                  errorText: errorText,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              QuickPicksRow(
                start: draft.start,
                end: draft.end,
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
              start: draft.start,
              end: draft.end,
              today: widget.today,
              controller: _calendar,
              onChanged: _onChanged,
              onPreview: (range) => setState(() => _preview = range),
            ),
          ),
        ),
      ],
    );
  }
}
