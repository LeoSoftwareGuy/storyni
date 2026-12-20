import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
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

  /// Its distance from the screen's bottom (§4): 34, 22 on a small phone.
  static double bottomFor(Size screen) => isSmall(screen) ? 22 : 34;

  /// An iPhone SE class screen (375 × 667).
  static bool isSmall(Size screen) => screen.height < 700;

  static const _radius = BorderRadius.all(Radius.circular(26));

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
    final small = FilmPreviewEndCard.isSmall(MediaQuery.sizeOf(context));
    // The glass card (§3): navy .82 over an 18 px blur, radius 26.
    final card = ClipRRect(
      key: const Key('film-preview-end-card'),
      borderRadius: FilmPreviewEndCard._radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.glassCard,
            borderRadius: FilmPreviewEndCard._radius,
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
            child: _content(context, l10n, primary, small),
          ),
        ),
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

  Widget _content(
    BuildContext context,
    AppLocalizations l10n,
    ({String label, VoidCallback onTap})? primary,
    bool small,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.filmPreview_headline,
          style: AppTypography.serif(
            fontSize: small ? 24 : 27,
            color: AppColors.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          widget.dataLine,
          key: const Key('film-preview-data-line'),
          style: AppTypography.bodyEmphasis.copyWith(
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        if (primary != null) ...[
          const SizedBox(height: 10),
          // 54 tall, growing to two lines rather than truncating (§9).
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: 54,
            ),
            child: ElevatedButton(
              key: const Key('film-preview-primary'),
              onPressed: widget.isBusy ? null : primary.onTap,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
              ),
              child: widget.isBusy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      primary.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                    ),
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
    );
  }
}
