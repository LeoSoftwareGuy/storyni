import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import 'attached_polaroid.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_glass.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/glass/glass_text_button.dart';
import 'note_dictation_controller.dart';
import 'note_dock.dart';
import 'note_page_chrome.dart';
import 'note_writing_card.dart';
import 'ruled_lines_painter.dart';

/// The page the user writes on, revealed when the title page turns away
/// (docs/design/JOURNAL_NOTE_PAGETURN_SPEC.md §2, §4 typing): header with
/// Cancel / Done, the stamp, the title, the writing card (the day's whole
/// entry, editable — #276), and the dock with voice dictation.
class NoteWritingPage extends StatelessWidget {
  const NoteWritingPage({
    required this.controller,
    required this.focusNode,
    required this.draftWordCount,
    required this.dockBottomPadding,
    required this.onCancel,
    required this.onDone,
    required this.onAaTap,
    required this.dictation,
    required this.onMicTap,
    required this.onFieldTap,
    required this.languageCode,
    required this.isLanguageAvailable,
    required this.onLanguageTap,
    required this.title,
    this.stamp,
    this.onPhoto,
    super.key,
  });

  /// The day / date / "New note" / time line: null on a new note (#579).
  final String? stamp;
  final String title;
  final TextEditingController controller;
  final FocusNode focusNode;
  final int draftWordCount;
  final double dockBottomPadding;
  final VoidCallback onCancel;

  /// Null while there's nothing to save and no saved note to delete.
  final VoidCallback? onDone;
  final VoidCallback onAaTap;
  final NoteDictationController dictation;
  final VoidCallback onMicTap;

  /// Tapping into the field while listening stops the recording.
  final VoidCallback onFieldTap;

  /// The dictation language and whether it works here (#218).
  final String languageCode;
  final bool isLanguageAvailable;
  final VoidCallback onLanguageTap;

  /// The photo this note is written on (#402).
  final NotePhotoAttachment? onPhoto;

  /// A sheet this short (a small phone with the keyboard up) has room for
  /// one line of the title.
  static const _shortSheet = 400.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.paperSheet,
        borderRadius: notePageRadius,
      ),
      child: ClipRRect(
        borderRadius: notePageRadius,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: RuledLinesPainter(
                  lineHeight: 28,
                  color: AppColors.tint(AppColors.paperInk, .07),
                ),
              ),
            ),
            const SpineGutter(),
            LayoutBuilder(builder: _content),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, BoxConstraints constraints) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GlassTextButton(
                key: const Key('note-page-cancel'),
                label: l10n.common_cancel,
                surface: GlassSurfaceKind.paper,
                onPressed: onCancel,
              ),
              GlassTextButton(
                key: const Key('note-page-done'),
                label: l10n.common_done,
                isPrimary: true,
                surface: GlassSurfaceKind.paper,
                onPressed: onDone,
              ),
            ],
          ),
        ),
        if (stamp case final stamp?)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Text(
              stamp.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.noteStamp,
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(24, stamp == null ? 8 : 4, 24, 14),
          child: Text(
            title,
            maxLines: constraints.maxHeight < _shortSheet ? 1 : 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.noteTitle,
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: NoteWritingCard(
              hintText: !isLanguageAvailable
                  ? l10n.note_bodyHintUnavailable
                  : onPhoto != null
                  ? l10n.note_photoHint
                  : l10n.note_bodyHint,
              onPhoto: onPhoto,
              controller: controller,
              focusNode: focusNode,
              onFieldTap: onFieldTap,
            ),
          ),
        ),
        const SizedBox(height: 22),
        NoteDock(
          dictation: dictation,
          draftWordCount: draftWordCount,
          bottomPadding: dockBottomPadding,
          onAaTap: onAaTap,
          onMicTap: onMicTap,
          languageCode: languageCode,
          isLanguageAvailable: isLanguageAvailable,
          onLanguageTap: onLanguageTap,
        ),
      ],
    );
  }
}
