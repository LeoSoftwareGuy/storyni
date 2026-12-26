import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/film_debug_flags.dart';
import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../mutations/wrap_up_mutations.dart';
import '../pages/film_export_spike_page.dart';
import '../widgets/film_out_of_date_chip.dart';
import '../widgets/keep_film_confirm_sheet.dart';
import 'export/film_frame_source.dart';

/// The film itself is an ambient, non-interactive loop (docs/design/
/// WRAP_UP_FILM_FLUTTER_SPEC.md has no CTAs at all) — this is a persistent overlay
/// outside the 1080×1920 canvas carrying the two things the app still needs
/// reachable: leaving the film, and "Keep forever" (`published_at`, M4-3).
/// Same copy/behaviour as the pre-#126 close section, repositioned.
///
/// Once kept, the "Keep forever" slot becomes the way into the Kept Memory
/// page (#279): "Open memory" replaces the film with it, or "Back to memory"
/// when the film was opened from there. A kept film whose photos changed
/// also offers "Photos changed · Rebuild film" (#294) beside close.
///
/// A draft says it's still changing ("This film updates as you add photos
/// and notes…"), and Keep forever asks first (#484): keeping makes the film
/// final. Once the memory used today's AI refreshes while changes wait,
/// the same place says they come tomorrow instead (#596,
/// docs/film-refresh-rules.md).
class WrapUpFilmHud extends ConsumerWidget {
  const WrapUpFilmHud({
    required this.tripId,
    required this.isPublished,
    this.openedFromMemory = false,
    this.isOutOfDate = false,
    this.refreshCapped = false,
    this.muted = false,
    this.onToggleMute,
    this.isPreview = false,
    this.showsPreviewEnd = false,
    this.exportTap,
    this.photoUrls = const [],
    this.onMore,
    this.onSaveVideo,
    this.showsEnding = false,
    super.key,
  });

  final String tripId;
  final bool isPublished;
  final bool openedFromMemory;
  final bool isOutOfDate;

  /// Today's AI refreshes for this draft are used (#596).
  final bool refreshCapped;

  /// Whether the film's music is muted. Shown only with [onToggleMute]:
  /// the Sky Story film has music, the classic film doesn't (#345).
  final bool muted;
  final VoidCallback? onToggleMute;

  /// Film passes (#600): a locked memory's preview. "Keep forever"
  /// applies to unlocked films only (FILM_PASSES.md §7), so it's gone.
  final bool isPreview;

  /// The preview reached its end card: the bottom controls give it room.
  final bool showsPreviewEnd;

  /// The playing film's frames, for the export test (#617 spike).
  final FilmFrameTap? exportTap;

  /// Every photo of the memory, for the export test's photo sizes.
  final List<String> photoUrls;

  /// The ⋯ button: the film options sheet (Save video, #617). Hidden when
  /// null (Android: Save video is iOS only for launch).
  final VoidCallback? onMore;

  /// Save video on the film's ending (#617): shown once a pass of an
  /// unlocked film ends ([showsEnding]).
  final VoidCallback? onSaveVideo;

  /// A pass of the film just ended: its ending screen.
  final bool showsEnding;

