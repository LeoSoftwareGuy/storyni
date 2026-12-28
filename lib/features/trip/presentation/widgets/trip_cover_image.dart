import 'package:cached_network_image/cached_network_image.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/storage_cache_key.dart';
import '../providers/cover_image_url_provider.dart';
import 'cover_options.dart';

/// A trip's cover photo — a bundled cover-picker asset (`asset:<id>`), a
/// custom upload's storage path (signed for display since `trip-photos` is
/// a private bucket), or a themed placeholder when neither is set yet.
class TripCoverImage extends ConsumerWidget {
  const TripCoverImage({
    this.imagePath,
    this.alignment = Alignment.center,
    super.key,
  });

  final String? imagePath;

  /// The part of the photo kept when the box crops it.
  final Alignment alignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = imagePath;
    if (path == null || path.isEmpty) return const _CoverPlaceholder();

    final assetPath = resolveAssetCoverPath(path);
    if (assetPath != null) {
      return _SizedCover(
        image: (decode) => _sized(AssetImage(assetPath), decode),
        alignment: alignment,
      );
    }

    final signedUrl = ref.watch(coverImageUrlProvider(path));
    return signedUrl.when(
      loading: () => const ColoredBox(color: AppColors.surface),
      error: (_, _) => const _BrokenCover(),
      data: (url) => _SizedCover(
        image: (decode) => _sized(
          CachedNetworkImageProvider(url, cacheKey: storageCacheKey(url)),
          decode,
        ),
        alignment: alignment,
        loading: true,
      ),
    );
  }

  /// [provider] decoded to fit a [decode] px square (#634): a cover was
  /// decoded at full size (a 2048 px upload is ~15 MB), six of them on
  /// Home held 92 MB.
  static ImageProvider _sized(ImageProvider provider, int decode) =>
      ResizeImage(
        provider,
        width: decode,
        height: decode,
        policy: ResizeImagePolicy.fit,
      );

  /// The square a cover shown at [size] is decoded to fit: twice its
  /// larger side in physical pixels, so [BoxFit.cover] still fills it for
  /// photos up to 2:1 either way, never upscaled.
  static int decodeSideFor(Size size, double devicePixelRatio) =>
      (2 * math.max(size.width, size.height) * devicePixelRatio).ceil();
}

/// A cover filling its box, decoded at the size the box shows it.
class _SizedCover extends StatelessWidget {
  const _SizedCover({
    required this.image,
    required this.alignment,
    this.loading = false,
  });

  final ImageProvider Function(int decodeSide) image;
  final Alignment alignment;

  /// Shows the surface colour until it arrives (a network cover).
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final screen = MediaQuery.sizeOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.hasBoundedWidth ? constraints.maxWidth : screen.width,
          constraints.hasBoundedHeight ? constraints.maxHeight : screen.height,
        );
        return Image(
          image: image(TripCoverImage.decodeSideFor(size, dpr)),
          fit: BoxFit.cover,
          alignment: alignment,
          filterQuality: FilterQuality.high,
          frameBuilder: loading
              ? (context, child, frame, wasSynchronouslyLoaded) =>
                    wasSynchronouslyLoaded || frame != null
                    ? child
                    : const ColoredBox(color: AppColors.surface)
              : null,
          errorBuilder: (context, error, stack) => const _BrokenCover(),
        );
      },
    );
  }
}

class _BrokenCover extends StatelessWidget {
  const _BrokenCover();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(color: AppColors.surface),
      child: Icon(Icons.broken_image_outlined, color: AppColors.textTertiary),
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface, AppColors.background],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.photo_outlined,
          color: AppColors.textTertiary,
          size: 32,
        ),
      ),
    );
  }
}
