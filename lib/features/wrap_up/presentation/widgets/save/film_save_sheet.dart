import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/utils/announce.dart';
import '../../../../../core/widgets/balloon/balloon_motion.dart';
import '../../film/export/film_save_controller.dart';
import 'film_save_clock.dart';
import 'film_save_path_painter.dart';

/// [progress] as the locale writes a whole percent: "42%", «42 %».
String filmSavePercent(BuildContext context, double progress) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final whole = (progress.clamp(0.0, 1.0) * 100).floor() / 100;
  return NumberFormat.percentPattern(locale).format(whole);
}

/// The Save video sheet (#617, BALLOON-LOADING.md §3): the balloon flies
/// along the path as the frames are encoded, lands on the check when the
/// video is in Photos, and every other state (paused, failed, no space, no
/// Photos access) keeps the same sheet. It has no grabber and can't be
/// swiped away; Cancel and Done close it.
class FilmSaveSheet extends StatefulWidget {
  const FilmSaveSheet({required this.controller, super.key});

  final FilmSaveController controller;

  /// Shows the sheet over the paused film; completes when it closes.
  static Future<void> show(
    BuildContext context,
    FilmSaveController controller,
  ) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.saveSheetScrim,
    builder: (_) => FilmSaveSheet(controller: controller),
  );

  @override
  State<FilmSaveSheet> createState() => _FilmSaveSheetState();
}

