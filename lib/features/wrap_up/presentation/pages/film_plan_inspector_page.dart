import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/async_error_retry_scaffold.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../domain/entities/film_neon_slot.dart';
import '../../domain/entities/film_director_report.dart';
import '../../domain/entities/film_plan_inspection.dart';
import '../controllers/wrap_up_controller.dart';
import '../controllers/wrap_up_state.dart';
import '../film/field_notes/fn_track.dart';
import '../film/first_snow/fs_timeline.dart';
import '../film/film_storyboard.dart';
import '../film/golden_vows/golden_vows_timeline.dart';
import '../../domain/entities/wrap_up_neon_night.dart';
import '../film/neon_night/neon_night_canvas.dart';
import '../film/neon_night/neon_track.dart';
import '../film/sky_story/sky_story.dart';
import '../film/sky_story/sky_story_copy.dart';
import '../film/sky_story/sky_story_timeline.dart';
import '../film/film_effect_tier.dart';
import '../film/sunkissed/sk_story.dart';
import '../mutations/film_director_mutations.dart';
import '../providers/film_director_providers.dart';

/// Debug-only Plan inspector (#328): what the wrap-up director decided for
/// one memory — each film's pages, every slot's candidates and pick, what
/// a film gave up for its length, and what the run cost — so films can be
/// judged on
/// real memories. Routed only in debug builds and never shown to users, so
/// its copy is plain English rather than localized.
class FilmPlanInspectorPage extends ConsumerWidget {
  const FilmPlanInspectorPage({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspection = ref.watch(filmPlanInspectionProvider(tripId));
    final isRerunning = ref.watch(rerunDirectorMutation) is MutationPending;
    ref.listen<MutationState<void>>(rerunDirectorMutation, (_, next) {
      if (next is MutationError) {
        showErrorSnackbar(
          context,
          message: presentationFailureMessage(next.error, context.l10n),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text('Plan inspector', style: AppTypography.screenTitle),
        actions: [
          IconButton(
            key: const Key('film-plan-storyboard'),
            tooltip: 'Copy storyboard',
            onPressed: () => _copyStoryboard(context, ref, tripId),
            icon: const Icon(Icons.view_list_outlined),
          ),
          // The sample films' previews: their routes are in debug builds
          // only (a PLAN_INSPECTOR phone build has none, #647).
          if (kDebugMode) ...[
            IconButton(
              key: const Key('film-plan-sky-story'),
              tooltip: 'Preview Sky Story',
              onPressed: () => context.pushNamed(RouteNames.skyStoryPreview),
              icon: const Icon(Icons.air),
            ),
            IconButton(
              key: const Key('film-plan-golden-vows'),
              tooltip: 'Preview Golden Vows',
              onPressed: () => context.pushNamed(RouteNames.goldenVowsPreview),
              icon: const Icon(Icons.favorite_border),
            ),
            IconButton(
              key: const Key('film-plan-neon-night'),
              tooltip: 'Preview Neon Night',
              onPressed: () => context.pushNamed(RouteNames.neonNightPreview),
              icon: const Icon(Icons.nightlife),
            ),
            IconButton(
              key: const Key('film-plan-field-notes'),
              tooltip: 'Preview Field Notes',
              onPressed: () => context.pushNamed(RouteNames.fieldNotesPreview),
              icon: const Icon(Icons.hiking),
            ),
            IconButton(
              key: const Key('film-plan-first-snow'),
              tooltip: 'Preview First Snow',
              onPressed: () => context.pushNamed(RouteNames.firstSnowPreview),
              icon: const Icon(Icons.ac_unit),
            ),
            IconButton(
              key: const Key('film-plan-last-round'),
              tooltip: 'Preview Last Round',
              onPressed: () => context.pushNamed(RouteNames.lastRoundPreview),
              icon: const Icon(Icons.sports_bar),
            ),
          ],
          TextButton.icon(
            key: const Key('film-plan-rerun'),
            onPressed: isRerunning
                ? null
                : () => runRerunDirector(ref: ref, tripId: tripId),
            icon: isRerunning
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            label: const Text('Re-run director'),
          ),
        ],
      ),
      body: inspection.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AsyncErrorRetryScaffold(
          message: presentationFailureMessage(error, context.l10n),
          onRetry: () => ref.invalidate(filmPlanInspectionProvider(tripId)),
        ),
        data: (data) => _InspectionBody(tripId: tripId, inspection: data),
      ),
    );
  }
}

/// Copies the film as it plays as a Markdown storyboard (#442).
Future<void> _copyStoryboard(
  BuildContext context,
  WidgetRef ref,
  String tripId,
) async {
  final state = ref.read(wrapUpControllerProvider(tripId)).value;
  final text = state == null ? null : filmStoryboardFor(state);
  final messenger = ScaffoldMessenger.of(context);
  if (text == null) {
    messenger.showSnackBar(
      const SnackBar(content: Text('No film to copy yet')),
    );
    return;
  }
  await Clipboard.setData(ClipboardData(text: text));
  messenger.showSnackBar(const SnackBar(content: Text('Storyboard copied')));
}

/// The storyboard of the film [state] plays — Golden Vows, else Neon
/// Night, else Field Notes, else First Snow, else Sky Story — then Sky Story's when it's
/// only the safety net.
/// Null without any of them.
String? filmStoryboardFor(WrapUpState state) {
  final sky = state.skyStory;
  final played = switch ((state.goldenVows, state.neonNight)) {
    (final gv?, _) => FilmStoryboard.goldenVows(
      gv,
      memory: gv.names,
      takenAt: state.photoTakenAtById,
    ),
    (_, final nn?) => FilmStoryboard.neonNight(nn, memory: nn.title),
    _ => switch (state.fieldNotes) {
      final fn? => FilmStoryboard.fieldNotes(
        fn,
        memory: fn.title,
        beat: FnTrack.beat,
      ),
      null => switch (state.firstSnow) {
        final fs? => FilmStoryboard.firstSnow(
          fs,
          memory: fs.title,
          // The film's own tempo (#557).
          beat: FsBeat(fs.bpm),
        ),
        null => switch (state.sunkissed) {
          final sk? => sunkissedStoryboard(sk),
          null => null,
        },
      },
    },
  };
  final skyTable = sky == null
      ? null
      : FilmStoryboard.skyStory(sky, memory: sky.title);
  if (played == null) return skyTable;
  return skyTable == null
      ? played
      : '$played\n## Safety net (plays if the film fails)\n\n$skyTable';
}

/// Sunkissed's band of a scene with [photos] photos (#551: none, solo,
/// small up to 3, crowd).
String sunkissedBand(int photos) => photos <= 0
    ? 'none'
    : photos == 1
    ? 'solo'
    : photos <= 3
    ? 'small'
    : 'crowd';

/// Sunkissed's storyboard (#557): a row per scene — start, length, type,
/// the transition in, its band, photos (a carried one marked), its words.
String sunkissedStoryboard(SkPlan plan) {
  final b = StringBuffer()
    ..writeln('# Sunkissed · ${plan.trip.title}')
    ..writeln()
    ..writeln(
      '${plan.scenes.length} scenes · ${plan.total.toStringAsFixed(1)} s · '
      '${_sunkissedBy(plan, 'director')} words by the director, '
      '${_sunkissedBy(plan, 'code')} by code · '
      '${sunkissedNoteWords(plan)} note lines · '
      '${plan.scenes.where((s) => s.title != null).length} chapter titles',
    )
    ..writeln()
    ..writeln('| # | at | s | scene | in | band | photos | words |')
    ..writeln('|---|---|---|---|---|---|---|---|');
  for (final (i, s) in plan.scenes.indexed) {
    b.writeln(
      '| ${i + 1} | ${s.start.toStringAsFixed(1)} | '
      '${s.dur.toStringAsFixed(1)} | ${s.type.name} | '
      '${i == 0 ? '—' : s.transitionIn.name} | '
      '${sunkissedBand(s.photos.length)} | '
      '${[for (final p in s.photos) p.id == s.carryIn ? '←${p.id}' : p.id].join(' ')} | '
      '${_sunkissedWords(s).join(' / ')} |',
    );
  }
  return b.toString();
}

/// How many words of plan [plan] [who] picked (#559: `director`, or
/// `code` — its fallback, or a word no slot picks).
int _sunkissedBy(SkPlan plan, String who) => plan.scenes.fold(
  0,
  (n, s) => n + s.wordsBy.values.where((w) => w == who).length,
);

/// How many of the user's note lines plan [plan] shows (#559): note
/// pages, chapter-opener lines and scene lines. (Titles and captions from
/// notes are counted on the server, `note_words`.)
int sunkissedNoteWords(SkPlan plan) => plan.scenes.fold(
  0,
  (n, s) =>
      n +
      (s.type == SkSceneType.note && s.note.isNotEmpty ? 1 : 0) +
      (s.line == null ? 0 : 1) +
      s.lines.length,
);

/// What scene [s] writes: its chapter opener (#559: day label, title,
/// lines), its note page's text or its note line, the quest list, else
/// its photos' captions / places.
///
/// Each word the server tagged says who picked it (#559): `[director]`,
/// or `[code]` when code's candidate plays (the director didn't pick, its
/// pick didn't hold, or no slot picks that word).
List<String> _sunkissedWords(SkSceneSpec s) {
  String by(String key) => switch (s.wordsBy[key]) {
    final w? => ' [$w]',
    null => '',
  };
  return [
    if (s.opens) ...[
      ?s.label,
      if (s.title case final title?) '# $title${by('title')}',
      for (final (k, line) in s.lines.indexed) '✎ $line${by('line$k')}',
    ],
    if (s.type == SkSceneType.note && s.note.isNotEmpty)
      '“${s.note}”${by('note')}',
    if (s.line case final line?) '✎ $line${by('line')}',
    if (s.questItems.isNotEmpty) '${s.questItems.length} quests',
    for (final p in s.photos)
      if (p.caption != null) '${p.caption!}${by('cap:${p.id}')}',
  ];
}

/// Sunkissed as the server cut it (#557), read from the film's own
/// content — never the director record, which a Sunkissed film doesn't
/// need (a record from an earlier film is flagged as stale): every scene
/// with its photos, words, carried photo, transition and band; the cut's
/// rule checks and why feature scenes are in or out; the device's
/// particle tier.
class _SunkissedCard extends ConsumerWidget {
  const _SunkissedCard({required this.tripId, required this.report});

  final String tripId;
  final FilmDirectorReport? report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(wrapUpControllerProvider(tripId)).value;
    final plan = data?.sunkissed;
    final film = data?.wrapUp.sunkissed;
    if (data == null || plan == null) return const SizedBox.shrink();
    final template = report?.template;
    final lines = plan.scenes.where((s) => s.line != null).length;
    final pages = plan.scenes.where((s) => s.type == SkSceneType.note);
    final carries = plan.scenes.where((s) => s.carryIn != null).length;
    return _Card(
      title: 'Sunkissed',
      children: [
        Text(
          "code's cut and the user's words",
          key: const Key('film-plan-sk-source'),
          style: AppTypography.headlineSerif.copyWith(
            color: AppColors.success,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (template != null && template != 'sunkissed')
          _ProblemLine(
            'The director record is from an earlier $template run (stale); '
            "this card reads the film's own cut.",
            key: const Key('film-plan-sk-stale'),
          ),
        _Line(
          'Film',
          '${plan.scenes.length} scenes · '
              '${plan.total.toStringAsFixed(1)} s · '
              '${film?.bpm.toStringAsFixed(0) ?? '?'} bpm',
          key: const Key('film-plan-sk-film'),
        ),
        _Line(
          'Words',
          '${pages.length} note page(s) · $lines note line(s) in scenes',
          key: const Key('film-plan-sk-words'),
        ),
        _Line(
          'Carries',
          '$carries of ${plan.scenes.length - 1} cuts carry a photo',
        ),
        _Line(
          'Quality tier',
          FilmEffectTier.label,
          key: const Key('film-plan-sk-tier'),
        ),
        for (final MapEntry(:key, :value)
            in (film?.features ?? const <String, String>{}).entries)
          _Line(key, value),
        for (final check in film?.checks ?? const <String>[])
          Text(
            check,
            style: AppTypography.caption.copyWith(
              color: check.startsWith('✗')
                  ? AppColors.accentCoral
                  : AppColors.textSecondary,
            ),
          ),
        for (final (i, scene) in plan.scenes.indexed)
          _SkSceneRow(
            key: Key('film-plan-sk-scene-$i'),
            index: i,
            scene: scene,
            urls: data.photoUrlById,
          ),
      ],
    );
  }
}

class _SkSceneRow extends StatelessWidget {
  const _SkSceneRow({
    required this.index,
    required this.scene,
    required this.urls,
    super.key,
  });

  final int index;
  final SkSceneSpec scene;
  final Map<String, String> urls;

  @override
  Widget build(BuildContext context) {
    final words = _sunkissedWords(scene);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${index + 1} · ${scene.type.name} · '
            '${scene.start.toStringAsFixed(1)}–'
            '${scene.end.toStringAsFixed(1)} s · '
            '${index == 0 ? 'opens' : 'in by ${scene.transitionIn.name}'} · '
            '${sunkissedBand(scene.photos.length)}',
            style: AppTypography.mono.copyWith(color: AppColors.primary),
          ),
          for (final w in words) Text(w, style: AppTypography.caption),
          if (scene.photos.isNotEmpty)
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final photo in scene.photos)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: photo.id == scene.carryIn
                                ? AppColors.primary
                                : AppColors.surfaceBorder,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(AppSpacing.xs),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppSpacing.xs),
                          child: SizedBox(
                            width: 52,
                            height: 48,
                            child: switch (urls[photo.id]) {
                              final url? => CachedNetworkImage(
                                imageUrl: url,
                                fit: BoxFit.cover,
                                memCacheWidth: 156,
                              ),
                              null => const ColoredBox(
                                color: AppColors.surfaceDisabled,
                              ),
                            },
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (scene.carryIn != null)
            Text(
              'carried in: ${scene.carryIn}',
              style: AppTypography.caption.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
        ],
      ),
    );
  }
}

