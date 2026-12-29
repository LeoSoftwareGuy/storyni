import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/bottom_sheet_chrome.dart';
import '../../../../core/widgets/glass/glass_icon_button.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../../../analytics/domain/analytics_event.dart';
import '../../../analytics/presentation/controllers/analytics_consent_controller.dart';
import '../../../journal/presentation/widgets/note_page/hand_drawn_balloon.dart';
import '../../domain/entities/film_option_entity.dart';
import '../../domain/entities/film_purchase_result.dart';
import '../controllers/film_credit_watch.dart';
import '../providers/subscription_providers.dart';
import 'film_option_card.dart';

/// What the options sheet ended with: the film it was opened for is now
/// full, Pro is active, and the pass balance. Null: closed with nothing
/// bought.
class FilmOptionsOutcome extends Equatable {
  const FilmOptionsOutcome({
    required this.filmUnlocked,
    required this.isPro,
    required this.passes,
  });

  final bool filmUnlocked;
  final bool isPro;
  final int passes;

  @override
  List<Object?> get props => [filmUnlocked, isPro, passes];
}

/// The film line under the title (FILM_PASSES.md §5): "LAPLAND TRIP · 5
/// CHAPTERS · 1:19". Only from a preview.
class FilmOptionsFilmLine extends Equatable {
  const FilmOptionsFilmLine({
    required this.name,
    required this.chapters,
    required this.seconds,
  });

  final String name;
  final int chapters;
  final double seconds;

  String label(AppLocalizations l10n) {
    final s = seconds.round();
    final length = '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
    return [
      name,
      if (chapters > 0) l10n.filmOptions_chapters(chapters),
      length,
    ].join(' · ').toUpperCase();
  }

  @override
  List<Object?> get props => [name, chapters, seconds];
}

enum _Phase { options, buying, success, failed, pending, confirming }

/// The options sheet (#600, FILM_PASSES.md §5–§6): Film pass, 3 Film
/// passes, Pro, with the store's prices; the primary button follows the
/// selection. It opens from a preview's end card (with [tripId]: buying
/// unlocks that film) and from Profile ([fromProfile], PR 4).
///
/// Buying shows the store; the server credits the purchase and, from a
/// preview, spends a pass on the film. Success holds its frame for 1.2 s,
/// then the sheet closes with a [FilmOptionsOutcome].
class FilmOptionsSheet extends ConsumerStatefulWidget {
  const FilmOptionsSheet({
    this.tripId,
    this.fromProfile = false,
    this.filmLine,
    this.onAwaitingCredit,
    super.key,
  });

  final String? tripId;
  final bool fromProfile;
  final FilmOptionsFilmLine? filmLine;

  /// A purchase the server hasn't credited yet (Ask to Buy, or "Almost
  /// there"). The sheet keeps looking while it's open; the caller keeps
  /// looking once it's closed, so the film still unlocks without a tap.
  final void Function(FilmCreditWait wait)? onAwaitingCredit;

  /// How long the success frame shows before the sheet drops.
  static const successHold = Duration(milliseconds: 1200);

  static Future<FilmOptionsOutcome?> show(
    BuildContext context, {
    String? tripId,
    bool fromProfile = false,
    FilmOptionsFilmLine? filmLine,
    void Function(FilmCreditWait wait)? onAwaitingCredit,
  }) => showAppBottomSheet<FilmOptionsOutcome>(
    context: context,
    topGap: 60,
    builder: (_) => FilmOptionsSheet(
      tripId: tripId,
      fromProfile: fromProfile,
      filmLine: filmLine,
      onAwaitingCredit: onAwaitingCredit,
    ),
  );

  @override
  ConsumerState<FilmOptionsSheet> createState() => _FilmOptionsSheetState();
}

class _FilmOptionsSheetState extends ConsumerState<FilmOptionsSheet> {
  List<FilmOptionEntity>? _options;
  bool _loadingOptions = true;
  FilmOptionKind? _selected;
  _Phase _phase = _Phase.options;
  FilmOptionsOutcome? _outcome;
  bool _restoring = false;
  bool _restoreNone = false;
  Timer? _close;
  FilmCreditWatch? _watch;

  late final AnalyticsConsentController _analytics;

  /// Nothing is under way or done: closing now is closing without a purchase.
  bool get _isBrowsing => _phase == _Phase.options || _phase == _Phase.failed;

  Map<AnalyticsProperty, Object> get _trackedSource => {
    AnalyticsProperty.source: widget.fromProfile ? 'profile' : 'preview',
  };

