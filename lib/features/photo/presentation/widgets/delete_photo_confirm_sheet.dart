import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/photo_entity.dart';
import 'storage_photo_image.dart';

/// "Delete this photo?" (#577, spec §1): a bottom sheet over a dark scrim,
/// 12 px from the sides, with the photo's thumbnail. True to delete; focus
/// starts on Keep it. With [inKeptFilm] it adds that the film goes on
/// without it (#684).
abstract final class DeletePhotoConfirmSheet {
  static Future<bool> confirm(
    BuildContext context, {
    required PhotoEntity photo,
    required int dayNumber,
    required bool hasNote,
    required bool inKeptFilm,
  }) async {
    final deleted = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.scrim,
      elevation: 0,
      builder: (context) => _Sheet(
        photo: photo,
        dayNumber: dayNumber,
        hasNote: hasNote,
        inKeptFilm: inKeptFilm,
      ),
    );
    return deleted ?? false;
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({
    required this.photo,
    required this.dayNumber,
    required this.hasNote,
    required this.inKeptFilm,
  });

  final PhotoEntity photo;
  final int dayNumber;
  final bool hasNote;
  final bool inKeptFilm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: l10n.timeline_deletePhotoTitle,
          child: DecoratedBox(
            key: const Key('photo-delete-sheet'),
            decoration: BoxDecoration(
              color: AppColors.sheetRaised,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: photo.imageUrl == null
                              ? const ColoredBox(color: AppColors.surface)
                              : StoragePhotoImage(
                                  url: photo.imageUrl!,
                                  storagePath: photo.storagePath,
                                  decodeSize: const Size(156, 156),
                                ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          l10n.timeline_deletePhotoTitle,
                          style: AppTypography.serif(
                            fontSize: 20,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    hasNote
                        ? l10n.photoView_deleteBodyWithNote(dayNumber)
                        : l10n.photoView_deleteBody(dayNumber),
                    key: const Key('photo-delete-body'),
                    style: AppTypography.chipLabel.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (inKeptFilm) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.timeline_deleteUpdatesFilm,
                      key: const Key('photo-delete-film'),
                      style: AppTypography.chipLabel.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        height: 1.4,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 50,
                    child: FilledButton(
                      key: const Key('photo-delete-confirm'),
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accentCoral,
                        foregroundColor: AppColors.background,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        l10n.timeline_deletePhoto,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 46,
                    child: TextButton(
                      key: const Key('photo-delete-keep'),
                      autofocus: true,
                      onPressed: () => Navigator.of(context).pop(false),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                      ),
                      child: Text(l10n.photoView_keepIt),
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