class _InspectionBody extends ConsumerWidget {
  const _InspectionBody({required this.tripId, required this.inspection});

  final String tripId;
  final FilmPlanInspection inspection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = inspection.report;
    if (report == null) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Text(
              'The director has not run for this memory yet. Re-run it, '
              'or check that WRAP_UP_DIRECTOR_USER_IDS is not "off".',
              textAlign: TextAlign.center,
            ),
          ),
          _SunkissedCard(tripId: tripId, report: null),
          _GoldenVowsCard(tripId: tripId, report: null),
          _NeonNightCard(tripId: tripId, report: null),
          _SkyStoryCard(tripId: tripId, report: null),
          _TimeZoneCard(tripId: tripId),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        _SummaryCard(report: report),
        _SunkissedCard(tripId: tripId, report: report),
        _GoldenVowsCard(tripId: tripId, report: report),
        _NeonNightCard(tripId: tripId, report: report),
        if (report.template == 'field_notes') _FieldNotesCard(report: report),
        if (report.template == 'first_snow') _FirstSnowCard(report: report),
        if (report.sceneVariety.isNotEmpty)
          _SceneVarietyCard(lines: report.sceneVariety),
        if (report.fnSlots.isNotEmpty)
          _SlotsCard(
            title: 'Field Notes slots',
            keyPrefix: 'film-plan-fn-slot',
            slots: report.fnSlots,
          ),
        if (report.fsSlots.isNotEmpty)
          _SlotsCard(
            title: 'First Snow slots',
            keyPrefix: 'film-plan-fs-slot',
            slots: report.fsSlots,
          ),
        if (report.gvSlots.isNotEmpty)
          _SlotsCard(
            title: 'Golden Vows slots',
            keyPrefix: 'film-plan-gv-slot',
            slots: report.gvSlots,
          ),
        if (report.neonSlots.isNotEmpty)
          _SlotsCard(
            title: 'Neon Night slots',
            keyPrefix: 'film-plan-neon-slot',
            slots: report.neonSlots,
          ),
        _SkyStoryCard(tripId: tripId, report: report),
        if (report.skySlots.isNotEmpty)
          _SlotsCard(
            title: 'Sky Story slots',
            keyPrefix: 'film-plan-sky-slot',
            slots: report.skySlots,
          ),
        if (report.problems.isNotEmpty)
          _ProblemsCard(problems: report.problems),
        _TimeZoneCard(tripId: tripId),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.surfaceBorder),
        borderRadius: BorderRadius.circular(AppSpacing.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(), style: AppTypography.mono),
          const SizedBox(height: AppSpacing.sm),
          ...children,
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label  ',
              style: AppTypography.caption.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
            TextSpan(text: value, style: AppTypography.bodyInput),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.report});

  final FilmDirectorReport report;

  @override
  Widget build(BuildContext context) {
    // Code cuts every film; the director only picks its words (#454,
    // #458, #463). Not planned: code picked them all.
    final status = report.isPlanned
        ? '${report.template ?? 'film'} · words picked by the director'
        : '${report.template ?? 'film'} · words picked by code';
    return _Card(
      title: 'Director',
      children: [
        Text(
          status,
          key: const Key('film-plan-status'),
          style: AppTypography.headlineSerif.copyWith(
            color: report.isPlanned ? AppColors.success : AppColors.accentCoral,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        // The film (#433), and what its plan needed.
        if (report.template != null)
          _Line(
            'Film',
            '${report.template}'
                '${report.filmSource == null ? '' : ' · plan by ${report.filmSource}'}',
          ),
        // Why the memory plays it (#507).
        if (report.routeReason case final reason?)
          _Line('Route', '${report.routeTemplate ?? '?'} · $reason'),
        for (final repair in report.filmRepairs) _ProblemLine(repair),
        _Line(
          'Photos',
          '${report.plannablePhotos} plannable · ${report.analysedNow} '
              'analysed now · ${report.cachedPhotos} cached · '
              '${report.failedPhotos} failed',
        ),
        _Line(
          'Tokens',
          '${report.inputTokens} in · ${report.outputTokens} out · '
              '≈ \$${report.estimatedUsd.toStringAsFixed(4)}',
        ),
        _Line(
          'Run',
          '${report.model} · ${report.attempts} attempt(s) · '
              'run ${report.runCount} · ${report.ranAt?.toLocal() ?? '—'}',
        ),
      ],
    );
  }
}

/// The clock the film's times play on (#461): the memory's zone and where
/// it came from, and how each photo's and note's offset was found.
class _TimeZoneCard extends ConsumerWidget {
  const _TimeZoneCard({required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(wrapUpControllerProvider(tripId));
    String sources(Map<String, int> counts) => counts.isEmpty
        ? '—'
        : [
            for (final MapEntry(:key, :value) in counts.entries) '$key $value',
          ].join(' · ');
    return _Card(
      title: 'Time zone',
      children: state.when(
        loading: () => const [LinearProgressIndicator()],
        error: (error, _) => [Text('Could not load the wrap-up: $error')],
        data: (data) {
          final clock = data.wrapUp.clock;
          if (!clock.isPlaceClock) {
            return const [
              Text(
                "Kept before #461: the phone's clock until Rebuild film.",
                key: Key('film-plan-time-zone-phone'),
              ),
            ];
          }
          return [
            _Line(
              'Zone',
              clock.zoneSource == 'unresolved'
                  ? "unresolved — ${clock.zoneDetail ?? '?'} · the phone's "
                        'offset where nothing else is known'
                  : '${clock.zone ?? '—'} · from ${clock.zoneSource ?? '?'}'
                        '${clock.zoneDetail == null ? '' : ' (${clock.zoneDetail})'}',
              key: const Key('film-plan-time-zone'),
            ),
            _Line('Photos', sources(clock.photoSources)),
            _Line('Notes', sources(clock.noteSources)),
          ];
        },
      ),
    );
  }
}

class _ProblemsCard extends StatelessWidget {
  const _ProblemsCard({required this.problems});

  final List<String> problems;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'Problems (${problems.length})',
      children: [
        for (final problem in problems)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              '• $problem',
              style: AppTypography.caption.copyWith(
                color: AppColors.accentCoral,
              ),
            ),
          ),
      ],
    );
  }
}

