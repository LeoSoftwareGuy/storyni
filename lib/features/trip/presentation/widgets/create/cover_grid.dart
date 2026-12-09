import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_radius.dart';
import '../cover_options.dart';
import '../cover_upload_tile.dart';

/// The Cover step's picker (#529): an upload tile, then every bundled
/// cover, three to a row, filling the screen below the step title and
/// scrolling like the Dates calendar. No words on it — the chosen tile has
/// a primary border and a check.
class CoverGrid extends StatelessWidget {
  const CoverGrid({
    required this.selectedCoverId,
    required this.onSelect,
    required this.onUploadCustom,
    this.customCoverBytes,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final String? selectedCoverId;
  final ValueChanged<String> onSelect;

  /// Locally picked bytes pending upload (#81); when set, the upload tile
  /// shows them and is the chosen tile.
  final Uint8List? customCoverBytes;
  final Future<void> Function(Uint8List bytes) onUploadCustom;
  final EdgeInsets padding;

  static const _columns = 3;
  static const _gap = 8.0;

  /// Slightly portrait, as a cover is seen on Home's cards.
  static const _aspect = .82;

  @override
  Widget build(BuildContext context) {
    final custom = customCoverBytes;
    return GridView.builder(
      key: const Key('cover-grid'),
      padding: padding,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _columns,
        mainAxisSpacing: _gap,
        crossAxisSpacing: _gap,
        childAspectRatio: _aspect,
      ),
      itemCount: kCoverOptions.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _UploadTile(bytes: custom, onPicked: onUploadCustom);
        }
        final option = kCoverOptions[index - 1];
        return _CoverTile(
          option: option,
          selected: custom == null && option.id == selectedCoverId,
          onTap: () => onSelect(option.id),
        );
      },
    );
  }
}

class _CoverTile extends StatelessWidget {
  const _CoverTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final CoverOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: context.l10n.trip_coverChoose,
      excludeSemantics: true,
      child: _Frame(
        key: Key('cover-thumbnail-${option.id}'),
        selected: selected,
        onTap: onTap,
        child: Image.asset(
          option.assetPath,
          fit: BoxFit.cover,
          // Decoded at tile size, not the photo's: 32 tiles in a grid.
          cacheWidth: 360,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}

class _UploadTile extends StatefulWidget {
  const _UploadTile({required this.bytes, required this.onPicked});

  final Uint8List? bytes;
  final Future<void> Function(Uint8List bytes) onPicked;

  @override
  State<_UploadTile> createState() => _UploadTileState();
}

class _UploadTileState extends State<_UploadTile> with CoverPhotoPicker {
  @override
  Widget build(BuildContext context) {
    final bytes = widget.bytes;
    final Widget content;
    if (isPickingCover) {
      content = const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    } else if (bytes != null) {
      content = Image.memory(
        bytes,
        fit: BoxFit.cover,
        cacheWidth: 360,
        filterQuality: FilterQuality.medium,
      );
    } else {
      content = ColoredBox(
        color: AppColors.tint(AppColors.primary, .1),
        child: const Icon(
          Icons.add_photo_alternate_outlined,
          color: AppColors.primary,
          size: 28,
        ),
      );
    }
    return Semantics(
      button: true,
      selected: bytes != null,
      label: context.l10n.trip_coverUploadTitle,
      excludeSemantics: true,
      child: _Frame(
        key: const Key('cover-upload-tile'),
        selected: bytes != null,
        borderColor: AppColors.tint(AppColors.primary, .35),
        onTap: isPickingCover ? null : () => pickCover(widget.onPicked),
        child: content,
      ),
    );
  }
}

/// A rounded tile: a primary border and a check when [selected].
class _Frame extends StatelessWidget {
  const _Frame({
    required this.selected,
    required this.onTap,
    required this.child,
    this.borderColor = AppColors.surfaceBorder,
    super.key,
  });

  final bool selected;
  final VoidCallback? onTap;
  final Widget child;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mediaRadius,
        child: Container(
          clipBehavior: Clip.antiAlias,
          foregroundDecoration: BoxDecoration(
            borderRadius: AppRadius.mediaRadius,
            border: Border.all(
              color: selected ? AppColors.primary : borderColor,
              width: selected ? 2.5 : 1,
            ),
          ),
          decoration: const BoxDecoration(borderRadius: AppRadius.mediaRadius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              child,
              if (selected)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      size: 15,
                      color: AppColors.background,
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
