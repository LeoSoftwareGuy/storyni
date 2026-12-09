import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../journal/presentation/providers/journal_note_providers.dart';
import '../../../photo/presentation/providers/photo_providers.dart';
import '../../../trip/domain/entities/content_outside_dates.dart';
import '../../../trip/domain/entities/trip_dates_change_entity.dart';
import '../../../trip/presentation/pages/validate_memory_dates.dart';
import '../../../trip/presentation/controllers/day_range.dart';
import '../../../trip/presentation/widgets/create/dates_field.dart';
import '../../../trip/presentation/widgets/create/edit_dates_sheet.dart';
import '../controllers/plan_controller.dart';
import '../mutations/manage_memory_mutations.dart';

/// The Manage sheet's dates card (#271, #514): tapping it opens the edit-dates
/// sheet — the same drag-to-select calendar as Create memory. Once the picked range differs from
/// the saved one a Save button appears. Save asks the server what the new
/// range would delete; if nothing, it saves straight away, otherwise the
/// button arms into a coral "Delete and save" with the exact counts, and
/// only a second tap saves. Changing the dates again disarms it.
///
/// With [guardContent] (a past memory, #484) dates that would leave any
/// photo or note outside the memory — by its Journal day — aren't saved:
/// the section says how many and on which days instead. Nothing a past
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
  // Null = the saved date, until the user picks another.
  DateTime? _pickedStart;
  DateTime? _pickedEnd;

  /// Set once a preview found content outside the new range — the armed
  /// state. Cleared whenever the dates change again.
  TripDatesChangeEntity? _pendingImpact;

  /// Set when [EditMemoryDatesSection.guardContent] found photos or notes
  /// outside the picked dates; they can't be saved until the dates change.
  ContentOutsideDates? _blocked;
  var _checking = false;

  Future<void> _openSheet(DateTime start, DateTime end) async {
    final trip = ref.read(planControllerProvider(widget.tripId)).value?.trip;
    final picked = await EditDatesSheet.show(
      context,
      name: trip?.name ?? '',
      initial: DayRange(start, end),
    );
    if (picked == null || !mounted) return;
    // The calendar counts days as UTC midnights; trips keep local dates.
    _pick(
      start: DateTime(picked.start.year, picked.start.month, picked.start.day),
      end: DateTime(picked.end.year, picked.end.month, picked.end.day),
    );
  }

  void _pick({DateTime? start, DateTime? end}) {
    setState(() {
      if (start != null) _pickedStart = start;
      if (end != null) _pickedEnd = end;
      _pendingImpact = null;
      _blocked = null;
    });
  }

  /// The photos and notes [start]–[end] would leave out; null when they
  /// couldn't be loaded (the error is shown, and nothing is saved).
  Future<ContentOutsideDates?> _contentOutside(
    DateTime start,
    DateTime end,
  ) async {
    setState(() => _checking = true);
    final photos = await ref
        .read(photoRepositoryProvider)
        .getPhotosForTrip(widget.tripId);
    final notes = await ref
        .read(journalNoteRepositoryProvider)
        .getNotesForTrip(widget.tripId);
    if (!mounted) return null;
    setState(() => _checking = false);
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

  Future<void> _save(DateTime start, DateTime end) async {
    if (widget.guardContent) {
      final outside = await _contentOutside(start, end);
      if (outside == null || !mounted) return;
      if (!outside.isEmpty) {
        setState(() => _blocked = outside);
        return;
      }
    }
    try {
      if (_pendingImpact == null) {
        final impact = await runPreviewMemoryDates(
          ref: ref,
          tripId: widget.tripId,
          startDate: start,
          endDate: end,
        );
        if (impact.removesAnything) {
          if (mounted) setState(() => _pendingImpact = impact);
          return;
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
      return;
    }
    if (!mounted) return;
    setState(() {
      _pickedStart = null;
      _pickedEnd = null;
      _pendingImpact = null;
      _blocked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final trip = ref.watch(planControllerProvider(widget.tripId)).value?.trip;
    final start = _pickedStart ?? trip?.startDate;
    final end = _pickedEnd ?? trip?.endDate;
    final error = validateMemoryDates(l10n, start, end);
    final isDirty =
        !_sameDay(start, trip?.startDate) || !_sameDay(end, trip?.endDate);
    final isBusy =
        _checking ||
        ref.watch(previewMemoryDatesMutation) is MutationPending ||
        ref.watch(editMemoryDatesMutation) is MutationPending;
    final impact = _pendingImpact;
    final blocked = _blocked;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (start != null && end != null)
          Semantics(
            button: true,
            hint: l10n.editDates_change,
            child: GestureDetector(
              key: const Key('manage-dates-card'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _openSheet(start, end),
              child: DatesField(
                range: DayRange(start, end),
                pendingStart: null,
              ),
            ),
          ),
        if (isDirty && error == null) ...[
          const SizedBox(height: AppSpacing.sm),
          _SaveDatesButton(
            isArmed: impact != null,
            isBusy: isBusy,
            onPressed: blocked == null ? () => _save(start!, end!) : null,
          ),
          if (blocked != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.manage_datesBlocked(
                _formatOutsideItems(l10n, blocked),
                _formatDays(l10n, blocked.days),
              ),
              key: const Key('manage-dates-blocked'),
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                letterSpacing: 0,
                color: AppColors.dangerText,
              ),
            ),
          ],
          if (impact != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.manage_datesConsequence(
                _formatRange(l10n, start!, end!),
                _formatItems(l10n, impact),
              ),
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(letterSpacing: 0),
            ),
          ],
        ],
      ],
    );
  }
}

class _SaveDatesButton extends StatelessWidget {
  const _SaveDatesButton({
    required this.isArmed,
    required this.isBusy,
    required this.onPressed,
  });

  final bool isArmed;
  final bool isBusy;

  /// Null disables it (dates that can't be saved, #484).
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ElevatedButton(
      onPressed: isBusy ? null : onPressed,
      // Armed mirrors Delete memory's armed state: solid coral.
      style: isArmed
          ? ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentCoral,
              foregroundColor: AppColors.background,
              minimumSize: const Size.fromHeight(48),
            )
          : ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      child: isBusy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(isArmed ? l10n.manage_deleteAndSave : l10n.manage_saveDates),
    );
  }
}

bool _sameDay(DateTime? a, DateTime? b) => a == null || b == null
    ? a == b
    : a.year == b.year && a.month == b.month && a.day == b.day;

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
