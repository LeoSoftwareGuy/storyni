import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/places/place_index_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/announce.dart';
import '../../../../core/utils/app_haptics.dart';
import '../../../../core/widgets/show_failure_snackbar.dart';
import '../../../notifications/presentation/widgets/notification_permission_prompt.dart';
import '../../domain/entities/trip_place.dart';
import '../controllers/create_memory_controller.dart';
import '../controllers/create_memory_state.dart';
import '../journey/journey_choreography.dart';
import '../mutations/trip_mutations.dart';
import '../widgets/cover_options.dart';
import '../widgets/create/create_cover_step.dart';
import '../widgets/create/create_dates_step.dart';
import '../widgets/create/create_footer.dart';
import '../widgets/create/create_name_step.dart';
import '../widgets/create/create_vibes_step.dart';
import '../widgets/create/create_where_step.dart';
import '../widgets/create/sky_band.dart';
import '../widgets/create/sky_stations.dart';

/// New memory: five short steps — Cover, Name, Where, Dates, Vibes — with
/// Back and a primary button that reads Skip while an optional step is
/// empty. Name and dates are required. Create-memory spec § 1.
class CreateMemoryPage extends ConsumerStatefulWidget {
  const CreateMemoryPage({this.today, super.key});

  /// Today for the Dates step; the clock by default.
  final DateTime? today;

  @override
  ConsumerState<CreateMemoryPage> createState() => _CreateMemoryPageState();
}

class _CreateMemoryPageState extends ConsumerState<CreateMemoryPage> {
  String _stepName(CreateStep step) {
    final l10n = context.l10n;
    return switch (step) {
      CreateStep.cover => l10n.createMemory_stepCover,
      CreateStep.name => l10n.createMemory_stepName,
      CreateStep.where => l10n.createMemory_stepWhere,
      CreateStep.dates => l10n.createMemory_stepDates,
      CreateStep.vibes => l10n.createMemory_stepVibes,
    };
  }

  void _announceStep(CreateStep step) {
    final l10n = context.l10n;
    var message = l10n.createMemory_announceStep(
      step.index + 1,
      CreateStep.count,
      _stepName(step),
    );
    if (!step.isRequired) {
      message = l10n.createMemory_announceOptional(message);
    }
    announce(context, message);
  }

  Future<void> _onPrimary() async {
    final controller = ref.read(createMemoryControllerProvider.notifier);
    final outcome = controller.advance();
    switch (outcome) {
      case AdvanceOutcome.advanced:
        _announceStep(ref.read(createMemoryControllerProvider).step);
      case AdvanceOutcome.blocked:
        AppHaptics.validation();
      case AdvanceOutcome.ready:
        await _submit();
    }
  }

  Future<void> _submit() async {
    final draft = ref.read(createMemoryControllerProvider);
    // The Dates step won't advance without both, so both are set here.
    final start = draft.start!;
    final end = draft.end!;
    final coverId = draft.coverId ?? suggestedCover(draft.vibes).id;
    final destination = draft.destination.trim();
    // Typed exactly as a listed place ("Tallinn, Estonia") counts as picked.
    final place =
        draft.place ??
        (destination.isEmpty
            ? null
            : ref.read(placeIndexProvider).value?.exactMatch(destination));
    final choreography = ref.read(journeyChoreographyProvider);
    final animate = choreography.isAttached;
    if (animate) choreography.expectLanding();
    try {
      await runCreateMemory(
        ref: ref,
        name: draft.name.trim(),
        destination: destination.isEmpty ? null : destination,
        place: place == null ? null : TripPlace.fromPlace(place),
        // The memory's days are calendar dates, not instants.
        startDate: DateTime(start.year, start.month, start.day),
        endDate: DateTime(end.year, end.month, end.day),
        vibes: draft.vibes.toList(),
        // Always a sensible bundled fallback, even when a custom cover is
        // also given — runCreateMemory keeps it if the upload step fails,
        // so trip creation itself is never blocked by that (issue #81).
        coverImagePath: assetCoverImagePath(coverId),
        coverImageBytes: draft.customCoverBytes,
      );
    } catch (_) {
      // Surfaced to the user via the mutation's MutationError state below.
      if (animate) choreography.cancelLanding();
      return;
    }
    if (!mounted) return;
    if (animate) {
      // The finish plays on over Home; this screen leaves at 700 ms. The
      // reminders prompt (#307) waits until the balloon is home.
      await choreography.startFinish();
      if (mounted) context.pop();
      return;
    }
    AppHaptics.created();
    // The memory's reminders are what the permission is for (#307), so ask
    // here, once. A no-op after the first time it's shown.
    await NotificationPermissionPrompt.maybeShow(context, ref);
    if (!mounted) return;
    context.pop();
  }

