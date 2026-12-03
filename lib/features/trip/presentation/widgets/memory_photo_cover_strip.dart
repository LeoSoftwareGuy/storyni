import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../photo/domain/entities/photo_entity.dart';
import '../../../photo/presentation/widgets/storage_photo_image.dart';

/// "From this memory" (#484): the memory's own photos as cover choices, in
/// the same 60 × 46 tiles as the bundled covers. Picking one makes its
/// storage path the cover (`trips.cover_image_path`, data-model §8).
class MemoryPhotoCoverStrip extends StatelessWidget {
  const MemoryPhotoCoverStrip({
    required this.photos,
    required this.selectedPath,
    required this.onSelect,
    super.key,
  });

  /// Only photos with a signed URL are shown.
  final List<PhotoEntity> photos;
  final String? selectedPath;
  final ValueChanged<String> onSelect;

  static const _size = Size(60, 46);

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final p in photos)
        if (p.imageUrl != null) p,
    ];
    if (shown.isEmpty) return const SizedBox.shrink();
    final decode = StoragePhotoImage.maxDecodeDimensionFor(
      _size,
      MediaQuery.devicePixelRatioOf(context),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.manage_fromThisMemory,
          style: AppTypography.caption.copyWith(
            letterSpacing: 0,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: _size.height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: shown.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final photo = shown[index];
              final selected = photo.storagePath == selectedPath;
              return InkWell(
                key: Key('cover-photo-${photo.id}'),
                onTap: () => onSelect(photo.storagePath),
                borderRadius: AppRadius.badgeRadius,
                child: Container(
                  width: _size.width,
                  height: _size.height,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.badgeRadius,
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : AppColors.surfaceBorder,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image(
                        image: StoragePhotoImage.providerFor(
                          url: photo.imageUrl!,
                          storagePath: photo.storagePath,
                          maxDecodeDimension: decode,
                        ),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: AppColors.surface),
                      ),
                      if (selected)
                        Container(
                          color: AppColors.tint(AppColors.primary, .28),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.check,
                            color: AppColors.textOnPhoto,
                            size: 18,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
