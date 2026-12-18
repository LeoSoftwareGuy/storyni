import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/l10n/l10n_dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../../core/widgets/star_award_toast.dart';
import '../../../journal/domain/entities/journal_note_entity.dart';
import '../../../journal/presentation/controllers/journal_controller.dart';
import '../../../journal/presentation/controllers/journal_state.dart';
import '../../../journal/presentation/mutations/journal_mutations.dart';
import '../../../journal/presentation/note_composer.dart';
import '../../domain/entities/photo_entity.dart';
import '../mutations/photo_mutations.dart';
import '../photo_time_editor.dart';
import '../widgets/delete_photo_confirm_sheet.dart';
import '../widgets/film_toggle.dart';
import '../widgets/photo_note_card.dart';
import '../widgets/photo_note_editor.dart';
import '../widgets/photo_time_row.dart';
import '../widgets/storage_photo_image.dart';

const _pageDuration = Duration(milliseconds: 220);
const _pageCurve = Cubic(.2, .8, .2, 1);
const _editorFade = Duration(milliseconds: 180);

/// Below this height the details panel uses its small-phone values.
const _smallScreenHeight = 700.0;

/// The photo view (#577, `docs/design/journal-photo-view/`): a full screen
/// over the Journal, opened by tapping a day's photo. The top bar has Close,
/// a ‹ n / N › cluster and Delete; the photo fills the space above the
/// details panel (time, "Show in the film" / "Don't show", the note) with
/// no control over it. Photos come from the memory's Journal state, so a
/// changed time re-sorts the day and the same photo stays open.
class PhotoViewScreen extends ConsumerStatefulWidget {
  const PhotoViewScreen({
    required this.tripId,
    required this.photoId,
    super.key,
  });

  final String tripId;

  /// The photo to open at; its day is the set swiped through.
  final String photoId;

  static Future<void> show(
    BuildContext context, {
    required String tripId,
    required String photoId,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.transparent,
        transitionDuration: Duration(milliseconds: reduceMotion ? 150 : 220),
        reverseTransitionDuration: Duration(
          milliseconds: reduceMotion ? 150 : 220,
        ),
        pageBuilder: (_, _, _) =>
            PhotoViewScreen(tripId: tripId, photoId: photoId),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(parent: animation, curve: _pageCurve);
          return FadeTransition(
            opacity: curved,
            child: reduceMotion
                ? child
                : ScaleTransition(
                    scale: Tween<double>(begin: .96, end: 1).animate(curved),
                    child: child,
                  ),
          );
        },
      ),
    );
  }

  @override
  ConsumerState<PhotoViewScreen> createState() => _PhotoViewScreenState();
}

class _PhotoViewScreenState extends ConsumerState<PhotoViewScreen> {
  late String _currentId = widget.photoId;
  PageController? _pager;
  bool _isEditingNote = false;

  /// The note the editor is on; null while it writes a new one.
  String? _editingNoteId;

  /// The day's photos as last built, for the pager's callbacks.
  List<PhotoEntity> _dayPhotos = const [];

  @override
  void dispose() {
    _pager?.dispose();
    super.dispose();
  }

  JournalState? get _state =>
      ref.read(journalControllerProvider(widget.tripId)).value;

  void _goTo(int index) {
    final pager = _pager;
    if (pager == null || index < 0 || index >= _dayPhotos.length) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    unawaited(
      pager.animateToPage(
        index,
        duration: reduceMotion ? Duration.zero : _pageDuration,
        curve: _pageCurve,
      ),
    );
  }

  void _onPageChanged(int index) {
    if (index < 0 || index >= _dayPhotos.length) return;
    final id = _dayPhotos[index].id;
    if (id == _currentId) return;
    // A selection tick on every change (spec §2).
    unawaited(HapticFeedback.selectionClick());
    setState(() => _currentId = id);
  }

  Future<void> _fail(Object error) async {
    if (!mounted) return;
    showErrorSnackbar(
      context,
      message: presentationFailureMessage(error, context.l10n),
    );
  }

  Future<void> _editTime(PhotoEntity photo) async {
    final state = _state;
    if (state == null) return;
    try {
      await editPhotoTime(
        context,
        ref,
        tripId: widget.tripId,
        photo: photo,
        state: state,
      );
    } on Object catch (error) {
      await _fail(error);
    }
  }

  Future<void> _setInFilm(PhotoEntity photo, bool inFilm) async {
    try {
      await runSetInFilm(
        ref: ref,
        tripId: widget.tripId,
        photo: photo,
        inFilm: inFilm,
      );
    } on Object catch (error) {
      await _fail(error);
    }
  }

  /// Every note on the photo, by time: all of them show and each edits on
  /// its own (Leo, #577: never hide a user's notes).
  List<JournalNoteEntity> _notesOf(JournalState state, PhotoEntity photo) {
    return state.notes.where((n) => n.photoId == photo.id).toList()
      ..sort((a, b) => a.takenAt.compareTo(b.takenAt));
  }

