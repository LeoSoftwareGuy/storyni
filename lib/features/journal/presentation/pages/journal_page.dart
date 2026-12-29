import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../expense/presentation/expense_sheet/expense_sheet.dart';
import '../../../expense/presentation/providers/expense_providers.dart';
import '../../../subscription/presentation/controllers/second_memory_note_controller.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../../subscription/presentation/widgets/second_memory_note.dart';
import '../../../storyni_director/presentation/ask_for_director.dart';
import '../../../storyni_director/presentation/controllers/storyni_director_controller.dart';
import '../../../wrap_up/presentation/controllers/film_build_controller.dart';
import '../../../wrap_up/presentation/providers/wrap_up_providers.dart';
import '../../../quest/presentation/widgets/manage_memory_sheet.dart';
import '../../../trip/domain/entities/trip_card_entity.dart';
import '../../../trip/presentation/journey/journey_choreography.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/l10n/l10n_dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_icon_button.dart';
import '../../../../core/widgets/glass/glass_pinned_top_bar.dart';
import '../../../../core/widgets/glass/glass_stars_badge.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../../../../core/widgets/async_error_retry_scaffold.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../../core/utils/app_haptics.dart';
import '../../../../core/widgets/sky_time_picker/sky_time_picker.dart';
import '../../../../core/widgets/star_award_toast.dart';
import '../../../analytics/domain/analytics_event.dart';
import '../../../analytics/presentation/controllers/analytics_consent_controller.dart';
import '../../../home/domain/entities/profile_stats_entity.dart';
import '../../../home/presentation/controllers/profile_stats_controller.dart';
import '../../../photo/domain/entities/photo_entity.dart';
import '../../../photo/presentation/mutations/photo_mutations.dart';
import '../../../photo/presentation/pages/photo_view_screen.dart';
import '../../../photo/presentation/widgets/add_photo_sheet.dart';
import '../../domain/entities/journal_note_entity.dart';
import '../../domain/note_time.dart';
import '../controllers/journal_controller.dart';
import '../controllers/journal_state.dart';
import '../mutations/journal_mutations.dart';
import '../../../photo/presentation/widgets/delete_photo_confirm_sheet.dart';
import '../widgets/day_strip.dart';
import '../widgets/journal_action_buttons.dart';
import '../widgets/wrap_up_ask_line.dart';
import '../widgets/timeline/day_timeline_view.dart';
import '../widgets/timeline/empty_day_notebook.dart';
import '../widgets/timeline/fold_away.dart';
import '../widgets/timeline/journal_capture_bar.dart';
import '../widgets/timeline/note_sheets.dart';
import '../widgets/to_do_sheet.dart';
import '../note_composer.dart';