class _FilmSaveSheetState extends State<FilmSaveSheet>
    with SingleTickerProviderStateMixin {
  late final FilmSaveClock _clock;
  final _time = ValueNotifier<double>(0);

  FilmSavePathLook _look = FilmSavePathLook.travel;
  double _lookAt = 0;

  /// The landing has finished: the Saved copy and Done show.
  bool _landed = false;

  /// A restart lower down: the balloon flies back from here over 0.4 s.
  double? _flyFrom;
  double _flyAt = 0;
  double _shown = 0;

  /// The last quarter announced (25 %, 50 %, 75 %).
  int _announced = 0;

  static const _flyBack = 0.4;

  FilmSaveController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _clock = FilmSaveClock(this, (seconds) {
      _time.value = seconds;
      // The landing ends on the sheet's own clock: then Saved shows.
      if (_look == FilmSavePathLook.land &&
          _time.value - _lookAt >= BalloonMotion.landSeconds) {
        setState(() {
          _landed = true;
          _look = FilmSavePathLook.landed;
          _lookAt = _time.value;
        });
        announce(context, context.l10n.filmSave_doneHeadline);
      }
    });
    _clock
      ..slow = _c.phase == FilmSavePhase.saving
      ..start();
    _look = _lookFor(_c.phase);
    _landed = _c.phase == FilmSavePhase.saved;
    if (_landed) _look = FilmSavePathLook.landed;
    _c.addListener(_onChange);
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    _clock.dispose();
    _time.dispose();
    super.dispose();
  }

  static FilmSavePathLook _lookFor(FilmSavePhase phase) => switch (phase) {
    FilmSavePhase.saved => FilmSavePathLook.land,
    FilmSavePhase.paused => FilmSavePathLook.paused,
    FilmSavePhase.failed => FilmSavePathLook.failed,
    FilmSavePhase.noSpace ||
    FilmSavePhase.noPermission => FilmSavePathLook.waiting,
    FilmSavePhase.idle ||
    FilmSavePhase.preparing ||
    FilmSavePhase.saving => FilmSavePathLook.travel,
  };

  void _onChange() {
    if (!mounted) return;
    if (_c.phase == FilmSavePhase.idle) {
      // Cancelled: nothing more to show.
      Navigator.of(context).maybePop();
      return;
    }
    // 30 frames a second while the video saves (#633).
    _clock.slow = _c.phase == FilmSavePhase.saving;
    // Once landed it stays on the check.
    final look = _landed && _c.phase == FilmSavePhase.saved
        ? FilmSavePathLook.landed
        : _lookFor(_c.phase);
    final now = _time.value;
    if (look != _look) {
      // Starting again lower than the balloon is: it flies back first.
      if (look == FilmSavePathLook.travel && _shown > _c.progress + 0.01) {
        _flyFrom = _shown;
        _flyAt = now;
      }
      _look = look;
      _lookAt = now;
      _landed = false;
      if (look == FilmSavePathLook.travel) _announced = 0;
    }
    if (_c.phase == FilmSavePhase.saving) {
      final quarter = (_c.progress * 4).floor().clamp(0, 3);
      if (quarter > _announced) {
        _announced = quarter;
        announce(
          context,
          context.l10n.filmSave_announceProgress(
            filmSavePercent(context, quarter / 4),
          ),
        );
      }
    }
    setState(() {});
  }

  /// Where the balloon is drawn, with a fly-back under way.
  double _displayed(double t) {
    final target = _c.progress;
    final from = _flyFrom;
    if (from == null || _look != FilmSavePathLook.travel) return target;
    final v = (t - _flyAt) / _flyBack;
    if (v >= 1) {
      _flyFrom = null;
      return target;
    }
    return BalloonMotion.lerp(from, target, BalloonMotion.easeInOutSine(v));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final phase = _c.phase;
    final pct = filmSavePercent(context, _c.progress);
    final (headline, line) = _copy(l10n, phase, pct);

    return DecoratedBox(
      key: const Key('film-save-sheet'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.buildSkyBottom,
            AppColors.buildSkyMid,
            AppColors.buildSkyTop,
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(
            color: AppColors.textSecondary.withValues(alpha: 0.16),
          ),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: 26, bottom: 18 + math.max(16, bottom)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Semantics(
                // A status region: said once on entering each state.
                key: ValueKey('film-save-headline-$headline'),
                liveRegion: true,
                header: true,
                child: Text(
                  headline,
                  key: const Key('film-save-headline'),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.filmSaveHeadline,
                ),
              ),
            ),
            ExcludeSemantics(
              child: SizedBox(
                height: FilmSavePathPainter.height,
                width: double.infinity,
                child: ValueListenableBuilder<double>(
                  valueListenable: _time,
                  builder: (context, t, _) {
                    final p = _displayed(t);
                    _shown = p;
                    return CustomPaint(
                      painter: FilmSavePathPainter(
                        FilmSavePathFrame(
                          look: _look,
                          progress: p,
                          time: t,
                          phaseTime: t - _lookAt,
                          reduced: reduced,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: line == null
                    ? null
                    : Text(
                        line,
                        key: const Key('film-save-line'),
                        textAlign: TextAlign.center,
                        style: AppTypography.filmSaveLine,
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: _Actions(
                primary: _primary(l10n, phase),
                quiet: _quiet(l10n, phase),
              ),
            ),
          ],
        ),
      ),
    );
  }

  (String, String?) _copy(
    AppLocalizations l10n,
    FilmSavePhase phase,
    String pct,
  ) => switch (phase) {
    FilmSavePhase.saved when _landed => (l10n.filmSave_doneHeadline, null),
    FilmSavePhase.saved => (
      l10n.filmSave_headline,
      l10n.filmSave_line(filmSavePercent(context, 1)),
    ),
    FilmSavePhase.paused => (l10n.filmSave_pausedHeadline(pct), null),
    FilmSavePhase.failed => (l10n.filmSave_failHeadline, null),
    FilmSavePhase.noSpace => (
      l10n.filmSave_spaceHeadline,
      l10n.filmSave_spaceLine(_c.spaceMb),
    ),
    FilmSavePhase.noPermission => (l10n.filmSave_permissionHeadline, null),
    FilmSavePhase.idle ||
    FilmSavePhase.preparing ||
    FilmSavePhase.saving => (l10n.filmSave_headline, l10n.filmSave_line(pct)),
  };

  _Action? _primary(AppLocalizations l10n, FilmSavePhase phase) =>
      switch (phase) {
        // Share · Done (§3.4): Share opens the system share sheet and the
        // sheet stays on Saved; Done closes it (#617 PR 4).
        FilmSavePhase.saved when _landed => _Action(
          l10n.filmSave_share,
          const Key('film-save-share'),
          _c.isSharing ? null : () => unawaited(_c.share()),
        ),
        FilmSavePhase.paused => _Action(
          l10n.filmSave_continue,
          const Key('film-save-continue'),
          () => unawaited(_c.retry()),
        ),
        FilmSavePhase.failed || FilmSavePhase.noSpace => _Action(
          l10n.filmSave_tryAgain,
          const Key('film-save-try-again'),
          () => unawaited(_c.retry()),
        ),
        FilmSavePhase.noPermission => _Action(
          l10n.filmSave_openSettings,
          const Key('film-save-open-settings'),
          () => unawaited(_c.openSettings()),
        ),
        _ => null,
      };

  _Action? _quiet(AppLocalizations l10n, FilmSavePhase phase) =>
      switch (phase) {
        FilmSavePhase.saved when _landed => _Action(
          l10n.filmSave_done,
          const Key('film-save-done'),
          _c.isSharing ? null : _close,
        ),
        FilmSavePhase.saved => null,
        _ => _Action(
          l10n.filmSave_cancel,
          const Key('film-save-cancel'),
          () => unawaited(_c.cancel()),
        ),
      };

  void _close() => Navigator.of(context).maybePop();
}

class _Action {
  const _Action(this.label, this.key, this.onPressed);

  final String label;
  final Key key;

  /// Null while it can't be used (the share sheet is open).
  final VoidCallback? onPressed;
}

/// A 54 pt amber primary button over a 44 pt quiet text button (§3.1).
class _Actions extends StatelessWidget {
  const _Actions({required this.primary, required this.quiet});

  final _Action? primary;
  final _Action? quiet;

  @override
  Widget build(BuildContext context) {
    final p = primary;
    final q = quiet;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (p != null)
          SizedBox(
            height: 54,
            child: ElevatedButton(
              key: p.key,
              onPressed: p.onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17),
                ),
              ),
              child: Text(
                p.label,
                style: AppTypography.buttonLabel.copyWith(
                  fontSize: 15.5,
                  color: AppColors.background,
                ),
              ),
            ),
          ),
        if (q != null)
          SizedBox(
            height: 44,
            child: TextButton(
              key: q.key,
              onPressed: q.onPressed,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
              ),
              child: Text(
                q.label,
                style: AppTypography.buttonLabel.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