  /// Back to wherever the film was opened from (#279) — Home when there's
  /// nothing to pop (e.g. a deep link).
  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(RouteNames.home);
    }
  }

  void _toMemory(BuildContext context) {
    if (openedFromMemory) {
      _close(context);
    } else {
      context.pushReplacementNamed(
        RouteNames.keptMemory,
        pathParameters: {'tripId': tripId},
      );
    }
  }

  Future<void> _tapKeepForever(BuildContext context, WidgetRef ref) async {
    if (!await KeepFilmConfirmSheet.show(context)) return;
    if (!context.mounted) return;
    try {
      await runPublishWrapUp(ref: ref, tripId: tripId);
    } catch (_) {
      // Surfaced to the user via the mutation's MutationError state below.
      return;
    }
    if (!context.mounted) return;
    context.goNamed(RouteNames.home);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<MutationState<void>>(publishWrapUpMutation, (previous, next) {
      if (next is MutationError) {
        showErrorSnackbar(
          context,
          message: presentationFailureMessage(next.error, context.l10n),
        );
      }
    });
    final isPublishing = ref.watch(publishWrapUpMutation) is MutationPending;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                _HudScrim(
                  child: IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textOnPhoto),
                    onPressed: () => _close(context),
                  ),
                ),
                if (onToggleMute != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  _HudScrim(
                    child: IconButton(
                      key: const Key('wrap-up-hud-mute'),
                      tooltip: muted
                          ? context.l10n.wrapUp_unmute
                          : context.l10n.wrapUp_mute,
                      icon: Icon(
                        muted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        color: AppColors.textOnPhoto,
                      ),
                      onPressed: onToggleMute,
                    ),
                  ),
                ],
                if (onMore != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  _HudScrim(
                    child: IconButton(
                      key: const Key('wrap-up-hud-more'),
                      tooltip: context.l10n.filmSave_options,
                      icon: const Icon(
                        Icons.more_horiz_rounded,
                        color: AppColors.textOnPhoto,
                      ),
                      onPressed: onMore,
                    ),
                  ),
                ],
                // The director's Plan inspector (#328): debug builds, and
                // PLAN_INSPECTOR builds (#440).
                if (hasPlanInspector) ...[
                  const SizedBox(width: AppSpacing.sm),
                  _HudScrim(
                    child: IconButton(
                      key: const Key('wrap-up-hud-film-plan'),
                      tooltip: 'Plan inspector',
                      icon: const Icon(
                        Icons.movie_filter_outlined,
                        color: AppColors.textOnPhoto,
                      ),
                      onPressed: () => context.pushNamed(
                        RouteNames.tripFilmPlan,
                        pathParameters: {'tripId': tripId},
                      ),
                    ),
                  ),
                ],
                // The video export spike (#617): the same builds, iOS only
                // (the encoder is AVAssetWriter).
                if (hasPlanInspector &&
                    exportTap != null &&
                    Platform.isIOS) ...[
                  const SizedBox(width: AppSpacing.sm),
                  _HudScrim(
                    child: IconButton(
                      key: const Key('wrap-up-hud-export-test'),
                      tooltip: 'Export test',
                      icon: const Icon(
                        Icons.movie_creation_outlined,
                        color: AppColors.textOnPhoto,
                      ),
                      onPressed: () => FilmExportSpikePage.open(
                        context,
                        tap: exportTap!,
                        photoUrls: photoUrls,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                if (isPublished && isOutOfDate)
                  Flexible(
                    flex: 6,
                    child: FilmOutOfDateChip(tripId: tripId),
                  ),
              ],
            ),
          ),
          const Spacer(),
          if (!isPublished && !showsPreviewEnd)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.lg,
                0,
              ),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.scrim,
                  borderRadius: AppRadius.cardRadius,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Text(
                    refreshCapped
                        ? context.l10n.wrapUp_refreshCappedHint
                        : context.l10n.wrapUp_draftHint,
                    key: refreshCapped
                        ? const Key('wrap-up-refresh-capped-hint')
                        : const Key('wrap-up-draft-hint'),
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                      letterSpacing: 0,
                      color: AppColors.textOnPhoto,
                    ),
                  ),
                ),
              ),
            ),
          if (showsEnding && !isPreview && onSaveVideo != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.lg,
                0,
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('wrap-up-hud-save-video'),
                  onPressed: onSaveVideo,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.download_rounded),
                  label: Text(context.l10n.filmSave_video),
                ),
              ),
            ),
          if (!showsPreviewEnd)
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                isPublished ? AppSpacing.xl : AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.pushNamed(
                        RouteNames.tripJournal,
                        pathParameters: {'tripId': tripId},
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: AppColors.textOnPhoto,
                        side: const BorderSide(
                          color: AppColors.textOnPhotoMuted,
                        ),
                      ),
                      child: Text(context.l10n.wrapUp_openJournal),
                    ),
                  ),
                  if (isPublished || !isPreview) ...[
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: isPublished
                          ? ElevatedButton(
                              key: const Key('wrap-up-hud-memory'),
                              onPressed: () => _toMemory(context),
                              child: Text(
                                openedFromMemory
                                    ? context.l10n.wrapUp_backToMemory
                                    : context.l10n.wrapUp_openMemory,
                              ),
                            )
                          : ElevatedButton(
                              onPressed: isPublishing
                                  ? null
                                  : () => _tapKeepForever(context, ref),
                              child: isPublishing
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(context.l10n.wrapUp_keepForever),
                            ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A soft dark backdrop so HUD controls stay legible over any part of the
/// film, without a hard bar cutting across the frame.
class _HudScrim extends StatelessWidget {
  const _HudScrim({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.scrim,
        shape: BoxShape.circle,
      ),
      child: child,
    );
  }
}
