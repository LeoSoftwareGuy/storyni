import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/balloon/inline_balloon.dart';
import '../../../../../core/widgets/app_bottom_nav_bar.dart';

/// The Journal day's floating Photo · Note bar — the Journal's only bottom
/// control (#410). Since #424 it wears the Home nav's surface, icon size and
/// label style ([AppBottomBarSurface], [AppBottomBarTab]) with two equal
/// halves; the balloon moved to the Home nav's "+" (it was #414's orange
/// bar with a balloon cut out of its centre). Since #483 it's a narrower
/// frosted glass capsule ([AppBottomBarSurface.glass]), centred, at most
/// [maxWidth] wide.
class JournalCaptureBar extends StatelessWidget {
  const JournalCaptureBar({
    required this.onPhotoTap,
    required this.onNoteTap,
    this.onFilmTap,
    this.isFilmKept = false,
    this.isFilmDimmed = false,
    this.isFilmPreview = false,
    this.isFilmMaking = false,
    super.key,
  });

  final VoidCallback onPhotoTap;
  final VoidCallback onNoteTap;

  /// The Film action (#577); null hides it (a planned memory).
  final VoidCallback? onFilmTap;

  /// A kept film reads "Watch again" in a quiet pill.
  final bool isFilmKept;

  /// Not enough content yet: the pill stays, slightly dimmed, and a tap
  /// explains what to add (Leo, #577).
  final bool isFilmDimmed;

  /// The film plays as a preview until it's unlocked: the pill reads
  /// "Preview", same amber and ▶ (#600, FILM_PASSES.md §8 option A).
  final bool isFilmPreview;

  /// The film is being made in the background (#618, spec §4): the pill
  /// turns navy with an amber border, a small balloon and "Making…"; a tap
  /// reopens the building screen where the build is.
  final bool isFilmMaking;

  /// Roughly the bar's height, for the list's bottom padding.
  static const double height = 76;

  /// The capsule's width at most: two halves of ≥ 44 pt targets with room
  /// for "Фото" / "Заметка", narrower than the Home nav.
  static const double maxWidth = 252;

  /// With the Film action (#577, spec §4 option A): 316, 300 on a small
  /// phone.
  static const double maxWidthWithFilm = 316;
  static const double smallMaxWidthWithFilm = 300;
  static const _smallWidth = 380.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final small = MediaQuery.sizeOf(context).width < _smallWidth;
    final width = onFilmTap == null
        ? maxWidth
        : (small ? smallMaxWidthWithFilm : maxWidthWithFilm);
    return Center(
      heightFactor: 1,
      // The bar widens over 200 ms as the entry appears (#577).
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        constraints: BoxConstraints(maxWidth: width),
        child: _capsule(l10n),
      ),
    );
  }

  Widget _capsule(AppLocalizations l10n) {
    return AppBottomBarSurface(
      key: const Key('capture-capsule'),
      glass: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            Expanded(
              flex: 100,
              child: AppBottomBarTab(
                key: const Key('capture-photo'),
                icon: Icons.photo_camera_outlined,
                label: l10n.timeline_capturePhoto,
                semanticLabel: l10n.timeline_addPhotoSemantics,
                color: AppColors.primary,
                onTap: () {
                  HapticFeedback.lightImpact();
                  onPhotoTap();
                },
              ),
            ),
            const SizedBox(
              width: 1,
              height: 32,
              child: ColoredBox(color: AppColors.surfaceBorder),
            ),
            Expanded(
              flex: 100,
              child: AppBottomBarTab(
                key: const Key('capture-note'),
                icon: Icons.edit_note_rounded,
                label: l10n.timeline_captureNote,
                semanticLabel: l10n.timeline_addNoteSemantics,
                color: AppColors.primary,
                onTap: () {
                  HapticFeedback.lightImpact();
                  onNoteTap();
                },
              ),
            ),
            if (onFilmTap != null) ...[
              const SizedBox(
                width: 1,
                height: 30,
                child: ColoredBox(color: AppColors.surfaceBorder),
              ),
              Expanded(
                flex: 115,
                child: _FilmPill(
                  isKept: isFilmKept,
                  isDimmed: isFilmDimmed,
                  isMaking: isFilmMaking,
                  label: isFilmMaking
                      ? l10n.timeline_filmMaking
                      : isFilmKept
                      ? l10n.timeline_filmWatchAgain
                      : isFilmPreview
                      ? l10n.timeline_filmPreview
                      : l10n.timeline_filmEntry,
                  semanticLabel: isFilmMaking
                      ? l10n.timeline_filmMakingSemantics
                      : !isFilmKept && isFilmPreview
                      ? l10n.timeline_filmPreviewSemantics
                      : null,
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    onFilmTap!();
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The Film pill (#577): a primary-filled 52 px pill with a play icon, or,
/// once the film is kept, `primary @ .14` with primary text.
class _FilmPill extends StatelessWidget {
  const _FilmPill({
    required this.isKept,
    required this.isDimmed,
    required this.isMaking,
    required this.label,
    required this.onTap,
    this.semanticLabel,
  });

  final bool isKept;
  final bool isDimmed;
  final bool isMaking;
  final String label;
  final String? semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isMaking
        ? AppColors.textPrimary
        : isKept
        ? AppColors.primary
        : AppColors.background;
    return Opacity(
      key: const Key('capture-film-opacity'),
      opacity: isDimmed && !isMaking ? .55 : 1,
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.xs),
        child: Material(
          color: isMaking
              ? AppColors.filmMakingFill
              : isKept
              ? AppColors.tint(AppColors.primary, .14)
              : AppColors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: isMaking
                ? BorderSide(
                    color: AppColors.tint(AppColors.primary, .6),
                    width: 1.5,
                  )
                : BorderSide.none,
          ),
          child: InkWell(
            key: const Key('capture-film'),
            borderRadius: BorderRadius.circular(26),
            onTap: onTap,
            child: SizedBox(
              height: 52,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isMaking)
                    const InlineBalloon(
                      key: Key('capture-film-balloon'),
                      size: 24,
                    )
                  else
                    Icon(
                      Icons.play_arrow_rounded,
                      size: 18,
                      color: foreground,
                    ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      label,
                      semanticsLabel: semanticLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.buttonLabel.copyWith(
                        fontSize: 13,
                        color: foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