  Widget _stepBody(CreateStep step) => switch (step) {
    CreateStep.cover => const CreateCoverStep(),
    CreateStep.name => const CreateNameStep(),
    CreateStep.where => const CreateWhereStep(),
    CreateStep.dates => CreateDatesStep(today: widget.today),
    CreateStep.vibes => const CreateVibesStep(),
  };

  @override
  Widget build(BuildContext context) {
    ref.listen<MutationState<dynamic>>(createMemoryMutation, (previous, next) {
      if (next is MutationError) {
        showFailureSnackbar(context, next.error);
      }
    });
    final isLoading = ref.watch(createMemoryMutation) is MutationPending;
    final draft = ref.watch(createMemoryControllerProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final choreography = ref.watch(journeyChoreographyProvider);

    // A tap anywhere skips a running take-off or finish and still reaches
    // what was tapped.
    // Leaving without a memory (✕, back swipe, system back) lifts Home out
    // of its sink; the finish's own pop is a no-op here.
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) choreography.cancelJourney();
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => choreography.skip(),
        child: Scaffold(
          // Transparent: Home shows through while the journey fades in/out.
          backgroundColor: Colors.transparent,
          body: AnimatedBuilder(
            animation: choreography.listenable,
            builder: (context, _) => _buildJourney(
              context,
              draft: draft,
              isLoading: isLoading,
              reduceMotion: reduceMotion,
              choreography: choreography,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildJourney(
    BuildContext context, {
    required CreateMemoryState draft,
    required bool isLoading,
    required bool reduceMotion,
    required JourneyChoreography choreography,
  }) {
    final curves = choreography.curves;
    final takeoff = choreography.takeoffValue;
    final finish = choreography.finishValue;
    final isFinishing = choreography.phase == JourneyPhase.finish;

    // How far each part is in/out (take-off brings them in, finish drops
    // them away).
    final fall = curves.finishContentFall.transform(finish);
    Widget rise(Interval interval, Widget child) {
      final shown = interval.transform(takeoff);
      final dy = reduceMotion ? 0.0 : (1 - shown) * 22 + fall * 28;
      return Opacity(
        opacity: (shown * (1 - fall)).clamp(0, 1),
        child: Transform.translate(offset: Offset(0, dy), child: child),
      );
    }

    final background =
        curves.takeoffBackground.transform(takeoff) *
        (1 - curves.finishBackgroundFade.transform(finish));
    final skyOpacity = 1 - curves.finishSkyFade.transform(finish);
    final skyReveal = curves.takeoffSkyUnroll.transform(takeoff);

    return Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: background.clamp(0, 1),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppGradients.screenGroundRadial(
                  AppGradients.groundTopLandingAuth,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Opacity(
            opacity: skyOpacity.clamp(0, 1),
            // The band unrolls down from the top edge.
            child: ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: skyReveal.clamp(0, 1),
                child: SkyBand(
                  station: draft.step.index,
                  showBalloon: takeoff >= 1 && !isFinishing,
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Column(
            children: [
              SizedBox(
                height: SkyMetrics.height,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    // Under the status bar, over the sky.
                    padding: EdgeInsets.only(
                      top: MediaQuery.paddingOf(context).top + 3,
                    ),
                    child: rise(
                      curves.takeoffContent,
                      _JourneyHeader(
                        step: draft.step,
                        onCancel: () => context.pop(),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: rise(
                  curves.takeoffContent,
                  AnimatedSwitcher(
                    duration: Duration(milliseconds: reduceMotion ? 200 : 260),
                    switchInCurve: const Cubic(.2, .8, .2, 1),
                    transitionBuilder: (child, animation) {
                      final fade = FadeTransition(
                        opacity: animation,
                        child: child,
                      );
                      if (reduceMotion) return fade;
                      // 18 px in from the direction of travel.
                      final dx = (draft.movedForward ? 18 : -18) / 400;
                      return SlideTransition(
                        position: Tween(
                          begin: Offset(dx, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: fade,
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey(draft.step),
                      child: _stepBody(draft.step),
                    ),
                  ),
                ),
              ),
              rise(
                curves.takeoffFooter,
                CreateFooter(
                  draft: draft,
                  isLoading: isLoading,
                  onBack: ref
                      .read(createMemoryControllerProvider.notifier)
                      .back,
                  onPrimary: _onPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JourneyHeader extends StatelessWidget {
  const _JourneyHeader({required this.step, required this.onCancel});

  final CreateStep step;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 22, 0),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: l10n.common_cancel,
            excludeSemantics: true,
            child: InkWell(
              onTap: onCancel,
              customBorder: const CircleBorder(),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.tint(AppColors.background, .55),
                ),
                child: const Icon(
                  Icons.close,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            l10n
                .createMemory_stepOf(step.index + 1, CreateStep.count)
                .toUpperCase(),
            style: AppTypography.mono.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
