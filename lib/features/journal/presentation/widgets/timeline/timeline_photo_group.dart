import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../photo/domain/entities/film_pick.dart';
import '../../../../photo/domain/entities/photo_entity.dart';
import '../../../../photo/presentation/widgets/storage_photo_image.dart';
import '../photo_tile_badges.dart';
import 'fold_away.dart';

const _gap = 6.0;
const _radius = BorderRadius.all(Radius.circular(12));
const _tileHeight = 150.0;
const _longPressDuration = Duration(milliseconds: 450);

/// A row of photos on the day timeline (#401, docs/design/journal-notes/
/// §4). Every photo is the same size, whatever the row holds (#533): half
/// the row wide and 150 high — one photo is one such tile, two fill the
/// row, more scroll sideways. Each tile in a group has its own time pill;
/// a caption sits under its tile (2 lines). A photo with notes on it gets a
/// ✎ badge. Long-pressing a tile asks for Delete (#424); a deleted one
/// folds away sideways.
class TimelinePhotoGroup extends StatelessWidget {
  const TimelinePhotoGroup({
    required this.photos,
    required this.use24h,
    required this.onPhotoTap,
    this.onPhotoLongPress,
    this.leavingPhotoIds = const {},
    this.notedPhotoIds = const {},
    this.filmMomentIds = const {},
    super.key,
  });

  final List<PhotoEntity> photos;
  final bool use24h;
  final ValueChanged<PhotoEntity> onPhotoTap;

  /// Long-press (450ms) on a photo tile asks for Delete (#424).
  final ValueChanged<PhotoEntity>? onPhotoLongPress;

  /// Photos folding away after a confirmed delete (#424).
  final Set<String> leavingPhotoIds;

  /// Photos that have at least one note written on them.
  final Set<String> notedPhotoIds;

  /// Photos the film gives a main moment to on Auto (#294).
  final Set<String> filmMomentIds;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - _gap) / 2;
        final row = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final photo in photos)
              FoldAway(
                key: ValueKey('timeline-photo-fold-${photo.id}'),
                isLeaving: leavingPhotoIds.contains(photo.id),
                axis: Axis.horizontal,
                child: Padding(
                  padding: EdgeInsets.only(
                    right: photo == photos.last ? 0 : _gap,
                  ),
                  child: SizedBox(
                    width: width,
                    child: _PhotoTile(
                      photo: photo,
                      height: _tileHeight,
                      decodeWidth: width,
                      showTime: photos.length > 1,
                      use24h: use24h,
                      hasNotes: notedPhotoIds.contains(photo.id),
                      isAutoPicked: filmMomentIds.contains(photo.id),
                      onTap: () => onPhotoTap(photo),
                      onLongPress: onPhotoLongPress == null
                          ? null
                          : () => onPhotoLongPress!(photo),
                    ),
                  ),
                ),
              ),
          ],
        );
        if (photos.length <= 2) return row;
        return SingleChildScrollView(
          key: const Key('timeline-photo-strip'),
          scrollDirection: Axis.horizontal,
          // Starts on the first photo and stops at both ends: no iOS
          // bounce past the first one (#535).
          physics: const ClampingScrollPhysics(),
          clipBehavior: Clip.none,
          child: row,
        );
      },
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.height,
    required this.decodeWidth,
    required this.showTime,
    required this.use24h,
    required this.hasNotes,
    required this.isAutoPicked,
    required this.onTap,
    this.onLongPress,
  });

  final PhotoEntity photo;
  final double height;
  final double decodeWidth;
  final bool showTime;
  final bool use24h;
  final bool hasNotes;
  final bool isAutoPicked;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final caption = photo.caption?.trim();
    final pick = photo.filmPick;
    final badge = switch (pick) {
      FilmPick.always => const FilmBadge.yourPick(),
      FilmPick.never => const FilmBadge.leftOut(),
      FilmPick.auto when isAutoPicked => const FilmBadge.autoPicked(),
      FilmPick.auto => null,
    };
    // One detector for both, so a long press wins the arena and its
    // release never also opens the photo (#424).
    return RawGestureDetector(
      key: Key('timeline-photo-${photo.id}'),
      behavior: HitTestBehavior.opaque,
      gestures: {
        TapGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              TapGestureRecognizer.new,
              (r) => r.onTap = onTap,
            ),
        if (onLongPress != null)
          LongPressGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                () => LongPressGestureRecognizer(duration: _longPressDuration),
                (r) => r.onLongPress = () {
                  HapticFeedback.lightImpact();
                  onLongPress!();
                },
              ),
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: _radius,
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: pick == FilmPick.never ? .45 : 1,
                    child: photo.imageUrl == null
                        ? const ColoredBox(color: AppColors.surface)
                        : StoragePhotoImage(
                            url: photo.imageUrl!,
                            storagePath: photo.storagePath,
                            decodeSize: Size(decodeWidth, height),
                          ),
                  ),
                  if (badge != null)
                    Positioned(bottom: 7, left: 7, child: badge),
                  // An "added later" photo (#483) shows no time.
                  if (showTime && !photo.isAddedLater)
                    Positioned(
                      top: 7,
                      left: 7,
                      child: PhotoTimePill(
                        takenAt: photo.localTime,
                        use24h: use24h,
                      ),
                    ),
                  if (hasNotes)
                    const Positioned(top: 7, right: 7, child: _NotedBadge()),
                ],
              ),
            ),
          ),
          if (caption != null && caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                caption,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.timelineCaption,
              ),
            ),
        ],
      ),
    );
  }
}

/// ✎ on a photo that has notes (spec §10.3: 20px, top/right 7).
class _NotedBadge extends StatelessWidget {
  const _NotedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('timeline-photo-noted'),
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.scrim,
        shape: BoxShape.circle,
      ),
      child: Text(
        '✎',
        style: AppTypography.timelineLink.copyWith(
          fontSize: 11,
          color: AppColors.primaryLight,
        ),
      ),
    );
  }
}