/// Golden Vows as the film will play it (#346): from the draft's
/// `content.golden_vows` with the memory's photos, else what the director
/// chose and why its section wasn't used.
class _GoldenVowsCard extends ConsumerWidget {
  const _GoldenVowsCard({required this.tripId, required this.report});

  final String tripId;
  final FilmDirectorReport? report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(wrapUpControllerProvider(tripId));
    final problems = report?.goldenVowsProblems ?? const <String>[];
    return _Card(
      title: 'Golden Vows',
      children: state.when(
        loading: () => const [LinearProgressIndicator()],
        error: (error, _) => [Text('Could not load the wrap-up: $error')],
        data: (data) {
          final story = data.goldenVows;
          if (story == null) {
            return [
              Text(
                problems.isEmpty
                    ? "No Golden Vows: the memory's vibes chose another "
                          'film (#433).'
                    : "No Golden Vows: the director's section stayed "
                          'invalid (a run from before #433).',
                key: const Key('film-plan-golden-vows-none'),
              ),
              for (final problem in problems) _ProblemLine(problem),
            ];
          }
          final length = GoldenVowsTimeline.forStory(story).total;
          return [
            Text(
              '${data.wrapUp.goldenVows?.occasion ?? '—'} · plays first',
              key: const Key('film-plan-golden-vows-occasion'),
              style: AppTypography.headlineSerif.copyWith(
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _Line(
              'Film',
              '${length.toStringAsFixed(1)}s · ${story.heroes.length} '
                  'hero(es) · ${story.chapters.length} chapter(s) · '
                  'carousel ${story.hasCarousel ? story.carousel!.photoIds.length : '—'}'
                  ' · ${story.heartPhotos.length} in the heart',
            ),
            _Line(
              'Packing',
              story.hasPackingCard
                  ? '${story.isPackedFromQuests ? 'quests' : 'checklist'}: '
                        '${story.packedShown.join(' · ')}'
                  : '— (no card)',
            ),
            _Line('Occasion line', story.occasionLine ?? '—'),
            for (final hero in story.heroes)
              _Line(hero.caption ?? 'Hero', hero.note ?? '— (no note)'),
            for (final chapter in story.chapters)
              _Line(
                '${chapter.title} (${chapter.layout?.name.toUpperCase() ?? 'cycle'})',
                chapter.line ?? '—',
              ),
            _Line('End line', story.endLine ?? '—'),
            // #458: what code decided, and why.
            _Line(
              'Occasion from',
              report?.gvTrigger ?? '— (nothing said wedding: romance)',
              key: const Key('film-plan-gv-trigger'),
            ),
            if (report?.gvShownPhotos case final total?)
              _Line(
                'Shown',
                '${report!.gvShownPages} / $total photos on pages '
                    '(the heart holds them all)',
                key: const Key('film-plan-gv-shown'),
              ),
            _Line(
              'For length',
              report == null || report!.gvTrims.isEmpty
                  ? '— (nothing trimmed)'
                  : report!.gvTrims.join(' · '),
              key: const Key('film-plan-gv-trims'),
            ),
            for (final note in report?.gvUnlisted ?? const <String>[])
              _Line('Note on no page', note),
          ];
        },
      ),
    );
  }
}

/// Neon Night as the film will play it (#363): from the draft's
/// `content.neon_night` with the memory's photos, else why the director's
/// section wasn't used.
class _NeonNightCard extends ConsumerWidget {
  const _NeonNightCard({required this.tripId, required this.report});

