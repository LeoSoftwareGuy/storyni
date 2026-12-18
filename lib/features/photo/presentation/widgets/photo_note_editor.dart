import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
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
  bool _isSaving = false;
  bool _saveFailed = false;

  int get _length => _controller.text.trim().length;
  bool get _isTooLong => _length > photoNoteMaxLength;

  void _changed() => setState(() => _saveFailed = false);

  @override
  void dispose() {
    _controller.dispose();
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
    final border = _isTooLong || _saveFailed
        ? AppColors.accentCoral
        : AppColors.tint(AppColors.primary, .5);
    final counter = _isTooLong
        ? l10n.photoView_noteTooLong(_length, photoNoteMaxLength)
        : '$_length / $photoNoteMaxLength';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 52,
              child: Row(
                children: [
                  TextButton(
                    key: const Key('photo-note-cancel'),
                    onPressed: widget.onCancel,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(64, 44),
                      foregroundColor: AppColors.textSecondary,
                    ),
                    child: Text(l10n.common_cancel),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        l10n.photoView_noteTitle.toUpperCase(),
                        style: AppTypography.mono.copyWith(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('photo-note-done'),
                    onPressed: _isTooLong || _isSaving ? null : _done,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(64, 44),
                      foregroundColor: AppColors.primary,
                      disabledForegroundColor: AppColors.textTertiary,
                    ),
                    child: Text(
                      l10n.common_done,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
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
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: border),
                ),
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
                      child: TextField(
                        key: const Key('photo-note-field'),
                        controller: _controller,
                        autofocus: true,
                        expands: true,
                        maxLines: null,
                        minLines: null,
                        textAlignVertical: TextAlignVertical.top,
                        textCapitalization: TextCapitalization.sentences,
                        cursorColor: AppColors.primary,
                        style: AppTypography.serif(
                          fontSize: 17,
                          height: 1.55,
                          fontStyle: FontStyle.italic,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration.collapsed(
                          hintText: l10n.photoView_notePlaceholder,
                          hintStyle: AppTypography.serif(
                            fontSize: 17,
                            height: 1.55,
                            fontStyle: FontStyle.italic,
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
        ),
      ),
    );
  }
}
