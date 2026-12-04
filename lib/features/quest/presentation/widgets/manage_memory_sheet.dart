import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/places/place.dart';
import '../../../../core/places/place_index_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/bottom_sheet_chrome.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../journal/presentation/providers/journal_note_providers.dart';
import '../../../photo/domain/entities/photo_entity.dart';
import '../../../photo/presentation/providers/photo_providers.dart';
import '../../../trip/domain/entities/trip_card_entity.dart';
import '../../../trip/domain/entities/trip_place.dart';
import '../../../trip/presentation/mutations/trip_mutations.dart';
import '../../../trip/presentation/widgets/cover_options.dart';
import '../../../trip/presentation/widgets/cover_picker.dart';
import '../../../trip/presentation/widgets/create_memory_field.dart';
import '../../../trip/presentation/widgets/memory_photo_cover_strip.dart';
import '../../../trip/presentation/widgets/place_suggest_field.dart';
import '../../../trip/presentation/widgets/vibe_label.dart';
import '../controllers/plan_controller.dart';
import '../mutations/manage_memory_mutations.dart';
import 'edit_memory_dates_section.dart';
import 'edit_memory_vibes_section.dart';

/// Rename, "where" (#487), edit dates and vibes, cover-change, and two-step
/// delete for a memory. `docs/design/README.md` § Shared: Manage memory
/// sheet.
///
/// The same sheet for every memory (#484), from Plan's ⋯, a long-press on
/// Home and the Kept Memory page's ⋯:
/// - upcoming / happening: dates as #271 (content outside a new range is
///   deleted after a warning);
/// - past: dates only when every photo and note stays inside (#484);
/// - film kept forever: name and cover only — the vibes and dates are part
///   of the kept film, shown locked with the reason.
/// Covers come from the bundled set, an upload, or the memory's own photos.
/// With [onAddExpense] (Home, Kept Memory) it offers "Add expense" (#486).
///
/// Resolves to `true` if the memory was deleted, so the caller can navigate
/// away — the sheet's own [BuildContext] isn't valid anymore once it pops.
class ManageMemorySheet extends ConsumerStatefulWidget {
  const ManageMemorySheet({required this.tripId, this.onAddExpense, super.key});

  final String tripId;

  /// Called after the sheet closes when "Add expense" is tapped.
  final VoidCallback? onAddExpense;

  static Future<bool?> show(
    BuildContext context, {
    required String tripId,
    VoidCallback? onAddExpense,
  }) {
    return showAppBottomSheet<bool>(
      context: context,
      builder: (context) =>
          ManageMemorySheet(tripId: tripId, onAddExpense: onAddExpense),
    );
  }

  @override
  ConsumerState<ManageMemorySheet> createState() => _ManageMemorySheetState();
}

class _ManageMemorySheetState extends ConsumerState<ManageMemorySheet> {
  late final TextEditingController _name;
  late final TextEditingController _where;

  /// Picked from the suggestions while [_where] still reads as it.
  Place? _place;
  var _deleteArmed = false;
  List<PhotoEntity>? _photos;
  int? _noteDaysCount;

  /// Whether [_name] holds the trip's name yet — Plan's controller may
  /// still be loading when the sheet opens from Home (#484).
  var _nameFilled = false;

  TripCardEntity? get _trip =>
      ref.read(planControllerProvider(widget.tripId)).value?.trip;

  @override
  void initState() {
    super.initState();
    final name = _trip?.name;
    _name = TextEditingController(text: name ?? '');
    _where = TextEditingController(text: _trip?.destination ?? '');
    _nameFilled = name != null;
    _loadDeleteCounts();
  }

  @override
  void dispose() {
    _name.dispose();
    _where.dispose();
    super.dispose();
  }

  Future<void> _loadDeleteCounts() async {
    final photosResult = await ref
        .read(photoRepositoryProvider)
        .getPhotosForTrip(widget.tripId);
    final notesResult = await ref
        .read(journalNoteRepositoryProvider)
        .getNotesForTrip(widget.tripId);
    if (!mounted) return;
    setState(() {
      _photos = photosResult.fold((_) => const [], (photos) => photos);
      _noteDaysCount = notesResult.fold((_) => 0, (notes) => notes.length);
    });
  }