  final String tripId;
  final FilmDirectorReport? report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(wrapUpControllerProvider(tripId));
    final problems = report?.neonNightProblems ?? const <String>[];
    // Most memories are no night out: no card unless there is a film or
    // something to explain.
    if (problems.isEmpty && state.value?.neonNight == null) {
      return const SizedBox.shrink();
    }
    return _Card(
      title: 'Neon Night',
      children: state.when(
        loading: () => const [LinearProgressIndicator()],
        error: (error, _) => [Text('Could not load the wrap-up: $error')],
        data: (data) {
          final story = data.neonNight;
          if (story == null) {
            return [
              const Text(
                "No Neon Night: the director's section stayed invalid "
                '(a run from before #433).',
                key: Key('film-plan-neon-night-none'),
              ),
              for (final problem in problems) _ProblemLine(problem),
            ];
          }
          final length = NeonNightCanvas.timelineFor(
            story,
            beat: NeonTrack.beat,
          ).total;
          return [
            Text(
              data.goldenVows == null ? 'Plays first' : 'After Golden Vows',
              key: const Key('film-plan-neon-night-plays'),
              style: AppTypography.headlineSerif.copyWith(
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _Line(
              'Film',
              '${length.toStringAsFixed(1)}s · ${story.chapters.length} '
                  'chapter(s) · ${story.allPhotos.length} photo(s) · plan '
                  '${story.plan.length}',
            ),
            for (final chapter in story.chapters)
              _Line(
                '${chapter.title} (${chapter.from}–${chapter.to})',
                '${chapter.photos.length} photo(s) · '
                    '${chapter.moments.map((m) => m.type.name).join(' + ')}'
                    ' · ${chapter.note ?? '— (no line)'}',
              ),
            for (final chapter
                in data.wrapUp.neonNight?.chapters ??
                    const <WrapUpNeonChapter>[])
              _NeonChapterLines(chapter),
            _Line(
              'Note',
              story.note == null
                  ? '— (no scene)'
                  : 'NOTE ${story.note!.number} · ${story.note!.text}',
            ),
            _Line('Headline', story.headline ?? '—'),
          ];
        },
      ),
    );
  }
}

/// One Neon Night chapter's real story (#398): its logical days, photos in
/// order, the lines it plays (score, director or code, over which photo)
/// and the best ones left out.
class _NeonChapterLines extends StatelessWidget {
  const _NeonChapterLines(this.chapter);

