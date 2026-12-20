import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_radius.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/film_preview_days.dart';

/// The end card's data line (#600, FILM_PASSES.md §4): "Days 2–6 · 52
/// more seconds", "Day 6 · …", or only the time ("52 more seconds", its
/// first letter capitalised) for a single-day memory or a one-chapter
/// film. From 60 s: "1 min 12 s more".
String filmPreviewDataLine(
  AppLocalizations l10n,
  FilmPreviewDays? days,
  double remainingSeconds,
) {
  final seconds = remainingSeconds.round().clamp(0, 1 << 30);
  final time = seconds >= 60
      ? l10n.filmPreview_moreMinutes(seconds ~/ 60, seconds % 60)
      : l10n.filmPreview_moreSeconds(seconds);
  if (days == null || !days.hasDays) {
    return time.isEmpty ? time : time[0].toUpperCase() + time.substring(1);
  }
  final from = days.fromDay!;
  final dayPart = days.isOneDay
      ? l10n.filmPreview_day(from)
      : l10n.filmPreview_days(from, days.lastDay);
  return l10n.filmPreview_dataLine(dayPart, time);
}

/// The card a preview ends on (#600, FILM_PASSES.md §4): "Watch the whole
/// film", the data line, and the actions. It rises in 450 ms after the
/// freeze starts (60 pt → 0, fading in over 250 ms); with Reduce Motion it
/// appears in place.
///
/// PR 2 of #600 (film): the card works with the app's tokens; its final
/// styling and the options sheet behind "Unlock your full film" come in
/// PR 3–4. [onUnlockOptions] null hides that action.
class FilmPreviewEndCard extends StatefulWidget {
  const FilmPreviewEndCard({
    required this.dataLine,
    required this.hasPasses,
    required this.onUsePass,
    required this.onNotNow,
    this.onUnlockOptions,
    this.isBusy = false,
    super.key,
  });

  final String dataLine;
  final bool hasPasses;
  final VoidCallback onUsePass;
  final VoidCallback onNotNow;
  final VoidCallback? onUnlockOptions;

  /// A pass is being spent: the primary action waits.
  final bool isBusy;

  static const appearDelay = Duration(milliseconds: 450);
  static const appear = Duration(milliseconds: 250);
  static const rise = 60.0;

  @override
  State<FilmPreviewEndCard> createState() => _FilmPreviewEndCardState();
}

class _FilmPreviewEndCardState extends State<FilmPreviewEndCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: FilmPreviewEndCard.appear,
  );
  Timer? _delay;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _in.value = 1;
    } else {
      _delay = Timer(FilmPreviewEndCard.appearDelay, () {
        if (mounted) unawaited(_in.forward());
      });
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final primary = widget.hasPasses
        ? (label: l10n.filmPreview_usePass, onTap: widget.onUsePass)
        : widget.onUnlockOptions == null
        ? null
        : (label: l10n.filmPreview_unlock, onTap: widget.onUnlockOptions!);
    final card = Container(
      key: const Key('film-preview-end-card'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: AppRadius.mediaRadius,
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.filmPreview_headline,
            style: AppTypography.screenTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            widget.dataLine,
            key: const Key('film-preview-data-line'),
            style: AppTypography.bodyEmphasis.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          if (primary != null) ...[
            const SizedBox(height: AppSpacing.base),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                key: const Key('film-preview-primary'),
                onPressed: widget.isBusy ? null : primary.onTap,
                child: widget.isBusy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(primary.label),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: 44,
            child: TextButton(
              key: const Key('film-preview-not-now'),
              onPressed: widget.onNotNow,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
              ),
              child: Text(l10n.filmPreview_notNow),
            ),
          ),
        ],
      ),
    );
    return AnimatedBuilder(
      animation: _in,
      child: card,
      builder: (context, child) {
        final t = Curves.easeOut.transform(_in.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, FilmPreviewEndCard.rise * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}
