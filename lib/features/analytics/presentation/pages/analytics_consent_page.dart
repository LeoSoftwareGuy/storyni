import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_wide_button.dart';
import '../../../storyni_director/presentation/widgets/director_fact.dart';
import '../../../storyni_director/presentation/widgets/director_icon.dart';
import '../controllers/analytics_consent_controller.dart';

/// "Help improve Storyni" (#670), once per account on each phone, right
/// after the Storyni Director's screen. No Back and no Close: it has two
/// answers of one size, and the router goes on when one is given.
class AnalyticsConsentPage extends ConsumerWidget {
  const AnalyticsConsentPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    void answer({required bool allowed}) => ref
        .read(analyticsConsentControllerProvider.notifier)
        .answer(allowed: allowed);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppGradients.screenGroundRadial(
            AppGradients.groundTopBonusProfile,
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              math.max(16, MediaQuery.viewPaddingOf(context).bottom - 6),
            ),
            child: Column(
              children: [
                const Expanded(child: _Body()),
                const SizedBox(height: AppSpacing.md),
                GlassWideButton.tinted(
                  key: const Key('analytics-allow'),
                  label: l10n.analytics_allow,
                  onPressed: () => answer(allowed: true),
                ),
                const SizedBox(height: 10),
                GlassWideButton(
                  key: const Key('analytics-not-now'),
                  label: l10n.analytics_notNow,
                  onPressed: () => answer(allowed: false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Centred over the buttons; scrolls when it doesn't fit.
class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const gap = SizedBox(height: AppSpacing.md);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.analytics_headline,
                textAlign: TextAlign.center,
                style: AppTypography.directorHeadline(isCompact: false),
              ),
            ),
            gap,
            Text(
              l10n.analytics_sentence,
              textAlign: TextAlign.center,
              style: AppTypography.directorSentence,
            ),
            const SizedBox(height: AppSpacing.xl),
            DirectorFact(DirectorIconShape.sent, l10n.analytics_factSent),
            gap,
            DirectorFact(DirectorIconShape.notSent, l10n.analytics_factNever),
            gap,
            DirectorFact(DirectorIconShape.shield, l10n.analytics_factWhere),
          ],
        ),
      ),
    );
  }
}