  final WrapUpNeonChapter chapter;

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final days = chapter.days.isEmpty
        ? '— (older content)'
        : chapter.days.length == 1
        ? _day(chapter.days.first)
        : '${_day(chapter.days.first)} – ${_day(chapter.days.last)}';
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Line(chapter.title, days),
          _Line('Photos', chapter.photos.map((p) => p.id).join(' · ')),
          if (chapter.excerpts.isEmpty) const _Line('Lines', '— (none)'),
          for (final e in chapter.excerpts)
            _Line(
              '${e.fromDirector ? 'director' : 'code'} · ${e.score}',
              '${e.text} → ${e.photoId ?? '—'}',
            ),
          for (final r in chapter.rejectedExcerpts)
            Text(
              '✗ ${r.score} · ${r.text}',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

/// Every slot of a film whose words the director picks — Neon Night
/// (#454), Golden Vows (#458): what plays and where it came from, why,
/// the director's own words if it wrote any, then code's candidates —
/// ✓ what plays, → what the director picked.
class _SlotsCard extends StatelessWidget {
  const _SlotsCard({
    required this.title,
    required this.keyPrefix,
    required this.slots,
  });

  final String title;
  final String keyPrefix;
  final List<FilmNeonSlot> slots;

  @override
  Widget build(BuildContext context) {
    final fromDirector = slots.where((s) => s.source == 'director').length;
    return _Card(
      title: title,
      children: [
        _Line(
          'Picks',
          '$fromDirector of ${slots.length} slot(s) by the director',
        ),
        for (final slot in slots) _SlotRow(slot, keyPrefix: keyPrefix),
      ],
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow(this.slot, {required this.keyPrefix});

  final FilmNeonSlot slot;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final picked = slot.pickedIds.toSet();
    final plays = slot.chosenIds.toSet();
    final secondary = AppTypography.caption.copyWith(
      color: AppColors.textSecondary,
    );
    return Padding(
      key: Key('$keyPrefix-${slot.slot}'),
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Line(
            '${slot.slot} · ${slot.source}',
            slot.chosen.isEmpty ? '—' : slot.chosen.join(' | '),
          ),
          Text(slot.reason, style: secondary),
          if (slot.freeText != null)
            Text('free: ${slot.freeText}', style: secondary),
          for (final c in slot.candidates)
            Text(
              '${plays.contains(c.id) ? '✓' : ' '}'
              '${picked.contains(c.id) ? '→' : ' '} ${c.score} · ${c.text}',
              style: secondary,
            ),
        ],
      ),
    );
  }
}

class _ProblemLine extends StatelessWidget {
  const _ProblemLine(this.problem, {super.key});

