import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import 'cover_options.dart';
import 'cover_upload_tile.dart';

/// The bundled-cover strip of the manage-memory sheet's cover-change
/// section. (The create journey has its own full-height grid, #529.)
class CoverThumbnailStrip extends StatelessWidget {
  const CoverThumbnailStrip({
    required this.selectedCoverId,
    required this.onSelect,
    this.onUploadCustom,
    super.key,
  });

  final String? selectedCoverId;
  final ValueChanged<String> onSelect;

  /// When given, a leading "Upload photo" tile opens a camera/gallery
  /// picker and hands the compressed bytes here (issue #81).
  final Future<void> Function(Uint8List bytes)? onUploadCustom;

  @override
  Widget build(BuildContext context) {
    final onUpload = onUploadCustom;
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kCoverOptions.length + (onUpload == null ? 0 : 1),
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          if (onUpload != null && index == 0) {
            return CoverUploadTile(onPicked: onUpload);
          }
          final option = kCoverOptions[index - (onUpload == null ? 0 : 1)];
          return _Thumbnail(
            option: option,
            selected: option.id == selectedCoverId,
            onTap: () => onSelect(option.id),
          );
        },
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final CoverOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: Key('cover-thumbnail-${option.id}'),
      onTap: onTap,
      borderRadius: AppRadius.badgeRadius,
      child: Container(
        width: 60,
        height: 46,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: AppRadius.badgeRadius,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.surfaceBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              option.assetPath,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
            ),
            if (selected)
              Container(
                color: AppColors.tint(AppColors.primary, .28),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 18,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
