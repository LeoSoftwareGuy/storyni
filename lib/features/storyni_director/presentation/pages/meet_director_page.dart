import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_wide_button.dart';
import '../controllers/director_onboarding_controller.dart';
import '../widgets/director_balloon.dart';
import '../widgets/director_fact.dart';
import '../widgets/director_icon.dart';
import '../widgets/director_sent_link.dart';
import '../widgets/director_stage.dart';

/// "Meet the Storyni Director", once per account right after sign-up (#672,
/// STORYNI-DIRECTOR.md §1). No Back and no Close: it has two answers, and
/// the router goes on when one is given.
class MeetDirectorPage extends ConsumerWidget {
  const MeetDirectorPage({super.key});

  static const double _shortScreen = 700;
  static const double _side = 24;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isShort = MediaQuery.sizeOf(context).height < _shortScreen;
    void answer({required bool enabled}) => ref
        .read(directorOnboardingControllerProvider.notifier)
        .answer(enabled: enabled);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppGradients.screenGroundRadial(
            AppGradients.groundTopBonusProfile,
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _Body(isShort: isShort)),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  _side,
                  0,
                  _side,
                  math.max(16, MediaQuery.viewPaddingOf(context).bottom - 6),
                ),
                child: Column(
                  children: [
                    GlassWideButton.filled(
                      key: const Key('meet-director-turn-on'),
                      label: l10n.director_turnOn,
                      onPressed: () => answer(enabled: true),
                    ),
                    SizedBox(height: isShort ? 8 : 10),
                    GlassWideButton(
                      key: const Key('meet-director-not-now'),
                      label: l10n.director_notNow,
                      onPressed: () => answer(enabled: false),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Everything over the buttons. The animation takes the height that's left;
/// at its minimum the body scrolls, and its end fades out.
class _Body extends StatelessWidget {
  const _Body({required this.isShort});

  final bool isShort;

  static const double _fade = 28;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(child: _content(context)),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: _fade,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.tint(AppColors.background, 0),
                  AppColors.background,
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _content(BuildContext context) {
    final l10n = context.l10n;
    final sentence = AppTypography.directorSentence;
    final factGap = SizedBox(height: isShort ? 7 : 9);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MeetDirectorPage._side,
        18,
        MeetDirectorPage._side,
        _fade,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isShort) ...[
            const Center(child: DirectorBalloon()),
            const SizedBox(height: 8),
          ],
          Text(
            l10n.director_kicker.toUpperCase(),
            textAlign: TextAlign.center,
            style: AppTypography.directorEyebrow,
          ),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(
              l10n.director_headline,
              textAlign: TextAlign.center,
              style: AppTypography.directorHeadline(isCompact: isShort),
            ),
          ),
          SizedBox(height: isShort ? 6 : 10),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Text(
                l10n.director_sentence,
                textAlign: TextAlign.center,
                style: isShort
                    ? sentence.copyWith(fontSize: 14, height: 1.45)
                    : sentence,
              ),
            ),
          ),
          SizedBox(height: isShort ? 10 : 16),
          Expanded(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: isShort ? 132 : 150),
              child: const DirectorStage(),
            ),
          ),
          SizedBox(height: isShort ? 10 : 16),
          DirectorFact(
            DirectorIconShape.photos,
            l10n.director_factSent,
            isCompact: isShort,
          ),
          factGap,
          DirectorFact(
            DirectorIconShape.shield,
            l10n.director_factTraining,
            isCompact: isShort,
          ),
          factGap,
          DirectorFact(
            DirectorIconShape.clapperboard,
            l10n.director_factProvider,
            isCompact: isShort,
          ),
          SizedBox(height: isShort ? 0 : 10),
          const Center(child: DirectorSentLink()),
        ],
      ),
    );
  }
}