  final String problem;

  @override
  Widget build(BuildContext context) => Text(
    '• $problem',
    style: AppTypography.caption.copyWith(color: AppColors.accentCoral),
  );
}

/// Field Notes as code cut it (#495), from the director record: route or
/// camp and why, the photos in scenes, what it gave up for its length,
/// the notes shown nowhere and the design's rhythm rules. Until its player
/// (#494) ships, the memory plays the Sky Story below with code's words.
class _FieldNotesCard extends StatelessWidget {
  const _FieldNotesCard({required this.report});

  final FilmDirectorReport report;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'Field Notes',
      children: [
        const Text(
          'Built on the server; the app plays Sky Story until the '
          'Field Notes player ships.',
          key: Key('film-plan-fn-pending'),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (report.fnVariant case final variant?)
          _Line(
            'Variant',
            '$variant · ${report.fnVariantReason ?? '—'}',
            key: const Key('film-plan-fn-variant'),
          ),
        if (report.fnShownPhotos case final total?)
          _Line(
            'Shown',
            '${report.fnShownScenes} / $total photos in scenes '
                '(the finale holds them all)',
            key: const Key('film-plan-fn-shown'),
          ),
        _Line(
          'For length',
          report.fnTrims.isEmpty ? 'nothing' : report.fnTrims.join(' · '),
          key: const Key('film-plan-fn-trims'),
        ),
        for (final note in report.fnUnlisted) _Line('Shown nowhere', note),
        for (final check in report.fnChecks)
          Text(
            check,
            style: AppTypography.caption.copyWith(
              color: check.startsWith('✗')
                  ? AppColors.accentCoral
                  : AppColors.textSecondary,
            ),
          ),
      ],
    );
  }
}

/// First Snow as the server cut it (#508): footprints or snowfall and
/// why, the reveals, the photos in scenes, the trims, the cuts it tried,
/// the last resort when no cut fitted, notes shown nowhere and the
/// design's rules. Its scene choices are the Scene variety card.
class _FirstSnowCard extends StatelessWidget {
  const _FirstSnowCard({required this.report});

