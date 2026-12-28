import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/async_error_retry_scaffold.dart';
import '../../../../core/widgets/glass/glass_icon_button.dart';
import '../../../../core/widgets/glass/glass_pinned_top_bar.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../expense/presentation/providers/expense_providers.dart';
import '../../../expense/presentation/expense_sheet/expense_sheet.dart';
import '../../../quest/presentation/widgets/manage_memory_sheet.dart';
import '../../../wrap_up/presentation/controllers/wrap_up_controller.dart';
import '../../../wrap_up/presentation/film/timeline/template_timeline.dart';
import '../../../wrap_up/presentation/widgets/film_out_of_date_chip.dart';
import '../../domain/entities/kept_memory.dart';
import '../kept_memory_labels.dart';
import '../providers/kept_memory_provider.dart';
import '../widgets/kept_memory_actions.dart';
import '../widgets/kept_memory_day_chapter.dart';
import '../widgets/kept_memory_hero.dart';
import '../widgets/kept_memory_plan_card.dart';
import 'kept_memory_viewer_page.dart';

const _sidePadding = 22.0;

/// Every photo and note from a kept memory, day by day, with the film on
/// top (#279, docs/design/kept-memory/KEPT_MEMORY_PAGE_SPEC.md option 1b).
/// Read-only: nothing here edits the memory — except offering to rebuild
/// the film once its photos changed (#294).
class KeptMemoryPage extends ConsumerWidget {
  const KeptMemoryPage({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memoryAsync = ref.watch(keptMemoryProvider(tripId));
    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppGradients.screenGroundRadial(
            AppGradients.groundTopLandingAuth,
          ),
        ),
        child: memoryAsync.when(
          loading: () => GlassPinnedTopBar(
            bar: GlassTopBar(left: _backButton(context)),
            child: const Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => GlassPinnedTopBar(
            bar: GlassTopBar(left: _backButton(context)),
            child: AsyncErrorRetryScaffold(
              message: presentationFailureMessage(error, context.l10n),
              onRetry: () => ref.invalidate(keptMemoryProvider(tripId)),
            ),
          ),
          data: (memory) => _KeptMemoryScroll(memory: memory),
        ),
      ),
    );
  }
}

GlassIconButton _backButton(BuildContext context) => GlassIconButton.back(
  key: const Key('kept-memory-back'),
  semanticLabel: context.l10n.common_back,
  onPressed: () =>
      context.canPop() ? context.pop() : context.goNamed(RouteNames.home),
);

class _KeptMemoryScroll extends ConsumerStatefulWidget {
  const _KeptMemoryScroll({required this.memory});

  final KeptMemory memory;

  @override
  ConsumerState<_KeptMemoryScroll> createState() => _KeptMemoryScrollState();
}

class _KeptMemoryScrollState extends ConsumerState<_KeptMemoryScroll> {
  /// The top bar's fade and title wait until the hero has scrolled away.
  final _heroKey = GlobalKey();

  KeptMemory get memory => widget.memory;
  String get _tripId => memory.trip.id;

  // ⋯ → the edit sheet (#484): a kept film's memory changes only its name
  // and cover; the page and the film reload to show them (the film plays
  // under the new name).
  Future<void> _more() async {
    final deleted = await ManageMemorySheet.show(
      context,
      tripId: _tripId,
      onAddExpense: () => _addExpense(),
    );
    if (!mounted) return;
    if (deleted == true) {
      context.goNamed(RouteNames.home);
      return;
    }
    ref
      ..invalidate(keptMemoryProvider(_tripId))
      ..invalidate(wrapUpControllerProvider(_tripId));
  }

  Future<void> _addExpense() async {
    final result = await ref.read(expenseRepositoryProvider).getSummaries();
    if (!mounted) return;
    result.fold(
      (failure) => showErrorSnackbar(
        context,
        message: presentationFailureMessage(failure, context.l10n),
      ),
      (summaries) => ExpenseSheet.show(
        context,
        trips: summaries,
        initialTripId: _tripId,
      ),
    );
  }

  void _playFilm() => context.pushNamed(
    RouteNames.tripWrapUp,
    pathParameters: {'tripId': _tripId},
    queryParameters: {RouteQuery.from: RouteQuery.fromMemory},
  );

  void _openViewer(int index, {bool autoplay = false}) =>
      KeptMemoryViewerPage.show(
        context,
        memory: memory,
        initialIndex: index,
        autoplay: autoplay,
      );

  @override
  Widget build(BuildContext context) {
    // Watching the film here also keeps it loaded, so "Play the film"
    // opens without a second wait. A kept film is frozen — no AI call.
    final film = ref.watch(wrapUpControllerProvider(_tripId)).value;
    final filmDuration = film == null
        ? null
        : Duration(
            milliseconds: (TemplateTimeline.forWrapUp(film.wrapUp).total * 1000)
                .round(),
          );
    final keptAt = memory.trip.wrapUpPublishedAt;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return GlassPinnedTopBar(
      heroKey: _heroKey,
      bar: GlassTopBar(
        left: _backButton(context),
        title: memory.trip.name,
        right: GlassIconButton.more(
          key: const Key('kept-memory-more'),
          semanticLabel: context.l10n.keptMemory_more,
          onPressed: _more,
        ),
      ),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: KeptMemoryHero(key: _heroKey, memory: memory),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              _sidePadding,
              20,
              _sidePadding,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: KeptMemoryActions(
                filmDuration: filmDuration,
                onPlayFilm: () => _playFilm(),
                onSlideshow: memory.photos.isEmpty
                    ? null
                    : () => _openViewer(0, autoplay: true),
              ),
            ),
          ),
          if (film?.isOutOfDate ?? false)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                _sidePadding,
                12,
                _sidePadding,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: Center(child: FilmOutOfDateChip(tripId: _tripId)),
              ),
            ),
          SliverList.builder(
            itemCount: memory.days.length,
            itemBuilder: (context, index) => Padding(
              padding: EdgeInsets.only(top: index == 0 ? 30 : 34),
              child: KeptMemoryDayChapter(
                day: memory.days[index],
                onOpenPhoto: (photoIndex) => _openViewer(photoIndex),
              ),
            ),
          ),
          if (memory.plan.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                _sidePadding,
                34,
                _sidePadding,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: KeptMemoryPlanCard(plan: memory.plan),
              ),
            ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              _sidePadding,
              26,
              _sidePadding,
              48 + bottomInset,
            ),
            sliver: SliverToBoxAdapter(
              child: Text(
                (keptAt == null
                        ? context.l10n.home_keptForever
                        : context.l10n.keptMemory_since(
                            KeptMemoryLabels.keptDate(
                              keptAt,
                              context.l10n.localeName,
                            ),
                          ))
                    .toUpperCase(),
                textAlign: TextAlign.center,
                style: AppTypography.mono,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
