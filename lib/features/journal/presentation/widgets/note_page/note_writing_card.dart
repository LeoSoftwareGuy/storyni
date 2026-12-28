import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_inputs.dart';
import '../../../../../core/theme/app_motion.dart';
import '../../../../../core/theme/app_typography.dart';
import 'attached_polaroid.dart';
import 'ruled_lines_painter.dart';

/// The card on the sheet the note is written in (#663): the page's only
/// border, dark amber with a soft ring while typing. The rules inside
/// follow the text, in its size, and scroll with it.
class NoteWritingCard extends StatelessWidget {
  const NoteWritingCard({
    required this.hintText,
    required this.controller,
    required this.focusNode,
    required this.onFieldTap,
    this.onPhoto,
    super.key,
  });

  static const _radius = BorderRadius.all(Radius.circular(20));
  static const _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 12);

  /// From a line's bottom up to its rule.
  static const _ruleLift = 5.0;

  final String hintText;
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onFieldTap;
  final NotePhotoAttachment? onPhoto;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: focusNode,
      builder: (context, child) => AnimatedContainer(
        key: const Key('note-page-card'),
        duration: AppMotion.noteCardFocusDuration,
        decoration: BoxDecoration(
          color: AppColors.paperCard,
          borderRadius: _radius,
          boxShadow: [
            BoxShadow(
              color: AppColors.tint(
                AppColors.primary,
                focusNode.hasFocus ? .16 : 0,
              ),
              spreadRadius: 3,
            ),
          ],
        ),
        // Over the content, so a thicker border never moves the text.
        foregroundDecoration: BoxDecoration(
          borderRadius: _radius,
          border: focusNode.hasFocus
              ? Border.all(color: AppColors.paperFocus, width: 1.5)
              : Border.all(color: AppColors.tint(AppColors.paperInk, .16)),
        ),
        child: child,
      ),
      child: ClipRRect(
        borderRadius: _radius,
        child: LayoutBuilder(
          builder: (context, constraints) => _content(context, constraints),
        ),
      ),
    );
  }

  /// Measured, not computed: an enlarged line is laid out in whole pixels,
  /// and rules a fraction off would drift from the text down a long note.
  static double _lineHeight(BuildContext context, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(style: style),
      strutStyle: AppTypography.noteBodyStrut,
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    );
    final height = painter.preferredLineHeight;
    painter.dispose();
    return height;
  }

  Widget _content(BuildContext context, BoxConstraints constraints) {
    final style = AppTypography.noteBody;
    final lineHeight = _lineHeight(context, style);
    final photo = onPhoto;
    final room =
        constraints.maxHeight -
        _padding.vertical -
        (photo == null ? 0 : AttachedPolaroid.height);
    return SingleChildScrollView(
      key: const Key('note-page-scroll'),
      padding: _padding,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (photo != null) AttachedPolaroid(attachment: photo),
          CustomPaint(
            painter: RuledLinesPainter(
              lineHeight: lineHeight,
              color: AppColors.tint(AppColors.paperInk, .09),
              lift: _ruleLift,
              bleed: _padding.left,
            ),
            child: TextField(
              key: const Key('note-page-field'),
              controller: controller,
              focusNode: focusNode,
              onTap: onFieldTap,
              maxLines: null,
              // The field fills the card, so a tap anywhere starts typing.
              minLines: math.max(1, (room / lineHeight).floor()),
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              style: style,
              strutStyle: AppTypography.noteBodyStrut,
              cursorColor: AppColors.paperFocus,
              decoration: AppInputs.bare(
                hintText: hintText,
                hintStyle: style.copyWith(color: AppColors.paperHint),
                hintMaxLines: 6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
