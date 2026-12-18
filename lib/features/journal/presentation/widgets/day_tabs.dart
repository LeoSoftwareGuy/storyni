import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/l10n/l10n_dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../photo/domain/entities/photo_entity.dart';
import '../../../photo/presentation/widgets/storage_photo_image.dart';

/// One day's date pill in the Journal's day strip — a small thumbnail is
/// shown only for a day that already has a photo. A future day
/// (`day_date` > today) shows a lock icon; past days and today stay fully
/// open (#118).
class DayTabChip extends StatelessWidget {
  const DayTabChip({
    super.key,
    required this.day,
    required this.isSelected,
    required this.isLocked,
    required this.isEmpty,
    required this.thumbnail,
    required this.onTap,
  });

  final DateTime day;
  final bool isSelected;
  final bool isLocked;
  final bool isEmpty;
  final PhotoEntity? thumbnail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillRadius,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryTint : AppColors.surface,
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.surfaceBorder,
          ),
          borderRadius: AppRadius.pillRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLocked) ...[
              const Icon(
                Icons.lock_outline,
                size: 12,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: AppSpacing.xs),
            ] else if (thumbnail?.imageUrl != null) ...[
              _Thumbnail(photo: thumbnail!, isEmpty: isEmpty),
              const SizedBox(width: AppSpacing.xs),
            ] else if (isEmpty) ...[
              const _EmptyDayDot(),
              const SizedBox(width: AppSpacing.xs),
            ],
            Text(
              L10nDates.monthDay(context.l10n.localeName).format(day),
              style: AppTypography.chipLabel.copyWith(
                color: isSelected ? AppColors.primary : AppColors.textMuted,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Day-tab thumbnail with the empty-day dot indicator pinned to its
/// top-right corner (spec §7: 5px `fg3` dot, 2px dark ring so it reads
/// against any photo).
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.photo, required this.isEmpty});

  /// Only built when [PhotoEntity.imageUrl] is non-null.
  final PhotoEntity photo;
  final bool isEmpty;

  static const _size = 18.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: StoragePhotoImage(
              url: photo.imageUrl!,
              storagePath: photo.storagePath,
              width: _size,
              height: _size,
              decodeSize: const Size.square(_size),
            ),
          ),
          if (isEmpty)
            const Positioned(top: -1, right: -1, child: _EmptyDayDot()),
        ],
      ),
    );
  }
}

class _EmptyDayDot extends StatelessWidget {
  const _EmptyDayDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('empty-day-dot'),
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.textTertiary,
        border: Border.all(
          color: AppColors.tint(AppColors.background, 0.8),
          width: 2,
        ),
      ),
    );
  }
}