  void _editNote(String? noteId) => setState(() {
    _editingNoteId = noteId;
    _isEditingNote = true;
  });

  /// Saves the editor's text; false when the save failed (the editor stays
  /// open with its draft). An empty text deletes the note, or just closes.
  Future<bool> _saveNote(PhotoEntity photo, String text) async {
    final state = _state;
    if (state == null) return false;
    final existing = _notesOf(
      state,
      photo,
    ).where((n) => n.id == _editingNoteId).firstOrNull;
    try {
      if (text.isEmpty) {
        if (existing != null) {
          await runDeleteNote(
            ref: ref,
            tripId: widget.tripId,
            noteId: existing.id,
          );
        }
      } else if (existing != null) {
        await runUpdateNote(
          ref: ref,
          tripId: widget.tripId,
          noteId: existing.id,
          content: text,
          dictated: existing.dictated,
        );
      } else {
        final saved = await saveNewNoteOnPhoto(
          ref,
          tripId: widget.tripId,
          selectedDay: photo.dayDate!,
          content: text,
          photoId: photo.id,
        );
        if (mounted) {
          showStarToast(
            context,
            saved.earnsStar
                ? context.l10n.toast_noteSaved
                : context.l10n.timeline_noteSavedNoStar,
          );
        }
      }
    } on Object {
      return false;
    }
    if (!mounted) return true;
    unawaited(HapticFeedback.lightImpact());
    setState(() => _isEditingNote = false);
    return true;
  }

  Future<void> _delete(PhotoEntity photo, JournalState state) async {
    final dayNumber = _dayNumber(state, photo);
    final confirmed = await DeletePhotoConfirmSheet.confirm(
      context,
      photo: photo,
      dayNumber: dayNumber,
      hasNote: _notesOf(state, photo).isNotEmpty,
    );
    if (!confirmed || !mounted) return;
    final index = _dayPhotos.indexWhere((p) => p.id == photo.id);
    final others = [
      for (final p in _dayPhotos)
        if (p.id != photo.id) p,
    ];
    if (others.isEmpty) {
      unawaited(HapticFeedback.heavyImpact());
      Navigator.of(context).pop();
    } else {
      // The next photo, or the previous when it was the last (spec §1).
      _currentId = others[index.clamp(0, others.length - 1)].id;
    }
    unawaited(HapticFeedback.heavyImpact());
    try {
      await runDeletePhoto(ref: ref, tripId: widget.tripId, photo: photo);
    } on Object catch (error) {
      await _fail(error);
    }
  }

