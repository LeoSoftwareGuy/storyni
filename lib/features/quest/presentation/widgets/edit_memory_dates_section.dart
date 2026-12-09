import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../journal/presentation/providers/journal_note_providers.dart';
import '../../../photo/presentation/providers/photo_providers.dart';
import '../../../trip/domain/entities/content_outside_dates.dart';
import '../../../trip/domain/entities/trip_dates_change_entity.dart';
import '../../../trip/presentation/controllers/day_range.dart';
import '../../../trip/presentation/widgets/create/dates_field.dart';
import '../../../trip/presentation/widgets/create/edit_dates_sheet.dart';
import '../controllers/plan_controller.dart';
import '../mutations/manage_memory_mutations.dart';

/// The Manage sheet's dates card (#271, #514): tapping it opens the
/// edit-dates sheet, whose Save does the whole job. It asks the server what
/// the new range would delete; if nothing, it saves and closes, otherwise
/// the sheet arms a coral "Delete and save" with the exact counts, and only
/// a second tap saves.
///
/// With [guardContent] (a past memory, #484) dates that would leave any
/// photo or note outside the memory — by its Journal day — aren't saved:
/// the sheet says how many and on which days instead. Nothing a past
/// memory holds is ever deleted by a date change.
class EditMemoryDatesSection extends ConsumerStatefulWidget {
  const EditMemoryDatesSection({
    required this.tripId,
    this.guardContent = false,
    super.key,
  });

  final String tripId;
  final bool guardContent;

  @override
  ConsumerState<EditMemoryDatesSection> createState() =>
      _EditMemoryDatesSectionState();
}

class _EditMemoryDatesSectionState
    extends ConsumerState<EditMemoryDatesSection> {
  /// The photos and notes [start]–[end] would leave out; null when they
  /// couldn't be loaded (the error is shown, and nothing is saved).
  Future<ContentOutsideDates?> _contentOutside(
    DateTime start,
    DateTime end,
  ) async {
    final photos = await ref
        .read(photoRepositoryProvider)
        .getPhotosForTrip(widget.tripId);
    final notes = await ref
        .read(journalNoteRepositoryProvider)
        .getNotesForTrip(widget.tripId);
    if (!mounted) return null;
    final failure =
        photos.fold((f) => f, (_) => null) ?? notes.fold((f) => f, (_) => null);
    if (failure != null) {
      showErrorSnackbar(
        context,
        message: presentationFailureMessage(failure, context.l10n),
      );
      return null;
    }
    return ContentOutsideDates.of(
      start: start,
      end: end,
      photoDays: photos.getOrElse((_) => const []).map((p) => p.dayDate),
      noteDays: notes.getOrElse((_) => const []).map((n) => n.dayDate),
    );
  }

  Future<EditDatesOutcome> _save(
    DayRange range, {
    required bool confirmed,
  }) async {
    final l10n = context.l10n;
    // The calendar counts days as UTC midnights; trips keep local dates.
    final start = DateTime(
      range.start.year,
      range.start.month,
      range.start.day,
    );
    final end = DateTime(range.end.year, range.end.month, range.end.day);
    if (widget.guardContent) {
      final outside = await _contentOutside(start, end);
      if (outside == null) return const EditDatesFailed();
      if (!outside.isEmpty) {
        return EditDatesBlocked(
          l10n.manage_datesBlocked(
            _formatOutsideItems(l10n, outside),
            _formatDays(l10n, outside.days),
          ),
        );
      }
    }
    try {
      if (!confirmed) {
        final impact = await runPreviewMemoryDates(
          ref: ref,
          tripId: widget.tripId,
          startDate: start,
          endDate: end,
        );
        if (impact.removesAnything) {
          return EditDatesNeedsConfirm(
            l10n.manage_datesConsequence(
              _formatRange(l10n, start, end),
              _formatItems(l10n, impact),
            ),
          );
        }
      }
      await runEditMemoryDates(
        ref: ref,
        tripId: widget.tripId,
        startDate: start,
        endDate: end,
      );
    } catch (_) {
      // Surfaced via the Manage sheet's mutation error listener.
      return const EditDatesFailed();
    }
    return const EditDatesSaved();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final trip = ref.watch(planControllerProvider(widget.tripId)).value?.trip;
    final start = trip?.startDate;
    final end = trip?.endDate;
    if (trip == null || start == null || end == null) {
      return const SizedBox.shrink();
    }
    final range = DayRange(start, end);
    return Semantics(
      button: true,
      hint: l10n.editDates_change,
      child: GestureDetector(
        key: const Key('manage-dates-card'),
        behavior: HitTestBehavior.opaque,
        onTap: () => EditDatesSheet.show(
          context,
          name: trip.name,
          initial: range,
          onSave: _save,
        ),
        child: DatesField(range: range, pendingStart: null),
      ),
    );
  }
}

String _formatRange(AppLocalizations l10n, DateTime start, DateTime end) {
  final format = DateFormat('d MMM y', l10n.localeName);
  return '${format.format(start)} – ${format.format(end)}';
}

/// "6 notes, 23 photos, 4 quests" — only the types that are affected.
String _formatItems(AppLocalizations l10n, TripDatesChangeEntity impact) => [
  if (impact.notes > 0) l10n.manage_noteCount(impact.notes),
  if (impact.photos > 0) l10n.common_photoCount(impact.photos),
  if (impact.quests > 0) l10n.manage_questCount(impact.quests),
  if (impact.bonusTasks > 0) l10n.manage_bonusTaskCount(impact.bonusTasks),
].join(', ');

/// "3 photos and 1 note" — only the kinds that fall out (#484).
String _formatOutsideItems(AppLocalizations l10n, ContentOutsideDates c) {
  final photos = c.photos > 0 ? l10n.common_photoCount(c.photos) : null;
  final notes = c.notes > 0 ? l10n.manage_noteCount(c.notes) : null;
  if (photos != null && notes != null) return l10n.manage_and(photos, notes);
  return photos ?? notes!;
}

/// "12 Apr, 13 Apr" — the Journal days, at most 4, then "…".
String _formatDays(AppLocalizations l10n, List<DateTime> days) {
  final format = DateFormat('d MMM', l10n.localeName);
  final shown = days.take(4).map(format.format).join(', ');
  return days.length > 4 ? '$shown, …' : shown;
}
