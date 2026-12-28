import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_inputs.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_text_button.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../../domain/entities/photo_entity.dart';
import 'storage_photo_image.dart';

/// The most a photo's note may hold (#577, spec §2).
const photoNoteMaxLength = 500;

/// The photo view's editor layout (#577, spec §2): Cancel · NOTE · Done, a
/// 56 px thumbnail with the photo's time and day, and a note field that
/// fills the space down to the keyboard (put it in a `Scaffold` with
/// `resizeToAvoidBottomInset: true`, so it stays above it).
///
/// [onDone] saves the trimmed text and returns whether it saved; while it
/// fails the draft stays and "Couldn't save · Retry" shows under the card.
class PhotoNoteEditor extends StatefulWidget {
  const PhotoNoteEditor({
    required this.photo,
    required this.initialText,
    required this.dayStamp,
    required this.timeLabel,
    required this.onCancel,
    required this.onDone,
    super.key,
  });

  final PhotoEntity photo;
  final String initialText;

  /// "DAY 1 · FRI 4 DEC", already uppercase.
  final String dayStamp;

  /// The photo's time, as the time row shows it.
  final String timeLabel;
  final VoidCallback onCancel;
  final Future<bool> Function(String text) onDone;

  @override
  State<PhotoNoteEditor> createState() => _PhotoNoteEditorState();
}

class _PhotoNoteEditorState extends State<PhotoNoteEditor> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  )..addListener(_changed);
  final _focus = FocusNode();
  bool _isSaving = false;
  bool _saveFailed = false;

  int get _length => _controller.text.trim().length;
  bool get _isTooLong => _length > photoNoteMaxLength;

  /// Nothing written and no saved note to clear: nothing for Done to do
  /// (as the paper note editor, #663).
  bool get _canFinish =>
      !_isTooLong &&
      !_isSaving &&
      (_length > 0 || widget.initialText.trim().isNotEmpty);

  void _changed() => setState(() => _saveFailed = false);

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    if (_isTooLong || _isSaving) return;
    setState(() => _isSaving = true);
    final saved = await widget.onDone(_controller.text.trim());
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _saveFailed = !saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasError = _isTooLong || _saveFailed;
    final counter = _isTooLong
        ? l10n.photoView_noteTooLong(_length, photoNoteMaxLength)
        : '$_length / $photoNoteMaxLength';
    return Column(
      children: [
        GlassTopBar(
          left: GlassTextButton(
            key: const Key('photo-note-cancel'),
            label: l10n.common_cancel,
            onPressed: widget.onCancel,
          ),
          title: l10n.photoView_noteTitle,
          right: GlassTextButton(
            key: const Key('photo-note-done'),
            label: l10n.common_done,
            isPrimary: true,
            onPressed: _canFinish ? _done : null,
          ),
        ),
        Expanded(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
              child: _body(l10n, counter, hasError: hasError),
            ),
          ),
        ),
      ],
    );
  }

  Widget _body(
    AppLocalizations l10n,
    String counter, {
    required bool hasError,
  }) {
    final style = AppTypography.photoNoteBody;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 56,
                height: 56,
                child: widget.photo.imageUrl == null
                    ? const ColoredBox(color: AppColors.surface)
                    : StoragePhotoImage(
                        url: widget.photo.imageUrl!,
                        storagePath: widget.photo.storagePath,
                        fit: BoxFit.cover,
                        decodeSize: const Size(168, 168),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.timeLabel,
                    style: AppTypography.serif(
                      fontSize: 20,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.dayStamp,
                    key: const Key('photo-note-stamp'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.mono.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: _Card(
            focusNode: _focus,
            hasError: hasError,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
                  child: TextField(
                    key: const Key('photo-note-field'),
                    controller: _controller,
                    focusNode: _focus,
                    autofocus: true,
                    expands: true,
                    maxLines: null,
                    minLines: null,
                    textAlignVertical: TextAlignVertical.top,
                    textCapitalization: TextCapitalization.sentences,
                    cursorColor: AppColors.primary,
                    style: style,
                    decoration: AppInputs.bare(
                      hintText: l10n.photoView_notePlaceholder,
                      hintStyle: style.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 14,
                  bottom: 10,
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      counter,
                      key: const Key('photo-note-counter'),
                      style: AppTypography.mono.copyWith(
                        fontSize: 10,
                        color: _isTooLong
                            ? AppColors.accentCoral
                            : AppColors.textTertiary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_saveFailed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Text(
                  '${l10n.photoView_noteSaveFailed} · ',
                  key: const Key('photo-note-save-failed'),
                  style: AppTypography.caption.copyWith(
                    fontSize: 11,
                    color: AppColors.accentCoral,
                  ),
                ),
                GestureDetector(
                  key: const Key('photo-note-retry'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _done,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      l10n.common_retry,
                      style: AppTypography.caption.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accentCoral,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The note's card: the editor's only border (#662), amber with a soft ring
/// while typing, coral when the note is too long or didn't save.
class _Card extends StatelessWidget {
  const _Card({
    required this.focusNode,
    required this.hasError,
    required this.child,
  });

  final FocusNode focusNode;
  final bool hasError;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: focusNode,
      builder: (context, child) {
        final accent = hasError ? AppColors.accentCoral : AppColors.primary;
        final isFocused = focusNode.hasFocus;
        return AnimatedContainer(
          key: const Key('photo-note-card-box'),
          duration: AppMotion.noteCardFocusDuration,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isFocused || hasError
                  ? accent
                  : AppColors.tint(AppColors.textSecondary, .18),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.tint(accent, isFocused ? .14 : 0),
                spreadRadius: 3,
              ),
            ],
          ),
          child: child,
        );
      },
      child: child,
    );
  }
}