  int _dayNumber(JournalState state, PhotoEntity photo) {
    final start = state.trip.startDate;
    final day = photo.dayDate;
    if (start == null || day == null) return 1;
    return day.difference(start).inDays + 1;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(journalControllerProvider(widget.tripId)).value;
    final photo = state?.photos
        .where((p) => p.id == _currentId)
        .cast<PhotoEntity?>()
        .firstOrNull;
    if (state == null || photo == null) {
      // The photo is gone (deleted from elsewhere): nothing left to show.
      if (state != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        });
      }
      return const Scaffold(backgroundColor: AppColors.filmBackground);
    }
    final day = photo.dayDate;
    _dayPhotos = day == null ? [photo] : state.photosForDay(day);
    final index = _dayPhotos.indexWhere((p) => p.id == photo.id);
    _pager ??= PageController(initialPage: index);
    // Keep the same photo open when its time re-sorts the day (spec §2).
    final pager = _pager!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !pager.hasClients || pager.page == null) return;
      final shown = pager.page!.round();
      final isDragging = (pager.page! - shown).abs() > .001;
      if (!isDragging && shown != index) pager.jumpToPage(index);
    });
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final isSmall = MediaQuery.sizeOf(context).height < _smallScreenHeight;
    final notes = _notesOf(state, photo);
    final editing = notes.where((n) => n.id == _editingNoteId).firstOrNull;
    return Scaffold(
      backgroundColor: AppColors.filmBackground,
      resizeToAvoidBottomInset: true,
      body: AnimatedSwitcher(
        duration: _editorFade,
        child: _isEditingNote
            ? PhotoNoteEditor(
                key: const Key('photo-note-editor'),
                photo: photo,
                initialText: editing?.content ?? '',
                dayStamp: noteDayStamp(
                  context,
                  state,
                  photo.dayDate!,
                ).toUpperCase(),
                timeLabel: photo.isAddedLater
                    ? context.l10n.photo_addedLater
                    : L10nDates.clock(
                        context.l10n.localeName,
                        use24h: use24h,
                      ).format(photo.localTime),
                onCancel: () => setState(() => _isEditingNote = false),
                onDone: (text) => _saveNote(photo, text),
              )
            : SafeArea(
                key: const Key('photo-view'),
                child: Column(
                  children: [
                    _TopBar(
                      index: index,
                      total: _dayPhotos.length,
                      onClose: () => Navigator.of(context).pop(),
                      onPrevious: index > 0 ? () => _goTo(index - 1) : null,
                      onNext: index < _dayPhotos.length - 1
                          ? () => _goTo(index + 1)
                          : null,
                      onDelete: () => _delete(photo, state),
                    ),
                    Expanded(
                      child: PageView.builder(
                        key: const Key('photo-view-pager'),
                        controller: pager,
                        itemCount: _dayPhotos.length,
                        onPageChanged: _onPageChanged,
                        itemBuilder: (context, i) => _PhotoPage(
                          photo: _dayPhotos[i],
                          isDimmed: !_dayPhotos[i].inFilm,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: SizedBox(
                        height: isSmall ? 236 : 262,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PhotoTimeRow(
                              photo: photo,
                              use24h: use24h,
                              onTap: () => _editTime(photo),
                            ),
                            SizedBox(height: isSmall ? 8 : 10),
                            FilmToggle(
                              inFilm: photo.inFilm,
                              onChanged: (v) => _setInFilm(photo, v),
                            ),
                            SizedBox(height: isSmall ? 8 : 10),
                            Expanded(
                              child: ListView(
                                key: const Key('photo-notes-list'),
                                padding: EdgeInsets.zero,
                                children: [
                                  for (final n in notes)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 8,
                                      ),
                                      child: PhotoNoteCard(
                                        key: Key('photo-note-${n.id}'),
                                        note: n.content,
                                        maxLines: isSmall ? 2 : 3,
                                        onTap: () => _editNote(n.id),
                                      ),
                                    ),
                                  // Always a way to write another.
                                  PhotoNoteCard(
                                    note: null,
                                    maxLines: isSmall ? 2 : 3,
                                    onTap: () => _editNote(null),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.index,
    required this.total,
    required this.onClose,
    required this.onPrevious,
    required this.onNext,
    required this.onDelete,
  });

  final int index;
  final int total;
  final VoidCallback onClose;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
      height: 52,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _RoundButton(
              key: const Key('photo-view-close'),
              icon: Icons.close_rounded,
              iconSize: 19,
              label: l10n.photoView_close,
              onTap: onClose,
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ChevronButton(
                    key: const Key('photo-view-previous'),
                    icon: Icons.chevron_left_rounded,
                    label: l10n.photoView_previous,
                    onTap: onPrevious,
                  ),
                  Semantics(
                    liveRegion: true,
                    label: l10n.photoView_position(index + 1, total),
                    excludeSemantics: true,
                    child: Text(
                      '${index + 1} / $total',
                      key: const Key('photo-view-count'),
                      style: AppTypography.mono.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  _ChevronButton(
                    key: const Key('photo-view-next'),
                    icon: Icons.chevron_right_rounded,
                    label: l10n.photoView_next,
                    onTap: onNext,
                  ),
                ],
              ),
            ),
            _RoundButton(
              key: const Key('photo-view-delete'),
              icon: Icons.delete_outline_rounded,
              iconSize: 19,
              label: l10n.photo_deleteSemantics,
              onTap: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

/// A 44 px round icon button: `raised @ .85`, a 1 px border.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.iconSize,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final double iconSize;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: AppColors.tint(AppColors.sheetRaised, .85),
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 44,
            child: Icon(icon, size: iconSize, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// A 44 × 44 chevron, at .4 when there is no neighbour.
class _ChevronButton extends StatelessWidget {
  const _ChevronButton({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? .4 : 1,
        child: InkResponse(
          onTap: onTap,
          radius: 22,
          child: SizedBox.square(
            dimension: 44,
            child: Icon(icon, size: 24, color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }
}

/// One photo: *contain* within the box, radius 20, a soft shadow, and
/// nothing over it, whatever its orientation. A photo that isn't shown in
/// the film recedes (opacity .6, saturation .6).
class _PhotoPage extends StatelessWidget {
  const _PhotoPage({required this.photo, required this.isDimmed});

  final PhotoEntity photo;
  final bool isDimmed;

  static const _desaturate = ColorFilter.matrix(<double>[
    .6 * .2126 + .4, .6 * .7152, .6 * .0722, 0, 0, //
    .6 * .2126, .6 * .7152 + .4, .6 * .0722, 0, 0, //
    .6 * .2126, .6 * .7152, .6 * .0722 + .4, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final url = photo.imageUrl;
    Widget image = ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: url == null
          ? const SizedBox.square(
              dimension: 160,
              child: ColoredBox(
                color: AppColors.surface,
                child: Icon(
                  Icons.photo_outlined,
                  color: AppColors.textMuted,
                  size: 40,
                ),
              ),
            )
          : StoragePhotoImage(
              url: url,
              storagePath: photo.storagePath,
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
    );
    if (isDimmed) {
      image = Opacity(
        key: const Key('photo-view-dimmed'),
        opacity: .6,
        child: ColorFiltered(colorFilter: _desaturate, child: image),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x80000000),
                offset: Offset(0, 18),
                blurRadius: 40,
              ),
            ],
          ),
          child: image,
        ),
      ),
    );
  }
}