class JournalPage extends ConsumerWidget {
  const JournalPage({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void showFailure(
      MutationState<dynamic>? previous,
      MutationState<dynamic> next,
    ) {
      if (next is MutationError) {
        showErrorSnackbar(
          context,
          message: presentationFailureMessage(next.error, context.l10n),
        );
      }
    }

    ref.listen<MutationState<dynamic>>(createNoteMutation, showFailure);
    ref.listen<MutationState<dynamic>>(updateNoteMutation, showFailure);
    ref.listen<MutationState<dynamic>>(deleteNoteMutation, showFailure);
    ref.listen<MutationState<dynamic>>(setNoteTimeMutation, showFailure);
    ref.listen<MutationState<dynamic>>(setPhotoTimeMutation, showFailure);
    // Covers a failed delete of a day's last photo — the viewer has already
    // closed by then, so it can't show the error itself (#165).
    ref.listen<MutationState<void>>(deletePhotoMutation, (previous, next) {
      if (next is MutationError) {
        showErrorSnackbar(
          context,
          message: presentationFailureMessage(next.error, context.l10n),
        );
      }
    });

    final journalAsync = ref.watch(journalControllerProvider(tripId));
    // Transient: a stats-fetch failure shouldn't block the whole Journal
    // screen (guidelines doc 03) — falls back to zero until it resolves,
    // same fallback Home's header uses (#77).
    final stars =
        (ref.watch(profileStatsControllerProvider).value ??
                const ProfileStatsEntity.zero())
            .stars;

    return Scaffold(
      body: journalAsync.when(
        loading: () => GlassPinnedTopBar(
          bar: _journalTopBar(context),
          child: const Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => GlassPinnedTopBar(
          bar: _journalTopBar(context),
          child: AsyncErrorRetryScaffold(
            message: presentationFailureMessage(error, context.l10n),
            onRetry: () => ref.invalidate(journalControllerProvider(tripId)),
          ),
        ),
        data: (state) => _JournalContent(
          tripId: tripId,
          state: state,
          stars: stars,
        ),
      ),
    );
  }
}

/// Back, the JOURNAL title and [right], in every state of the page.
GlassTopBar _journalTopBar(BuildContext context, {Widget? right}) =>
    GlassTopBar(
      left: GlassIconButton.back(
        semanticLabel: context.l10n.common_back,
        onPressed: () => context.pop(),
      ),
      title: context.l10n.journal_eyebrow,
      right: right,
    );

class _JournalContent extends ConsumerStatefulWidget {
  const _JournalContent({
    required this.tripId,
    required this.state,
    required this.stars,
  });

  final String tripId;
  final JournalState state;
  final int stars;

  @override
  ConsumerState<_JournalContent> createState() => _JournalContentState();
}

class _JournalContentState extends ConsumerState<_JournalContent> {
  String? _freshNoteId;

  /// Notes folding away after a confirmed delete (#407).
  final _leavingNoteIds = <String>{};
  final _leavingPhotoIds = <String>{};
  Timer? _freshTimer;
  final _freshKey = GlobalKey();

  String get _tripId => widget.tripId;

  /// A Film tap still looking whether it needs the Storyni Director.
  bool _openingFilm = false;
  JournalState get _state => widget.state;

  @override
  void dispose() {
    _freshTimer?.cancel();
    super.dispose();
  }

  /// The same edit sheet the Home long-press used to open (#484, #486):
  /// name, cover, vibes and dates (guarded), plus Add expense.
  Future<void> _openEditSheet() async {
    final deleted = await ManageMemorySheet.show(
      context,
      tripId: _tripId,
      onAddExpense: _addExpense,
    );
    if (!mounted) return;
    if (deleted == true) {
      context.goNamed(RouteNames.home);
      return;
    }
    ref.invalidate(journalControllerProvider(_tripId));
  }

  Future<void> _addExpense() async {
    final result = await ref.read(expenseRepositoryProvider).getSummaries();
    if (!mounted) return;
    result.fold(
      (failure) => showErrorSnackbar(
        context,
        message: presentationFailureMessage(failure, context.l10n),
      ),
      (summaries) =>
          ExpenseSheet.show(context, trips: summaries, initialTripId: _tripId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    final notifier = ref.read(journalControllerProvider(_tripId).notifier);
    final currentDay = state.currentDayDate;
    final isEmptyDay =
        currentDay != null &&
        !state.isDayLocked(currentDay) &&
        state.isDayEmpty(currentDay);
    final showsCapsule =
        currentDay != null && !isEmptyDay && !state.isDayLocked(currentDay);

    // A past memory whose film isn't kept is edited from here, in the
    // stars' place (#575); its stars stay on Home's header and the Profile.
    final isEditable =
        state.trip.status == TripStatus.finished && !state.trip.isKeptForever;

    // Read ahead, so a Film tap knows at once whether to ask (#672).
    if (state.showsFilmEntry) {
      ref.listen(storyniDirectorControllerProvider, (_, _) {});
    }

    return GlassPinnedTopBar(
      bar: _journalTopBar(
        context,
        right: isEditable
            ? GlassIconButton.more(
                key: const Key('journal-edit-memory'),
                semanticLabel: context.l10n.journal_editMemory,
                onPressed: _openEditSheet,
              )
            : GlassStarsBadge(
                key: const Key('journal-stars-badge'),
                stars: widget.stars,
                onTap: () => context.pushNamed(
                  RouteNames.tripBonusTasks,
                  pathParameters: {'tripId': _tripId},
                ),
              ),
      ),
      bottomBar: showsCapsule
          ? JournalCaptureBar(
              onPhotoTap: () => _addPhoto(currentDay),
              onNoteTap: () => _newNote(currentDay),
              onFilmTap: state.showsFilmEntry
                  ? () => unawaited(_openFilm(state))
                  : null,
              isFilmKept: state.trip.isKeptForever,
              isFilmDimmed: !state.trip.isKeptForever && !state.wrapReady,
              isFilmPreview:
                  state.showsFilmEntry &&
                  !state.trip.isKeptForever &&
                  (ref.watch(filmIsPreviewProvider(_tripId)).value ?? false),
              // A build carrying on after its screen was closed (#618).
              isFilmMaking: ref
                  .watch(filmBuildControllerProvider(_tripId))
                  .isBuilding,
            )
          : null,
      child: ListView(
        key: const Key('journal-content-list'),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.base,
          GlassTopBar.heightOf(context) + AppSpacing.lg,
          AppSpacing.base,
          showsCapsule
              ? JournalCaptureBar.scrollPadding(context)
              : MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
        ),
        children: [
          if (!state.hasDateRange || currentDay == null)
            const _NoDatesYet()
          else ...[
            DayStrip(
              days: state.dayDates,
              selectedDay: currentDay,
              thumbnailForDay: state.thumbnailForDay,
              onSelect: notifier.selectDay,
              isDayLocked: state.isDayLocked,
              isDayEmpty: state.isDayEmpty,
            ),
            const SizedBox(height: AppSpacing.base),
            if (ref.watch(secondMemoryNoteControllerProvider).value ??
                false) ...[
              SecondMemoryNote(onDismiss: _dismissSecondMemoryNote),
              const SizedBox(height: AppSpacing.base),
            ],
            if (isEmptyDay)
              EmptyDayNotebook(
                stamp: noteDayStamp(context, state, currentDay),
                weekday: _capitalised(
                  L10nDates.weekday(
                    context.l10n.localeName,
                  ).format(currentDay),
                ),
                onWrite: () => _newNote(currentDay),
                onAddPhoto: () => _addPhoto(currentDay),
              )
            else ...[
              _DayHeading(state: state, day: currentDay),
              const SizedBox(height: AppSpacing.lg),
              DayTimelineView(
                key: ValueKey(currentDay),
                day: currentDay,
                photos: state.photosForCurrentDay,
                notes: state.notesForCurrentDay,
                allPhotos: state.photos,
                onPhotoTap: _openPhoto,
                onNoteLongPress: _noteActions,
                onPhotoLongPress: _photoActions,
                onNoteSwipeDelete: _confirmDelete,
                leavingNoteIds: _leavingNoteIds,
                leavingPhotoIds: _leavingPhotoIds,
                freshNoteId: _freshNoteId,
                freshNoteKey: _freshKey,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            JournalActionButtons(
              onToDoTap: () => ToDoSheet.show(
                context,
                tripId: _tripId,
                dayDate: currentDay,
              ),
              state: state,
            ),
          ],
        ],
      ),
    );
  }

  /// Got it on the second-memory card: memory creation's whoosh and light
  /// tap as it goes (#611). The same player, so the same rules: the silent
  /// switch mutes it and it never interrupts other audio.
  void _dismissSecondMemoryNote() {
    AppHaptics.light();
    unawaited(ref.read(journeyChoreographyProvider).whoosh.play());
    unawaited(ref.read(secondMemoryNoteControllerProvider.notifier).dismiss());
  }

  /// The capture bar's Film action (#577): the existing wrap-up player.
  /// A memory still under the content minimum gets the same ask line as the
  /// locked "View wrap-up" button. A memory's first film needs the Storyni
  /// Director (#672): while it's off, the Turn on sheet comes first.
  Future<void> _openFilm(JournalState state) async {
    if (!_openingFilm) unawaited(_trackFilmTap(state));
    if (!state.trip.isKeptForever && !state.wrapReady) {
      final askLine = wrapUpAskLine(context.l10n, state);
      if (askLine != null) showAppSnackbar(context, askLine);
      return;
    }
    if (_openingFilm) return;
    _openingFilm = true;
    try {
      if (!state.trip.isKeptForever && await _filmNeedsDirector()) {
        if (!mounted || !await askForDirector(context, ref)) return;
      }
    } finally {
      _openingFilm = false;
    }
    if (!mounted) return;
    unawaited(
      context.pushNamed(
        RouteNames.tripWrapUp,
        pathParameters: {'tripId': _tripId},
      ),
    );
  }

  Future<void> _trackFilmTap(JournalState state) async {
    final analytics = ref.read(analyticsConsentControllerProvider.notifier);
    if (!analytics.isOn) return;
    final isFirst = await ref
        .read(filmAccessRepositoryProvider)
        .isFirstFilm(_tripId);
    analytics.track(AnalyticsEvent.filmButtonTapped, {
      AnalyticsProperty.isReady: state.trip.isKeptForever || state.wrapReady,
      AnalyticsProperty.isFirstFilm: ?isFirst.toNullable(),
    });
  }

  /// The Storyni Director is off and this memory has no film yet. A film
  /// already made plays whatever the setting. What can't be read (offline)
  /// is left to the player: the server refuses, and it asks then.
  Future<bool> _filmNeedsDirector() async {
    final isOn = await ref
        .read(storyniDirectorControllerProvider.notifier)
        .isOn();
    if (isOn ?? true) return false;
    final hasFilm = await ref.read(wrapUpRepositoryProvider).hasFilm(_tripId);
    return !hasFilm.getOrElse((_) => true);
  }

  void _addPhoto(DateTime day) => AddPhotoSheet.show(
    context,
    tripId: _tripId,
    dayDate: day,
    memoryStart: _state.trip.startDate,
    memoryEnd: _state.trip.endDate,
  );

  void _openPhoto(PhotoEntity photo) =>
      PhotoViewScreen.show(context, tripId: _tripId, photoId: photo.id);

  /// Long-press on a timeline photo (#424): the photo sheet, then the
  /// confirm sheet.
  Future<void> _photoActions(PhotoEntity photo) async {
    final action = await PhotoActionsSheet.show(
      context,
      photo: photo,
      use24h: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    if (!mounted) return;
    switch (action) {
      case PhotoAction.delete:
        // The photo view's own confirmation sheet (Leo, #577).
        final confirmed = await DeletePhotoConfirmSheet.confirm(
          context,
          photo: photo,
          dayNumber: _dayNumberOf(photo),
          hasNote: _state.notes.any((n) => n.photoId == photo.id),
          inKeptFilm: _state.trip.isKeptForever,
        );
        if (confirmed && mounted) _deletePhoto(photo);
      case null:
        break;
    }
  }

  int _dayNumberOf(PhotoEntity photo) {
    final start = _state.trip.startDate;
    final day = photo.dayDate;
    if (start == null || day == null) return 1;
    return day.difference(start).inDays + 1;
  }

  /// The tile folds away first, as a deleted note does (#407); then the
  /// photo goes and the toast shows.
  void _deletePhoto(PhotoEntity photo) {
    if (!_leavingPhotoIds.add(photo.id)) return;
    final fold = FoldAway.durationFor(context);
    setState(() {});
    unawaited(
      // Failures put the photo back and surface via the listener.
      runDeletePhoto(
        ref: ref,
        tripId: _tripId,
        photo: photo,
        foldFor: fold,
      ).then((_) {}, onError: (Object _) {}),
    );
    Timer(fold, () {
      if (!mounted) return;
      showStarToast(context, context.l10n.timeline_photoDeleted);
      setState(() => _leavingPhotoIds.remove(photo.id));
    });
  }

  Future<void> _newNote(DateTime selectedDay) async {
    final note = await composeNewNote(
      context,
      ref,
      tripId: _tripId,
      selectedDay: selectedDay,
    );
    if (note == null || !mounted) return;
    final notifier = ref.read(journalControllerProvider(_tripId).notifier);
    if (ref.read(journalControllerProvider(_tripId)).value?.currentDayDate !=
        note.dayDate) {
      notifier.selectDay(note.dayDate);
    }
    _markFresh(note.id);
  }

  void _markFresh(String noteId) {
    _freshTimer?.cancel();
    setState(() => _freshNoteId = noteId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _freshKey.currentContext;
      if (target == null || !target.mounted) return;
      // Its slot ends up ~250px from the top, then opens (spec §7).
      final viewport = Scrollable.maybeOf(target)?.position.viewportDimension;
      // The list starts at the screen's top, behind the status bar (#663).
      final top =
          MediaQuery.paddingOf(context).top + AppMotion.noteScrollTarget;
      Scrollable.ensureVisible(
        target,
        alignment: viewport == null || viewport <= 0
            ? .5
            : (top / viewport).clamp(0.0, 1.0),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.noteScrollDuration,
        curve: AppMotion.noteCurve,
      );
    });
    _freshTimer = Timer(AppMotion.noteFreshFor, () {
      if (mounted) setState(() => _freshNoteId = null);
    });
  }

  Future<void> _noteActions(JournalNoteEntity note) async {
    final action = await NoteActionsSheet.show(
      context,
      note: note,
      use24h: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    if (!mounted) return;
    switch (action) {
      case NoteAction.edit:
        await _editNote(note);
      case NoteAction.delete:
        await _confirmDelete(note);
      case NoteAction.editTime:
        await _editTime(note);
      case null:
        break;
    }
  }

  /// "Edit time" (#468): when the note happened, on its own day. A
  /// backfilled note then shows that time in its place, and the films
  /// read it as a real time.
  Future<void> _editTime(JournalNoteEntity note) async {
    final local = note.localTakenAt;
    final result = await showSkyTimePicker(
      context,
      use: TimePickerUse.note,
      initial: note.isBackfilled
          ? const TimeOfDay(hour: 12, minute: 0)
          : TimeOfDay(hour: local.hour, minute: local.minute),
      itemTitle: note.content.split('\n').first,
    );
    final picked = result?.time;
    if (picked == null || !mounted) return;
    final offset = noteOffsetForDay(
      day: note.dayDate,
      photos: _state.photos,
      zone: _state.trip.timeZone,
      fallbackMinutes: DateTime.now().timeZoneOffset.inMinutes,
    );
    unawaited(
      // Failures surface via the setNoteTimeMutation listener.
      runSetNoteTime(
        ref: ref,
        tripId: _tripId,
        noteId: note.id,
        takenAt: noteInstantOn(
          day: note.dayDate,
          hour: picked.hour,
          minute: picked.minute,
          offsetMinutes: offset,
        ),
        utcOffsetMinutes: offset,
      ).then((_) {}, onError: (Object _) {}),
    );
  }

  /// The note page on one note; its time and day stay. Clearing it and
  /// confirming deletes it (#276).
  Future<void> _editNote(JournalNoteEntity note) async {
    final l10n = context.l10n;
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final dictated = ValueNotifier(note.dictated);
    final photo = note.photoId == null
        ? null
        : _state.photos.where((p) => p.id == note.photoId).firstOrNull;
    final draft = await pushNotePage(
      context,
      state: _state,
      day: note.dayDate,
      stamp:
          '${noteDayStamp(context, _state, note.dayDate)} · '
          '${l10n.note_stampEdit(L10nDates.clock(l10n.localeName, use24h: use24h).format(note.localTakenAt))}',
      existingText: note.content,
      inKeptFilm: _state.trip.isKeptForever,
      dictated: dictated,
      onPhoto: photo == null ? null : notePhotoAttachment(context, photo),
    );
    final wasDictated = dictated.value;
    dictated.dispose();
    if (draft == null || !mounted) return;
    final content = draft.trim();
    if (content == note.content.trim()) return;
    if (content.isEmpty) {
      // The note page already asked (#276).
      _delete(note);
      return;
    }
    showStarToast(context, l10n.timeline_noteUpdated);
    unawaited(
      // Failures surface via the updateNoteMutation listener.
      runUpdateNote(
        ref: ref,
        tripId: _tripId,
        noteId: note.id,
        content: content,
        dictated: wasDictated,
      ).then((_) {}, onError: (Object _) {}),
    );
  }

  Future<void> _confirmDelete(JournalNoteEntity note) async {
    final time = L10nDates.clock(
      context.l10n.localeName,
      use24h: MediaQuery.alwaysUse24HourFormatOf(context),
    ).format(note.localTakenAt);
    final confirmed = await DeleteNoteSheet.confirm(
      context,
      time: time,
      inKeptFilm: _state.trip.isKeptForever,
    );
    if (confirmed && mounted) _delete(note);
  }

  /// The card folds away first (#407, spec §7); then the note goes and the
  /// toast shows.
  void _delete(JournalNoteEntity note) {
    if (!_leavingNoteIds.add(note.id)) return;
    final fold = FoldAway.durationFor(context);
    setState(() {});
    unawaited(
      // Failures put the note back and surface via the listener.
      runDeleteNote(
        ref: ref,
        tripId: _tripId,
        noteId: note.id,
        foldFor: fold,
      ).then((_) {}, onError: (Object _) {}),
    );
    Timer(fold, () {
      if (!mounted) return;
      showStarToast(context, context.l10n.timeline_noteDeleted);
      // The note has just left the state; it no longer needs the flag.
      setState(() => _leavingNoteIds.remove(note.id));
    });
  }
}

String _capitalised(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "Day 2 · Amsterdam" and "Thu 23 Oct · 6 photos · 3 notes" (spec §4).
class _DayHeading extends StatelessWidget {
  const _DayHeading({required this.state, required this.day});

  final JournalState state;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final photos = state.photosForDay(day).length;
    final notes = state.notesForDay(day).length;
    final subtitle = [
      L10nDates.weekdayDayMonth(l10n.localeName).format(day),
      if (photos > 0) l10n.timeline_photoCount(photos),
      if (notes > 0) l10n.timeline_noteCount(notes),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          state.isSingleDay
              ? state.trip.name
              : l10n.journal_dayTitle(
                  state.currentDayNumber ?? 1,
                  state.trip.name,
                ),
          style: AppTypography.screenTitle.copyWith(fontSize: 26),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          key: const Key('journal-day-subtitle'),
          style: AppTypography.timelineMeta.copyWith(fontSize: 12),
        ),
      ],
    );
  }
}

class _NoDatesYet extends StatelessWidget {
  const _NoDatesYet();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
      child: Column(
        children: [
          const Icon(
            Icons.auto_stories_outlined,
            color: AppColors.textTertiary,
            size: 40,
          ),
          const SizedBox(height: AppSpacing.base),
          Text(
            context.l10n.journal_noDates,
            textAlign: TextAlign.center,
            style: AppTypography.chipLabel.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