  Future<void> _rename() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    try {
      await runRenameMemory(ref: ref, tripId: widget.tripId, name: name);
    } catch (_) {
      // Surfaced via the mutation error listener below.
    }
  }

  /// Saves "where": the picked place, else the text when it names a
  /// listed place exactly, else free text with no country (#487).
  Future<void> _saveWhere() async {
    final text = _where.text.trim();
    if (text == (_trip?.destination ?? '') && _place == null) return;
    final place =
        _place ??
        (text.isEmpty
            ? null
            : ref.read(placeIndexProvider).value?.exactMatch(text));
    try {
      await runChangePlace(
        ref: ref,
        tripId: widget.tripId,
        destination: text,
        place: place == null ? null : TripPlace.fromPlace(place),
      );
    } catch (_) {
      // Surfaced via the mutation error listener below.
      return;
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
  }

  Future<void> _changeCover(String coverId) async {
    try {
      await runChangeCover(
        ref: ref,
        tripId: widget.tripId,
        coverImagePath: assetCoverImagePath(coverId),
      );
    } catch (_) {
      // Surfaced via the mutation error listener below.
    }
  }

  /// One of the memory's own photos as the cover (#484).
  Future<void> _choosePhotoCover(String storagePath) async {
    try {
      await runChangeCover(
        ref: ref,
        tripId: widget.tripId,
        coverImagePath: storagePath,
      );
    } catch (_) {
      // Surfaced via the mutation error listener below.
    }
  }

  void _addExpense() {
    final onAddExpense = widget.onAddExpense;
    if (onAddExpense == null) return;
    Navigator.of(context).pop();
    onAddExpense();
  }

  Future<void> _uploadCover(Uint8List bytes) async {
    try {
      await runUploadCover(ref: ref, tripId: widget.tripId, bytes: bytes);
    } catch (_) {
      // Surfaced via the mutation error listener below.
    }
  }

  Future<void> _tapDelete() async {
    if (!_deleteArmed) {
      setState(() => _deleteArmed = true);
      return;
    }
    try {
      await runDeleteMemory(ref: ref, tripId: widget.tripId);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    for (final mutation in [
      renameMemoryMutation,
      changeCoverMutation,
      changeVibesMutation,
      changePlaceMutation,
      previewMemoryDatesMutation,
      editMemoryDatesMutation,
      deleteMemoryMutation,
    ]) {
      ref.listen<MutationState<dynamic>>(mutation, (previous, next) {
        if (next is MutationError) {
          showErrorSnackbar(
            context,
            message: presentationFailureMessage(next.error, context.l10n),
          );
        }
      });
    }

    final trip = ref.watch(planControllerProvider(widget.tripId)).value?.trip;
    if (!_nameFilled && trip != null) {
      _name.text = trip.name;
      _where.text = trip.destination ?? '';
      _nameFilled = true;
    }
    final isDeleting = ref.watch(deleteMemoryMutation) is MutationPending;
    final isKept = trip?.isKeptForever ?? false;
    final isPast = trip?.status == TripStatus.finished;
    final photos = _photos ?? const <PhotoEntity>[];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.manage_title,
                  style: AppTypography.screenTitle.copyWith(fontSize: 21),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.common_done),
              ),
            ],
          ),
          if (widget.onAddExpense != null) ...[
            const SizedBox(height: AppSpacing.base),
            OutlinedButton.icon(
              key: const Key('memory-sheet-add-expense'),
              onPressed: isDeleting ? null : _addExpense,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: Text(l10n.expense_addExpense),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          CreateMemoryField(
            label: l10n.manage_nameLabel,
            controller: _name,
            trailing: TextButton(
              onPressed: _rename,
              child: Text(l10n.manage_rename),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PlaceSuggestField(
            key: const Key('manage-where'),
            label: l10n.trip_whereLabel,
            controller: _where,
            onPicked: (place) => _place = place,
            hintText: l10n.trip_whereHint,
            trailing: TextButton(
              onPressed: _saveWhere,
              child: Text(l10n.common_save),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (trip != null && isKept)
            _KeptFilmLocked(trip: trip)
          else if (trip != null) ...[
            EditMemoryDatesSection(tripId: widget.tripId, guardContent: isPast),
            const SizedBox(height: AppSpacing.lg),
            EditMemoryVibesSection(tripId: widget.tripId),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.manage_cover.toUpperCase(),
            style: AppTypography.mono.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: AppSpacing.sm),
          CoverThumbnailStrip(
            selectedCoverId: coverIdFromPath(trip?.coverImagePath),
            onSelect: _changeCover,
            onUploadCustom: _uploadCover,
          ),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            MemoryPhotoCoverStrip(
              photos: photos,
              selectedPath: trip?.coverImagePath,
              onSelect: _choosePhotoCover,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isDeleting ? null : _tapDelete,
              style: ElevatedButton.styleFrom(
                backgroundColor: _deleteArmed
                    ? AppColors.accentCoral
                    : AppColors.tint(AppColors.accentCoral, .1),
                foregroundColor: _deleteArmed
                    ? AppColors.background
                    : AppColors.accentCoral,
                side: _deleteArmed
                    ? null
                    : BorderSide(
                        color: AppColors.tint(AppColors.accentCoral, .35),
                      ),
                minimumSize: const Size.fromHeight(48),
              ),
              child: isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _deleteArmed
                          ? l10n.trip_deleteConfirm
                          : l10n.trip_deleteTitle,
                    ),
            ),
          ),
          if (_deleteArmed) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.trip_deleteConsequence(
                l10n.common_photoCount(photos.length),
                l10n.trip_noteDays(_noteDaysCount ?? 0),
              ),
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(letterSpacing: 0),
            ),
          ],
        ],
      ),
    );
  }
}

/// A kept film's vibes and dates, read-only, and why (#484).
class _KeptFilmLocked extends StatelessWidget {
  const _KeptFilmLocked({required this.trip});

  final TripCardEntity trip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final start = trip.startDate;
    final end = trip.endDate;
    final format = DateFormat('d MMM y', l10n.localeName);
    final facts = [
      if (start != null && end != null)
        '${format.format(start)} – ${format.format(end)}',
      if (trip.vibes.isNotEmpty)
        trip.vibes.map((v) => vibeLabel(l10n, v)).join(' · '),
    ];
    return Container(
      key: const Key('manage-kept-locked'),
      padding: const EdgeInsets.all(AppSpacing.base),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.surfaceBorder),
        borderRadius: AppRadius.cardRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.lock_outline,
              size: 16,
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final fact in facts)
                  Text(
                    fact,
                    style: AppTypography.chipLabel.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (facts.isNotEmpty) const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.manage_keptLocked,
                  style: AppTypography.caption.copyWith(
                    letterSpacing: 0,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