  final FilmDirectorReport report;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'First Snow',
      children: [
        if (report.fsVariant case final variant?)
          _Line(
            'Variant',
            '$variant · ${report.fsVariantReason ?? '—'}',
            key: const Key('film-plan-fs-variant'),
          ),
        if (report.fsReveals case final reveals?)
          _Line(
            'Reveals',
            '$reveals (at most 3, never two in a row)',
            key: const Key('film-plan-fs-reveals'),
          ),
        if (report.fsShownPhotos case final total?)
          _Line(
            'Shown',
            '${report.fsShownScenes} / $total photos in scenes '
                '(the snowflake holds them all)',
            key: const Key('film-plan-fs-shown'),
          ),
        _Line(
          'For length',
          report.fsTrims.isEmpty ? 'nothing' : report.fsTrims.join(' · '),
          key: const Key('film-plan-fs-trims'),
        ),
        if (report.fsFallback case final fallback?)
          _Line(
            'Last resort',
            fallback,
            key: const Key('film-plan-fs-fallback'),
          ),
        for (final run in report.fsRuns) _Line('Cut tried', run),
        for (final note in report.fsUnlisted) _Line('Shown nowhere', note),
        for (final check in report.fsChecks)
          Text(
            check,
            style: AppTypography.caption.copyWith(
              color: check.startsWith('✗')
                  ? AppColors.accentCoral
                  : AppColors.textSecondary,
            ),
          ),
      ],
    );
  }
}

/// The played film's scene choices (#503, variety first): per scene, which
/// types fitted its photos and why this one.
class _SceneVarietyCard extends StatelessWidget {
  const _SceneVarietyCard({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'Scene variety',
      children: [
        for (final (i, line) in lines.indexed)
          Padding(
            key: Key('film-plan-variety-$i'),
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(line, style: AppTypography.caption),
          ),
      ],
    );
  }
}