  void _trackPurchase(FilmOptionKind kind) => _analytics.track(
    AnalyticsEvent.purchaseCompleted,
    {..._trackedSource, AnalyticsProperty.product: _productOf(kind)},
  );

  static String _productOf(FilmOptionKind kind) => switch (kind) {
    FilmOptionKind.filmPass => 'film_pass_1',
    FilmOptionKind.threePasses => 'film_pass_3',
    FilmOptionKind.pro => 'pro_yearly',
  };

  @override
  void initState() {
    super.initState();
    _analytics = ref.read(analyticsConsentControllerProvider.notifier)
      ..track(AnalyticsEvent.unlockSheetShown, _trackedSource);
    unawaited(_loadOptions());
  }

  @override
  void dispose() {
    if (_isBrowsing) {
      final selected = _selected;
      _analytics.track(AnalyticsEvent.unlockSheetClosed, {
        ..._trackedSource,
        if (selected != null) AnalyticsProperty.product: _productOf(selected),
      });
    }
    _close?.cancel();
    _watch?.stop();
    super.dispose();
  }

  /// Keep looking for the credit while the sheet is open (#603).
  void _await(_Phase phase, FilmCreditWait? wait) {
    setState(() => _phase = phase);
    if (wait == null) return;
    widget.onAwaitingCredit?.call(wait);
    final repo = ref.read(filmPurchaseRepositoryProvider);
    _watch?.stop();
    _watch = FilmCreditWatch(
      check: () async => (await repo.checkCredit(wait)).getOrElse((_) => null),
      onCredited: (done) {
        if (!mounted) return;
        // Ask to Buy, approved: only now was anything paid.
        if (phase == _Phase.pending) _trackPurchase(wait.kind);
        _succeed(
          FilmOptionsOutcome(
            filmUnlocked: done.filmUnlocked,
            isPro: done.isPro,
            passes: done.passes,
          ),
        );
      },
    )..start();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _loadingOptions = true;
      _phase = _Phase.options;
    });
    final result = await ref.read(filmPurchaseRepositoryProvider).getOptions();
    if (!mounted) return;
    result.fold(
      (_) => setState(() {
        _loadingOptions = false;
        _phase = _Phase.failed;
      }),
      (options) => setState(() {
        _loadingOptions = false;
        _options = options;
        if (options.isEmpty) {
          _phase = _Phase.failed;
          return;
        }
        // Film pass from a preview, 3 Film passes from Profile; never Pro.
        final want = widget.fromProfile
            ? FilmOptionKind.threePasses
            : FilmOptionKind.filmPass;
        _selected = options.any((o) => o.kind == want)
            ? want
            : options
                  .firstWhere(
                    (o) => o.kind != FilmOptionKind.pro,
                    orElse: () => options.first,
                  )
                  .kind;
      }),
    );
  }

  FilmOptionEntity? get _selectedOption =>
      _options?.where((o) => o.kind == _selected).firstOrNull;

  Future<void> _buy() async {
    final option = _selectedOption;
    if (option == null || _phase == _Phase.buying) return;
    setState(() {
      _phase = _Phase.buying;
      _restoreNone = false;
    });
    final result = await ref
        .read(filmPurchaseRepositoryProvider)
        .buy(option, tripId: widget.tripId);
    // Charged, credited yet or not, and also if the sheet was closed.
    if (result.toNullable() is FilmPurchaseDone) _trackPurchase(option.kind);
    if (!mounted) return;
    result.fold(
      (_) => setState(() => _phase = _Phase.failed),
      (r) => switch (r) {
        FilmPurchaseCancelled() => setState(() => _phase = _Phase.options),
        FilmPurchasePending(:final wait) => _await(_Phase.pending, wait),
        FilmPurchaseDone(confirmed: false, :final wait) => _await(
          _Phase.confirming,
          wait,
        ),
        FilmPurchaseDone() => _succeed(
          FilmOptionsOutcome(
            filmUnlocked: r.filmUnlocked,
            isPro: r.isPro,
            passes: r.passes,
          ),
        ),
      },
    );
  }

  Future<void> _restore() async {
    if (_restoring || _phase == _Phase.buying) return;
    setState(() {
      _restoring = true;
      _restoreNone = false;
    });
    final result = await ref
        .read(filmPurchaseRepositoryProvider)
        .restore(tripId: widget.tripId);
    if (!mounted) return;
    setState(() => _restoring = false);
    result.fold((_) => setState(() => _phase = _Phase.failed), (r) {
      if (!r.found) {
        setState(() => _restoreNone = true);
        return;
      }
      _succeed(
        FilmOptionsOutcome(
          filmUnlocked: r.filmUnlocked,
          isPro: r.isPro,
          passes: r.passes,
        ),
      );
    });
  }

  void _succeed(FilmOptionsOutcome outcome) {
    setState(() {
      _phase = _Phase.success;
      _outcome = outcome;
    });
    _close = Timer(FilmOptionsSheet.successHold, () {
      if (mounted) Navigator.of(context).pop(outcome);
    });
  }

  Future<void> _open(Uri uri) async {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final body = switch (_phase) {
      _ when _loadingOptions => const Padding(
        padding: EdgeInsets.all(AppSpacing.xxl),
        child: Center(child: CircularProgressIndicator()),
      ),
      _Phase.success => _successFrame(l10n),
      _Phase.failed => _messageFrame(
        key: const Key('film-options-failed'),
        icon: Icons.wifi_off_rounded,
        title: l10n.filmOptions_failedTitle,
        line: l10n.filmOptions_failedLine,
        retry: _options == null || _options!.isEmpty ? _loadOptions : _buy,
      ),
      _Phase.pending => _messageFrame(
        key: const Key('film-options-pending'),
        icon: Icons.hourglass_top_rounded,
        title: l10n.filmOptions_pendingTitle,
        line: l10n.filmOptions_pendingLine,
      ),
      _Phase.confirming => _messageFrame(
        key: const Key('film-options-confirming'),
        icon: Icons.hourglass_top_rounded,
        title: l10n.filmOptions_confirmingTitle,
        line: l10n.filmOptions_confirmingLine,
      ),
      _Phase.options || _Phase.buying => _optionsFrame(l10n),
    };
    // Full width, so the close button keeps to the sheet's corner when the
    // frame is only a few centred lines (#610).
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: SizedBox(width: double.infinity, child: body),
        ),
        // Always reachable, also while the store is open.
        Positioned(
          top: 0,
          right: GlassTopBar.sideInset,
          child: GlassIconButton.close(
            key: const Key('film-options-close'),
            semanticLabel: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }

  Widget _title(String text) {
    final compact = MediaQuery.sizeOf(context).width < 380;
    return Padding(
      padding: const EdgeInsets.only(right: 50),
      child: Text(
        text,
        style: AppTypography.serif(
          fontSize: compact ? 24 : 27,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _optionsFrame(AppLocalizations l10n) {
    final options = _options ?? const [];
    final buying = _phase == _Phase.buying;
    final selected = _selectedOption;
    final links = ref.watch(filmPassLinksProvider);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _title(
            widget.fromProfile
                ? l10n.filmOptions_titleProfile
                : l10n.filmOptions_title,
          ),
          if (!widget.fromProfile && widget.filmLine != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    widget.filmLine!.label(l10n),
                    key: const Key('film-options-film-line'),
                    style: AppTypography.mono.copyWith(
                      fontSize: 9.5,
                      color: AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.base),
          for (final option in options) ...[
            FilmOptionCard(
              key: Key('film-option-${option.kind.name}'),
              title: _titleOf(option.kind, l10n),
              line: _lineOf(option.kind, l10n),
              price: option.priceString,
              badge: switch (option.kind) {
                FilmOptionKind.threePasses => switch (threePassSaving(
                  options,
                )) {
                  final percent? =>
                    l10n.filmOptions_threeBadge(percent).toUpperCase(),
                  null => null,
                },
                FilmOptionKind.pro => l10n.filmOptions_proBadge.toUpperCase(),
                FilmOptionKind.filmPass => null,
              },
              unit: option.kind == FilmOptionKind.pro
                  ? l10n.filmOptions_perYear
                  : null,
              selected: option.kind == _selected,
              dimmed: buying && option.kind != _selected,
              onTap: buying
                  ? null
                  : () => setState(() {
                      _selected = option.kind;
                      _restoreNone = false;
                    }),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: 54,
            child: ElevatedButton(
              key: const Key('film-options-buy'),
              onPressed: buying || selected == null ? null : _buy,
              child: buying
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            l10n.filmOptions_loading,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    )
                  : Text(selected == null ? '' : _buyLabel(selected, l10n)),
            ),
          ),
          if (selected?.kind == FilmOptionKind.threePasses &&
              !widget.fromProfile) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.filmOptions_threeNote.toUpperCase(),
              textAlign: TextAlign.center,
              style: AppTypography.mono.copyWith(
                fontSize: 9,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (selected?.kind == FilmOptionKind.pro) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.filmOptions_proNote,
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                fontSize: 11.5,
                letterSpacing: 0,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _FooterLink(
                key: const Key('film-options-restore'),
                label: l10n.filmOptions_restore,
                busy: _restoring,
                onTap: buying ? null : _restore,
              ),
              const _Dot(),
              _FooterLink(
                label: l10n.filmOptions_terms,
                onTap: () => _open(links.terms),
              ),
              if (links.privacy != null) ...[
                const _Dot(),
                _FooterLink(
                  label: l10n.filmOptions_privacy,
                  onTap: () => _open(links.privacy!),
                ),
              ],
            ],
          ),
          if (_restoreNone)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                l10n.filmOptions_restoreNone,
                key: const Key('film-options-restore-none'),
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  letterSpacing: 0,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _successFrame(AppLocalizations l10n) {
    final outcome = _outcome;
    final (title, line) = switch (outcome) {
      FilmOptionsOutcome(isPro: true) => (
        l10n.filmOptions_proDoneTitle,
        l10n.filmOptions_proDoneLine,
      ),
      FilmOptionsOutcome(filmUnlocked: true) => (
        l10n.filmOptions_unlockedTitle,
        l10n.filmOptions_unlockedLine,
      ),
      _ => (l10n.filmOptions_passesAdded, null),
    };
    final still = MediaQuery.disableAnimationsOf(context);
    const balloon = HandDrawnBalloon(
      asset: JournalDoodleAssets.balloonLarge,
      width: 44,
    );
    return Padding(
      key: const Key('film-options-success'),
      // The sheet's own bottom padding and the home indicator's inset sit
      // below; no more, so the frame isn't bottom-heavy (#610).
      padding: const EdgeInsets.only(top: AppSpacing.base),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (still)
            balloon
          else
            // The balloon rises in over 250 ms (§6).
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 1, end: 0),
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              builder: (context, t, child) => Opacity(
                opacity: 1 - t,
                child: Transform.translate(
                  offset: Offset(0, 24 * t),
                  child: child,
                ),
              ),
              child: balloon,
            ),
          const SizedBox(height: AppSpacing.base),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.serif(
              fontSize: 24,
              color: AppColors.textPrimary,
            ),
          ),
          if (line != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              line,
              textAlign: TextAlign.center,
              style: AppTypography.bodyEmphasis.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _messageFrame({
    required Key key,
    required IconData icon,
    required String title,
    required String line,
    VoidCallback? retry,
  }) {
    final l10n = context.l10n;
    return Padding(
      key: key,
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: AppSpacing.base),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.serif(
              fontSize: 22,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            line,
            textAlign: TextAlign.center,
            style: AppTypography.bodyEmphasis.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (retry != null) ...[
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                key: const Key('film-options-try-again'),
                onPressed: retry,
                child: Text(l10n.filmOptions_tryAgain),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: 44,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
              ),
              child: Text(l10n.filmPreview_notNow),
            ),
          ),
        ],
      ),
    );
  }

  static String _titleOf(FilmOptionKind kind, AppLocalizations l10n) =>
      switch (kind) {
        FilmOptionKind.filmPass => l10n.filmOptions_passTitle,
        FilmOptionKind.threePasses => l10n.filmOptions_threeTitle,
        FilmOptionKind.pro => l10n.filmOptions_proTitle,
      };

  static String _lineOf(FilmOptionKind kind, AppLocalizations l10n) =>
      switch (kind) {
        FilmOptionKind.filmPass => l10n.filmOptions_passLine,
        FilmOptionKind.threePasses => l10n.filmOptions_threeLine,
        FilmOptionKind.pro => l10n.filmOptions_proLine,
      };

  static String _buyLabel(FilmOptionEntity o, AppLocalizations l10n) =>
      switch (o.kind) {
        FilmOptionKind.filmPass => l10n.filmOptions_buyPass(o.priceString),
        FilmOptionKind.threePasses => l10n.filmOptions_buyThree(o.priceString),
        FilmOptionKind.pro => l10n.filmOptions_buyPro(o.priceString),
      };
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({
    required this.label,
    required this.onTap,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: busy ? null : onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Center(
            widthFactor: 1,
            child: busy
                ? const SizedBox.square(
                    dimension: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    label,
                    style: AppTypography.bodyEmphasis.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3,
      height: 3,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      decoration: const BoxDecoration(
        color: AppColors.textTertiary,
        shape: BoxShape.circle,
      ),
    );
  }
}