/// Sky Story's pages as the film will play them (#345, #463): from the
/// draft's `content.sky` with the memory's photos, its photos on pages,
/// what it gave up for its length and the notes on no page.
class _SkyStoryCard extends ConsumerWidget {
  const _SkyStoryCard({required this.tripId, required this.report});

  final String tripId;
  final FilmDirectorReport? report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(wrapUpControllerProvider(tripId));
    final problems = report?.skyProblems ?? const <String>[];
    return _Card(
      title: 'Sky Story',
      children: state.when(
        loading: () => const [LinearProgressIndicator()],
        error: (error, _) => [Text('Could not load the wrap-up: $error')],
        data: (data) {
          final story = data.skyStory;
          final sky = data.wrapUp.sky;
          if (story == null || sky == null) {
            return const [
              Text(
                "No Sky Story: no photos on the memory's days, or a kept "
                'film from before Sky Story. The classic film plays.',
                key: Key('film-plan-sky-none'),
              ),
            ];
          }
          final length = SkyStoryTimeline.forStory(story).total;
          return [
            Text(
              sky.isFromDirector
                  ? "director's words on code's pages"
                  : "code's words on code's pages",
              key: const Key('film-plan-sky-source'),
              style: AppTypography.headlineSerif.copyWith(
                color: sky.isFromDirector
                    ? AppColors.success
                    : AppColors.accentCoral,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _Line(
              'Film',
              '${story.pages.length} page(s) · '
                  '${length.toStringAsFixed(1)}s · '
                  '${story.momentCount} moments · '
                  'signed ${story.names ?? '—'}',
            ),
            if (report?.skyShownPhotos case final total?)
              _Line(
                'Shown',
                '${report!.skyShownPages} / $total photos on pages '
                    '(the mosaic holds the rest)',
                key: const Key('film-plan-sky-shown'),
              ),
            _Line(
              'For length',
              report == null || report!.skyTrims.isEmpty
                  ? 'nothing'
                  : report!.skyTrims.join(' · '),
              key: const Key('film-plan-sky-trims'),
            ),
            for (final note in report?.skyUnlisted ?? const <String>[])
              _Line('On no page', note),
            for (final problem in problems)
              Text(
                '• $problem',
                style: AppTypography.caption.copyWith(
                  color: AppColors.accentCoral,
                ),
              ),
            for (final (i, page) in story.pages.indexed)
              _SkyPageRow(
                page: page,
                layout: story.layouts[i],
                urls: data.photoUrlById,
              ),
            // Why each page has its layout (#503, variety first).
            for (final (i, why) in story.layoutWhy.indexed)
              _Line(
                'p${i + 1} ${story.layouts[i].name}',
                why,
                key: Key('film-plan-sky-layout-$i'),
              ),
            const SizedBox(height: AppSpacing.sm),
            if (kDebugMode)
              FilledButton.icon(
                key: const Key('film-plan-sky-preview'),
                onPressed: () => context.pushNamed(
                  RouteNames.skyStoryPreview,
                  queryParameters: {'trip': tripId},
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Preview this memory'),
              ),
          ];
        },
      ),
    );
  }
}

class _SkyPageRow extends StatelessWidget {
  const _SkyPageRow({
    required this.page,
    required this.layout,
    required this.urls,
  });

  final SkyPage page;
  final SkyPageLayout layout;
  final Map<String, String> urls;

  @override
  Widget build(BuildContext context) {
    final days = page.lastDay == null
        ? 'Day ${page.firstDay}'
        : 'Days ${page.firstDay}–${page.lastDay}';
    final headline =
        page.headline ??
        '(${SkyPageCopy.headlineFor(page, context.l10n)} — no headline)';
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$days · ${layout.name} · ${page.photoCount} photos',
            style: AppTypography.mono.copyWith(color: AppColors.primary),
          ),
          Text(headline, style: AppTypography.pullQuote),
          if (page.note != null)
            _Line('Note', '${page.note} — ${page.signature ?? 'unsigned'}')
          else if (page.skyLine != null)
            _Line('Sky line', page.skyLine!)
          else
            const _Line('No note', 'the caption goes on the sky'),
          SizedBox(
            height: 70,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final photo in [page.hero, ...page.extras])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppSpacing.xs),
                      child: SizedBox(
                        width: photo == page.hero ? 88 : 56,
                        height: 66,
                        child: switch (urls[photo.id]) {
                          final url? => CachedNetworkImage(
                            imageUrl: url,
                            fit: BoxFit.cover,
                            memCacheWidth: 264,
                          ),
                          null => const ColoredBox(
                            color: AppColors.surfaceDisabled,
                          ),
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
