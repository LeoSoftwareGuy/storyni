import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/errors/presentation_failure_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/storage_cache_key.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/show_failure_snackbar.dart';
import '../../../analytics/domain/analytics_event.dart';
import '../../../analytics/presentation/controllers/analytics_consent_controller.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../../subscription/domain/entities/film_purchase_result.dart';
import '../../../subscription/presentation/controllers/film_credit_watch.dart';
import '../../../subscription/presentation/widgets/film_options_sheet.dart';
import '../../../storyni_director/presentation/ask_for_director.dart';
import '../../../storyni_director/presentation/controllers/storyni_director_controller.dart';
import '../../../settings/presentation/controllers/reduce_flashing_controller.dart';
import '../../../trip/presentation/providers/cover_image_url_provider.dart';
import '../../../trip/presentation/widgets/cover_options.dart';
import '../controllers/wrap_up_controller.dart';
import '../controllers/wrap_up_state.dart';
import '../film/chrome/wrap_up_film_grain.dart';
import '../film/debug/film_memory_probe.dart';
import '../film/export/film_frame_source.dart';
import '../film/export/film_save_controller.dart';
import '../film/field_notes/field_notes_canvas.dart';
import '../film/field_notes/fn_track.dart';
import '../film/field_notes/field_notes_story.dart';
import '../film/first_snow/first_snow_canvas.dart';
import '../film/first_snow/first_snow_story.dart';
import '../film/first_snow/fs_track.dart';
import '../film/sunkissed/sk_story.dart';
import '../film/sunkissed/sk_track.dart';
import '../film/sunkissed/sunkissed_canvas.dart';
import '../film/golden_vows/golden_vows_canvas.dart';
import '../film/golden_vows/golden_vows_story.dart';
import '../film/neon_night/neon_night_canvas.dart';
import '../film/neon_night/neon_night_story.dart';
import '../film/neon_night/neon_track.dart';
import '../film/sky_story/sky_story.dart';
import '../film/sky_story/sky_story_canvas.dart';
import '../film/film_loop.dart';
import '../film/film_music.dart';
import '../film/wrap_up_film_canvas.dart';
import '../film/wrap_up_film_hud.dart';
import '../film/wrap_up_film_photo.dart';
import '../film/wrap_up_film_photo_pins.dart';
import '../film/preview/film_preview_end_card.dart';
import '../film/preview/film_preview_freeze.dart';
import '../film/preview/film_preview_gate.dart';
import '../controllers/film_build_controller.dart';
import '../providers/client_event_providers.dart';
import '../widgets/building/film_building_screen.dart';
import '../widgets/save/film_menu_sheet.dart';
import '../widgets/save/film_save_sheet.dart';
import '../../../../core/l10n/context_l10n.dart';

class WrapUpPage extends ConsumerStatefulWidget {
  const WrapUpPage({
    required this.tripId,
    this.openedFromMemory = false,
    this.skyMusic = JustAudioFilmMusicPlayer.skyStory,
    this.goldenVowsMusic = JustAudioFilmMusicPlayer.goldenVows,
    this.neonNightMusic = NeonTrack.player,
    this.fieldNotesMusic = FnTrack.player,
    this.firstSnowMusic = FsTrack.player,
    this.sunkissedMusic = SkTrack.player,
    this.showsBuildingScreen = true,
    super.key,
  });

  final String tripId;

  /// Opened from the Kept Memory page's "Play the film" (#279) — the film
  /// then leads back there.
  final bool openedFromMemory;

  /// The Sky Story film's music player; tests pass a fake.
  final FilmMusicPlayer Function() skyMusic;

  /// The Golden Vows film's music player; tests pass a fake.
  final FilmMusicPlayer Function() goldenVowsMusic;

  /// The Neon Night film's music player; tests pass a fake.
  final FilmMusicPlayer Function() neonNightMusic;

  /// The Field Notes film's music player; tests pass a fake.
  final FilmMusicPlayer Function() fieldNotesMusic;
  final FilmMusicPlayer Function() firstSnowMusic;
  final FilmMusicPlayer Function() sunkissedMusic;

  /// Tests of the player's own controls open it straight into the film:
  /// their films wait for photos a widget test never loads (#618).
  @visibleForTesting
  final bool showsBuildingScreen;

  @override
  ConsumerState<WrapUpPage> createState() => _WrapUpPageState();
}

/// Plays Golden Vows (#346) when the wrap-up has one — a wedding,
/// engagement, anniversary or date night the director planned — else Neon
/// Night (#363) for a party the director planned, else the Sky Story film
/// (#345) whenever there is one (every draft with photos, and films kept
/// since), else the classic film. A film that fails while it plays hands
/// over to the next one for good.
///
/// The controls (close, sound, Keep forever…) show when the film starts,
/// fade out after [AppMotion.filmHudHideDelay] and come back on a tap or
/// when a pass of the film ends (#479); the status bar goes with them. With
/// VoiceOver / TalkBack on they always stay.
/// The end card's side inset and the unlocked pill's top (FILM_PASSES.md
/// §4: 14 pt, 126 pt).
const _endCardInset = 14.0;
const _unlockedPillTop = 126.0;

class _WrapUpPageState extends ConsumerState<WrapUpPage> {
  bool _goldenVowsFailed = false;
  bool _neonNightFailed = false;
  bool _fieldNotesFailed = false;
  bool _firstSnowFailed = false;
  bool _sunkissedFailed = false;
  bool _skyFailed = false;
  bool _muted = false;

  /// Film passes (#600): stops a locked memory's film at the end of
  /// chapter 1. Made with the first film state; start_film confirms it.
  FilmPreviewGate? _gate;
  bool _filmStarted = false;
  bool _hasPasses = false;
  bool _spendingPass = false;
  bool _showUnlocked = false;

  /// The options sheet is up: the end card hides under it (§4).
  bool _optionsOpen = false;

  /// The Turn on sheet is up over the building screen (#672).
  bool _askingDirector = false;
  Timer? _unlockedTimer;

  /// A purchase the server hadn't credited when the sheet closed (#603):
  /// looked for while the preview is frozen, then the film plays on.
  FilmCreditWait? _creditWait;
  FilmCreditWatch? _creditWatch;

  /// How long "✓ Your full film is unlocked" stays (FILM_PASSES.md §4).
  static const _unlockedPillFor = Duration(milliseconds: 2200);

  /// Where the playing film offers its frames to Save video and the
  /// export test (#617).
  final _frameTap = FilmFrameTap();

  /// Save video (#617, PR 3): one save at a time, for this film.
  late final _save = FilmSaveController(
    onSaved: () => _trackFilm(AnalyticsEvent.videoSaved),
    onShared: () => _trackFilm(AnalyticsEvent.videoShared),
  );

  late final _analytics = ref.read(analyticsConsentControllerProvider.notifier);

  /// Each once per opening of the player (#670).
  bool _trackedPreview = false;
  bool _trackedEnd = false;

  /// The film options sheet or the save sheet is up: the controls hide.
  bool _saveSheetsOpen = false;

  /// A pass of the film just ended: its ending shows Save video until the
  /// controls hide.
  bool _endedPass = false;

  bool _hudVisible = true;
  bool _hudArmed = false;
  Timer? _hudTimer;

  /// The building screen is up (#618): from opening the player until the
  /// film's first frame is ready and the balloon has lifted off. A film
  /// built in the background, or one this memory already has loaded (the
  /// Kept Memory page), opens straight into the player.
  late bool _building;

  /// When the film build under way started (the screen's clock).
  late DateTime _buildStartedAt;

  /// The classic film's photos are in (the templates tell their gate).
  bool _classicReady = false;

  /// start_film waits for the handoff: a film closed while it was still
  /// being made was never played (#600's "opens and plays").
  bool _startFilmAfterHandoff = false;

  @override
  void initState() {
    super.initState();
    final build = ref.read(filmBuildControllerProvider(widget.tripId));
    final hasFilm =
        ref
            .read(filmBuildControllerProvider(widget.tripId).notifier)
            .hasReadyFilm ||
        ref.read(wrapUpControllerProvider(widget.tripId)).hasValue;
    _building = widget.showsBuildingScreen && !hasFilm;
    _buildStartedAt = build.startedAt ?? FilmBuildingScreen.now();
    FilmMemoryProbe.mark('film opened');
  }

  @override
  void dispose() {
    FilmMemoryProbe.mark('film closed');
    _hudTimer?.cancel();
    _unlockedTimer?.cancel();
    _creditWatch?.stop();
    _save.dispose();
    _gate
      ?..removeListener(_onGate)
      ..dispose();
    // Back to the app's normal status bar, whatever the film left.
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  /// [event] with the film that plays now.
  void _trackFilm(
    AnalyticsEvent event, [
    Map<AnalyticsProperty, Object> more = const {},
  ]) {
    if (!mounted) return;
    final state = ref.read(wrapUpControllerProvider(widget.tripId)).value;
    _analytics.track(event, {
      if (state != null) AnalyticsProperty.filmTemplate: _playingFilm(state),
      ...more,
    });
  }

  /// A pass of the full film ended. A preview stops before its own end.
  Future<void> _trackWatchedToEnd() async {
    if (_trackedEnd || !_analytics.isOn) return;
    _trackedEnd = true;
    final isFirst = await ref
        .read(filmAccessRepositoryProvider)
        .isFirstFilm(widget.tripId);
    _trackFilm(AnalyticsEvent.filmWatchedToEnd, {
      AnalyticsProperty.isFirstFilm: ?isFirst.toNullable(),
    });
  }

  void _setHudVisible(bool visible) {
    if (visible == _hudVisible) return;
    setState(() {
      _hudVisible = visible;
      if (!visible) _endedPass = false;
    });
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        visible ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
      ),
    );
  }

  /// Shows the controls, then hides them after the delay.
  void _showHudBriefly() {
    _setHudVisible(true);
    _hudTimer?.cancel();
    _hudTimer = Timer(AppMotion.filmHudHideDelay, () {
      if (!mounted || MediaQuery.accessibleNavigationOf(context)) return;
      _setHudVisible(false);
    });
  }

  void _toggleHud() {
    if (_hudVisible) {
      _hudTimer?.cancel();
      if (!MediaQuery.accessibleNavigationOf(context)) _setHudVisible(false);
    } else {
      _showHudBriefly();
    }
  }

  /// The film's gate, made once: a preview when generate_wrap_up read the
  /// memory as locked (a kept film never is). The film then tells the
  /// server it started (start_film), which grants the first free film or
  /// records Pro, and its answer settles the gate.
  FilmPreviewGate _gateFor(WrapUpState state) {
    final existing = _gate;
    if (existing != null) return existing;
    final gate = _gate = FilmPreviewGate(
      isPreview: state.wrapUp.isPreview,
      holdStart: _building,
    )..addListener(_onGate);
    if (state.wrapUp.refreshCapped) {
      _analytics.track(AnalyticsEvent.refreshCapHit);
    }
    if (!_filmStarted && !state.wrapUp.isPublished) {
      _filmStarted = true;
      if (_building) {
        _startFilmAfterHandoff = true;
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) => _startFilm());
      }
    }
    return gate;
  }

  /// The gate can change while a film builds (a template attaching its
  /// clock): the rebuild then waits for the frame.
  void _onGate() {
    if (!mounted) return;
    if (!_trackedPreview && (_gate?.reached ?? false)) {
      _trackedPreview = true;
      _trackFilm(AnalyticsEvent.previewSeen);
    }
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  /// The balloon has lifted off (#618): the player takes over on the
  /// film's first frame and plays.
  void _handoff() {
    if (!mounted || !_building) return;
    setState(() => _building = false);
    _gate?.releaseStart();
    if (_startFilmAfterHandoff) {
      _startFilmAfterHandoff = false;
      unawaited(_startFilm());
    }
  }

  /// The building screen's Try again: a new build from the start.
  void _retryBuild() => ref.invalidate(wrapUpControllerProvider(widget.tripId));

  Future<void> _startFilm() async {
    final result = await ref
        .read(filmAccessRepositoryProvider)
        .startFilm(widget.tripId);
    if (!mounted) return;
    result.fold(
      // Offline or failed: the film plays as the server first read it.
      (failure) => debugPrint('start_film failed: ${failure.message}'),
      (access) {
        _hasPasses = access.hasPasses;
        _gate?.confirm(isFull: access.isFull);
        // The first free film may just have been granted.
        _refreshFilmState();
        setState(() {});
      },
    );
  }

  /// The server wouldn't make the film: the Storyni Director is off
  /// (#672), whatever the journal last read. Turned on, the build starts
  /// again; else back to the journal.
  Future<void> _askDirectorForBuild() async {
    if (_askingDirector) return;
    setState(() => _askingDirector = true);
    // What the app had read was out of date.
    ref.invalidate(storyniDirectorControllerProvider);
    final turnedOn = await askForDirector(context, ref);
    if (!mounted) return;
    setState(() => _askingDirector = false);
    turnedOn ? _retryBuild() : _closeFilm();
  }

  /// A preview unlocks only with the Storyni Director on (Leo, #672): off,
  /// the Turn on sheet comes first, over the frozen frame. An answer that
  /// can't be read doesn't stand in the way.
  Future<bool> _directorOnToUnlock() async {
    final isOn = await ref
        .read(storyniDirectorControllerProvider.notifier)
        .isOn();
    if (!mounted) return false;
    if (isOn ?? true) return true;
    setState(() => _optionsOpen = true);
    final turnedOn = await askForDirector(context, ref);
    if (!mounted) return false;
    setState(() => _optionsOpen = false);
    return turnedOn;
  }

  /// "Use 1 Film pass" (FILM_PASSES.md §4): spends a pass at once, no
  /// confirmation; the film plays on from the end of chapter 1.
  Future<void> _usePass() async {
    if (_spendingPass) return;
    setState(() => _spendingPass = true);
    if (!await _directorOnToUnlock()) {
      if (mounted) setState(() => _spendingPass = false);
      return;
    }
    final result = await ref
        .read(filmAccessRepositoryProvider)
        .unlockFilm(widget.tripId);
    if (!mounted) return;
    setState(() => _spendingPass = false);
    result.fold(
      (failure) => failure is NetworkFailure
          // Spending is server-authoritative: offline, nothing is spent
          // (Leo, #602).
          ? showAppSnackbar(
              context,
              context.l10n.filmPreview_offline,
              kind: AppSnackbarKind.error,
            )
          : showFailureSnackbar(context, failure),
      (access) {
        _hasPasses = access.hasPasses;
        if (access.isFull) _playOnUnlocked();
      },
    );
  }

  /// The film is unlocked: it plays on from the frozen frame, with the
  /// "✓ Your full film is unlocked" pill for a moment.
  /// The journal's Film label and the Profile plan read the server
  /// again: a film started, unlocked or bought changes them (#600).
  void _refreshFilmState() {
    ref
      ..invalidate(filmPlanProvider)
      ..invalidate(filmIsPreviewProvider(widget.tripId));
  }

  void _playOnUnlocked() {
    _refreshFilmState();
    _creditWatch?.stop();
    _creditWait = null;
    _gate?.unlock();
    setState(() => _showUnlocked = true);
    _unlockedTimer?.cancel();
    _unlockedTimer = Timer(_unlockedPillFor, () {
      if (mounted) setState(() => _showUnlocked = false);
    });
  }

  /// Looks for [_creditWait]'s credit while the preview stays frozen; when
  /// it lands the pass is spent (or Pro applied) and the film plays on
  /// with no tap (Leo, #603).
  void _watchCredit() {
    final wait = _creditWait;
    final gate = _gate;
    if (wait == null || gate == null || !gate.reached) return;
    final repo = ref.read(filmPurchaseRepositoryProvider);
    _creditWatch?.stop();
    _creditWatch = FilmCreditWatch(
      check: () async {
        // Gone past the preview (closed, or unlocked another way).
        final g = _gate;
        if (!mounted || g == null || !g.reached) return null;
        return (await repo.checkCredit(wait)).getOrElse((_) => null);
      },
      onCredited: (done) {
        if (!mounted) return;
        _hasPasses = done.passes > 0;
        if (done.filmUnlocked && (_gate?.reached ?? false)) {
          _playOnUnlocked();
        }
      },
    )..start();
  }

  /// "Unlock your full film" (no passes): the options sheet, over the
  /// frozen frame. A purchase that unlocks the film plays it on; closing
  /// without one brings the card back.
  Future<void> _openOptions(WrapUpState state) async {
    final gate = _gate;
    if (gate == null || _optionsOpen) return;
    if (!await _directorOnToUnlock()) return;
    if (!mounted || _optionsOpen) return;
    setState(() => _optionsOpen = true);
    final outcome = await FilmOptionsSheet.show(
      context,
      tripId: widget.tripId,
      filmLine: FilmOptionsFilmLine(
        name: _filmTitle(state),
        chapters: state.wrapUp.previewDays?.chapters ?? 0,
        seconds: gate.stopAt + gate.remainingSeconds,
      ),
      onAwaitingCredit: (wait) => _creditWait = wait,
    );
    if (!mounted) return;
    setState(() => _optionsOpen = false);
    if (outcome?.filmUnlocked ?? false) {
      _creditWait = null;
      _hasPasses = outcome!.passes > 0;
      // The sheet already said so: the film just plays on.
      gate.unlock();
      _refreshFilmState();
      setState(() {});
      return;
    }
    if (outcome != null) {
      _hasPasses = outcome.passes > 0;
      _refreshFilmState();
    }
    // Closed while the credit was still on its way: keep looking.
    _watchCredit();
    setState(() {});
  }

  /// "Not now": back to the journal, nothing changes.
  void _closeFilm() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(RouteNames.home);
    }
  }

  /// A pass ended: the controls come back and stay until a tap.
  bool _onFilmLoop(FilmLoopNotification _) {
    unawaited(_trackWatchedToEnd());
    _hudTimer?.cancel();
    _setHudVisible(true);
    if (!_endedPass) setState(() => _endedPass = true);
    return true;
  }

  /// Save video is iOS only for launch (#617): the encoder is
  /// AVAssetWriter. The classic film (old kept films, and the last hand-over
  /// after Sky Story fails) has no frames to save, so it offers no ⋯.
  bool _savesVideo(WrapUpState state) =>
      defaultTargetPlatform == TargetPlatform.iOS && _isTemplated(state);

  /// The film's name, for the options sheet and the saved file.
  String _filmTitle(WrapUpState state) {
    final keepsake = state.wrapUp.keepsake;
    return state.wrapUp.sky?.title ??
        '${keepsake.titleLine1} ${keepsake.titleLine2}'.trim();
  }

  /// The ⋯ button: the film options sheet.
  Future<void> _openMenu(WrapUpState state) async {
    if (_saveSheetsOpen) return;
    setState(() => _saveSheetsOpen = true);
    final action = await FilmMenuSheet.show(context, _save);
    if (!mounted) return;
    setState(() => _saveSheetsOpen = false);
    if (action == FilmMenuAction.saveVideo) await _saveVideo(state);
  }

  /// Save video (#617): an unlocked film renders to a temporary MP4 and
  /// goes to Photos while it holds still behind the save sheet; a preview
  /// opens the unlock sheet instead (Leo). The temporary file goes when
  /// the sheet closes.
  Future<void> _saveVideo(WrapUpState state) async {
    final gate = _gate;
    if (gate == null || _saveSheetsOpen) return;
    if (gate.isPreview) {
      await _openOptions(state);
      return;
    }
    setState(() => _saveSheetsOpen = true);
    gate.pause();
    // A save already under way carries on: the sheet just shows it again.
    unawaited(_save.save(_frameTap.current, title: _filmTitle(state)));
    await FilmSaveSheet.show(context, _save);
    await _save.close();
    if (!mounted) return;
    gate.resume();
    setState(() => _saveSheetsOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final tripId = widget.tripId;
    final wrapUpAsync = ref.watch(wrapUpControllerProvider(tripId));
    ref.listen(wrapUpControllerProvider(tripId), (_, next) {
      if (!next.isLoading && _isDirectorOff(next.error)) {
        unawaited(_askDirectorForBuild());
      }
    });
    final buildState = ref.watch(filmBuildControllerProvider(tripId));
    if (buildState.startedAt case final startedAt?) {
      _buildStartedAt = startedAt;
    }
    final state = wrapUpAsync.value;
    // A build that failed with no film to show: the balloon comes down,
    // also when the screen had gone (a film built in the background whose
    // photos then failed to load).
    final failed = wrapUpAsync.hasError && !wrapUpAsync.isLoading;
    final showBuilding = _building || (failed && state == null);
    // Refused for the Storyni Director: the balloon floats on under the
    // Turn on sheet.
    final failure = !failed || _isDirectorOff(wrapUpAsync.error)
        ? null
        : switch (wrapUpAsync.error) {
            PresentationFailureException(failure: NetworkFailure()) =>
              FilmBuildFailure.offline,
            _ => FilmBuildFailure.other,
          };

    return Scaffold(
      backgroundColor: showBuilding
          ? AppColors.buildSkyTop
          : AppColors.background,
      body: Stack(
        children: [
          if (state != null)
            Positioned.fill(child: _filmBody(context, state))
          else if (!showBuilding)
            const ColoredBox(color: AppColors.filmBackground),
          if (showBuilding)
            Positioned.fill(
              child: FilmBuildingScreen(
                startedAt: _buildStartedAt,
                composing: state != null && !wrapUpAsync.isLoading,
                ready: state != null && !failed && _firstFrameReady(state),
                failure: failure,
                onClose: _closeFilm,
                onRetry: _retryBuild,
                onHandoff: _handoff,
              ),
            ),
        ],
      ),
    );
  }

  static bool _isDirectorOff(Object? error) =>
      error is PresentationFailureException &&
      error.failure is StoryniDirectorOffFailure;

  /// The film behind the building screen has its first frame: a
  /// template's gate saw its clock start; the classic film its photos.
  bool _firstFrameReady(WrapUpState state) =>
      _isTemplated(state) ? (_gate?.firstFrameReady ?? false) : _classicReady;

  /// One of the six templates plays, not the classic film: only they
  /// offer their frames to Save video (#617).
  bool _isTemplated(WrapUpState state) =>
      (!_goldenVowsFailed && state.goldenVows != null) ||
      (!_neonNightFailed && state.neonNight != null) ||
      (!_fieldNotesFailed && state.fieldNotes != null) ||
      (!_firstSnowFailed && state.firstSnow != null) ||
      (!_sunkissedFailed && state.sunkissed != null) ||
      (!_skyFailed && state.skyStory != null);

  /// The film that plays now: a template's name, else `classic`.
  String _playingFilm(WrapUpState state) {
    if (!_goldenVowsFailed && state.goldenVows != null) return 'golden_vows';
    if (!_neonNightFailed && state.neonNight != null) return 'neon_night';
    if (!_fieldNotesFailed && state.fieldNotes != null) return 'field_notes';
    if (!_firstSnowFailed && state.firstSnow != null) return 'first_snow';
    if (!_sunkissedFailed && state.sunkissed != null) return 'sunkissed';
    if (!_skyFailed && state.skyStory != null) return 'sky_story';
    return 'classic';
  }

  /// [film] crashed while playing: hand over to the next film for good
  /// ([markFailed]) and log which film took over (#632).
  void _filmFailed(
    WrapUpState state,
    String film,
    Object error,
    StackTrace stack,
    VoidCallback markFailed,
  ) {
    if (!mounted) return;
    setState(markFailed);
    final log = ref.read(filmFallbackLogProvider);
    // Fire and forget: the log never holds up the film taking over.
    unawaited(
      log.report(
        tripId: widget.tripId,
        fromTemplate: film,
        toTemplate: _playingFilm(state),
        error: error,
        stack: stack,
      ),
    );
  }

  Widget _filmBody(BuildContext context, WrapUpState state) {
    final tripId = widget.tripId;
    return Builder(
      builder: (context) {
        final goldenVows = _goldenVowsFailed ? null : state.goldenVows;
        final neonNight = _neonNightFailed ? null : state.neonNight;
        final fieldNotes = _fieldNotesFailed ? null : state.fieldNotes;
        final firstSnow = _firstSnowFailed ? null : state.firstSnow;
        final sunkissed = _sunkissedFailed ? null : state.sunkissed;
        final skyStory = _skyFailed ? null : state.skyStory;
        // The hide timer starts with the film, not while it's made.
        if (!_hudArmed && !_building) {
          _hudArmed = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showHudBriefly();
          });
        }
        // Nothing of the player's shows over the options sheet (#610)
        // or the building screen (#618).
        final hudShown =
            !_optionsOpen &&
            !_saveSheetsOpen &&
            !_building &&
            (_hudVisible || MediaQuery.accessibleNavigationOf(context));
        final gate = _gateFor(state);
        return FilmExportScope(
          tap: _frameTap,
          child: Stack(
            children: [
              Positioned.fill(
                child: FilmPreviewFreeze(
                  gate: gate,
                  child: GestureDetector(
                    key: const Key('wrap-up-film-tap'),
                    behavior: HitTestBehavior.opaque,
                    onTap: _toggleHud,
                    child: NotificationListener<FilmLoopNotification>(
                      onNotification: _onFilmLoop,
                      child: goldenVows != null
                          ? _GoldenVowsFilm(
                              preview: gate,
                              state: state,
                              story: goldenVows,
                              music: widget.goldenVowsMusic,
                              muted: _muted,
                              onFailure: (error, stack) => _filmFailed(
                                state,
                                'golden_vows',
                                error,
                                stack,
                                () => _goldenVowsFailed = true,
                              ),
                            )
                          : neonNight != null
                          ? _NeonNightFilm(
                              preview: gate,
                              state: state,
                              story: neonNight,
                              music: widget.neonNightMusic,
                              muted: _muted,
                              onFailure: (error, stack) => _filmFailed(
                                state,
                                'neon_night',
                                error,
                                stack,
                                () => _neonNightFailed = true,
                              ),
                            )
                          : fieldNotes != null
                          ? _FieldNotesFilm(
                              preview: gate,
                              state: state,
                              story: fieldNotes,
                              music: widget.fieldNotesMusic,
                              muted: _muted,
                              onFailure: (error, stack) => _filmFailed(
                                state,
                                'field_notes',
                                error,
                                stack,
                                () => _fieldNotesFailed = true,
                              ),
                            )
                          : firstSnow != null
                          ? _FirstSnowFilm(
                              preview: gate,
                              state: state,
                              story: firstSnow,
                              music: widget.firstSnowMusic,
                              muted: _muted,
                              onFailure: (error, stack) => _filmFailed(
                                state,
                                'first_snow',
                                error,
                                stack,
                                () => _firstSnowFailed = true,
                              ),
                            )
                          : sunkissed != null
                          ? _SunkissedFilm(
                              preview: gate,
                              state: state,
                              plan: sunkissed,
                              music: widget.sunkissedMusic,
                              muted: _muted,
                              onFailure: (error, stack) => _filmFailed(
                                state,
                                'sunkissed',
                                error,
                                stack,
                                () => _sunkissedFailed = true,
                              ),
                            )
                          : skyStory != null
                          ? _SkyStoryFilm(
                              preview: gate,
                              state: state,
                              story: skyStory,
                              music: widget.skyMusic,
                              muted: _muted,
                              onFailure: (error, stack) => _filmFailed(
                                state,
                                'sky_story',
                                error,
                                stack,
                                () => _skyFailed = true,
                              ),
                            )
                          : _WrapUpFilmReady(
                              onReady: () {
                                if (mounted && !_classicReady) {
                                  setState(() => _classicReady = true);
                                }
                              },
                              // Keyed on generatedAt (stable across a "Keep
                              // forever" publish) so asset prep — signed cover
                              // URL, precache, grain generation — runs once per
                              // wrap-up, not on every state change.
                              key: ValueKey(state.wrapUp.generatedAt),
                              state: state,
                            ),
                    ),
                  ),
                ),
              ),
              // Independent of asset prep — closing the film or publishing
              // must never wait on photo precaching.
              IgnorePointer(
                ignoring: !hudShown,
                child: AnimatedOpacity(
                  key: const Key('wrap-up-film-hud-fade'),
                  opacity: hudShown ? 1 : 0,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : AppMotion.filmHudFade,
                  child: WrapUpFilmHud(
                    tripId: tripId,
                    isPublished: state.wrapUp.isPublished,
                    openedFromMemory: widget.openedFromMemory,
                    isOutOfDate: state.isOutOfDate,
                    refreshCapped: state.wrapUp.refreshCapped,
                    isPreview: gate.isPreview,
                    showsPreviewEnd: gate.reached,
                    muted: _muted,
                    exportTap: _frameTap,
                    photoUrls: state.photoUrlById.values.toList(),
                    // Save video is iOS only for launch (#617).
                    onMore: _savesVideo(state) ? () => _openMenu(state) : null,
                    onSaveVideo: _savesVideo(state)
                        ? () => _saveVideo(state)
                        : null,
                    showsEnding: _endedPass,
                    onToggleMute:
                        // The classic film has no music to mute.
                        goldenVows == null &&
                            neonNight == null &&
                            skyStory == null &&
                            fieldNotes == null &&
                            firstSnow == null &&
                            sunkissed == null
                        ? null
                        : () => setState(() => _muted = !_muted),
                  ),
                ),
              ),
              if (gate.reached && !_optionsOpen)
                Positioned(
                  left: _endCardInset,
                  right: _endCardInset,
                  // 34 (22 on SE), never into the home indicator.
                  bottom: math.max(
                    FilmPreviewEndCard.bottomFor(MediaQuery.sizeOf(context)),
                    MediaQuery.paddingOf(context).bottom,
                  ),
                  child: FilmPreviewEndCard(
                    dataLine: filmPreviewDataLine(
                      context.l10n,
                      state.wrapUp.previewDays,
                      gate.remainingSeconds,
                    ),
                    hasPasses: _hasPasses,
                    isBusy: _spendingPass,
                    onUsePass: _usePass,
                    onUnlockOptions: () => _openOptions(state),
                    onNotNow: _closeFilm,
                  ),
                ),
              Positioned(
                top: _unlockedPillTop,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _showUnlocked ? 1 : 0,
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : AppMotion.filmHudFade,
                    child: Center(
                      child: DecoratedBox(
                        key: const Key('film-preview-unlocked-pill'),
                        decoration: const BoxDecoration(
                          color: AppColors.scrim,
                          borderRadius: AppRadius.pillRadius,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.base,
                            vertical: AppSpacing.sm,
                          ),
                          child: Text(
                            context.l10n.filmPreview_unlocked,
                            style: AppTypography.bodyEmphasis,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The Field Notes film over the memory's photos (#494). Its clock waits
/// for the backgrounds and photos (at most a few seconds) so no print is
/// pinned up empty. It holds still while the phone reduces motion.
class _FieldNotesFilm extends StatefulWidget {
  const _FieldNotesFilm({
    required this.preview,
    required this.state,
    required this.story,
    required this.music,
    required this.muted,
    required this.onFailure,
  });

  final WrapUpState state;
  final FieldNotesStory story;
  final FilmMusicPlayer Function() music;
  final bool muted;
  final void Function(Object error, StackTrace stack) onFailure;
  final FilmPreviewGate preview;

  @override
  State<_FieldNotesFilm> createState() => _FieldNotesFilmState();
}

class _FieldNotesFilmState extends State<_FieldNotesFilm> {
  /// A method tear-off, so it stays equal across rebuilds and the film
  /// doesn't restart; it reads the latest URLs from the widget.
  ImageProvider? _photo(String id) {
    final url = widget.state.imageUrlForPhoto(id);
    return url == null ? null : WrapUpFilmPhoto.sourceFor(url);
  }

  @override
  Widget build(BuildContext context) {
    return FieldNotesCanvas(
      story: widget.story,
      photo: _photo,
      reduced: MediaQuery.disableAnimationsOf(context),
      // On its track's clock (99 bpm): the music's beats are the film's.
      beat: FnTrack.beat,
      music: widget.music,
      muted: widget.muted,
      onFailure: widget.onFailure,
      preview: widget.preview,
    );
  }
}

/// The First Snow film over the memory's photos (#508). Its clock waits
/// for the plates and photos (at most a few seconds); it plays on its
/// track's clock (92 bpm). It holds still while the phone reduces motion.
class _FirstSnowFilm extends StatefulWidget {
  const _FirstSnowFilm({
    required this.preview,
    required this.state,
    required this.story,
    required this.music,
    required this.muted,
    required this.onFailure,
  });

  final WrapUpState state;
  final FirstSnowStory story;
  final FilmMusicPlayer Function() music;
  final bool muted;
  final void Function(Object error, StackTrace stack) onFailure;
  final FilmPreviewGate preview;

  @override
  State<_FirstSnowFilm> createState() => _FirstSnowFilmState();
}

class _FirstSnowFilmState extends State<_FirstSnowFilm> {
  /// A method tear-off, so it stays equal across rebuilds and the film
  /// doesn't restart; it reads the latest URLs from the widget.
  ImageProvider? _photo(String id) {
    final url = widget.state.imageUrlForPhoto(id);
    return url == null ? null : WrapUpFilmPhoto.sourceFor(url);
  }

  @override
  Widget build(BuildContext context) {
    return FirstSnowCanvas(
      story: widget.story,
      photo: _photo,
      reduced: MediaQuery.disableAnimationsOf(context),
      // On the film's own tempo (#557: 86–92 bpm, picked by the server);
      // the track plays at film bpm / track bpm.
      music: widget.music,
      muted: widget.muted,
      onFailure: widget.onFailure,
      preview: widget.preview,
    );
  }
}

/// The Sunkissed film over the memory's photos (#551). Its clock waits for
/// the plates, sprites and photos (at most a few seconds); it plays on its
/// track's clock (100 bpm). The phone's Reduce Motion holds its cameras,
/// parks the balloon and turns every cut into a half-beat crossfade.
class _SunkissedFilm extends StatefulWidget {
  const _SunkissedFilm({
    required this.preview,
    required this.state,
    required this.plan,
    required this.music,
    required this.muted,
    required this.onFailure,
  });

  final WrapUpState state;
  final SkPlan plan;
  final FilmMusicPlayer Function() music;
  final bool muted;
  final void Function(Object error, StackTrace stack) onFailure;
  final FilmPreviewGate preview;

  @override
  State<_SunkissedFilm> createState() => _SunkissedFilmState();
}

class _SunkissedFilmState extends State<_SunkissedFilm> {
  /// A method tear-off, so it stays equal across rebuilds and the film
  /// doesn't restart; it reads the latest URLs from the widget.
  ImageProvider? _photo(String id) {
    final url = widget.state.imageUrlForPhoto(id);
    return url == null ? null : WrapUpFilmPhoto.sourceFor(url);
  }

  @override
  Widget build(BuildContext context) {
    return SunkissedCanvas(
      plan: widget.plan,
      photo: _photo,
      reduced: MediaQuery.disableAnimationsOf(context),
      music: widget.music,
      muted: widget.muted,
      onFailure: widget.onFailure,
      preview: widget.preview,
    );
  }
}

/// The Sky Story film over the memory's photos. It starts at once — its
/// first seconds are sky and title — and the photos stream in behind it,
/// decoded no bigger than the film can show.
class _SkyStoryFilm extends StatefulWidget {
  const _SkyStoryFilm({
    required this.preview,
    required this.state,
    required this.story,
    required this.music,
    required this.muted,
    required this.onFailure,
  });

  final WrapUpState state;
  final SkyStory story;
  final FilmMusicPlayer Function() music;
  final bool muted;
  final void Function(Object error, StackTrace stack) onFailure;
  final FilmPreviewGate preview;

  @override
  State<_SkyStoryFilm> createState() => _SkyStoryFilmState();
}

class _SkyStoryFilmState extends State<_SkyStoryFilm> {
  /// A method tear-off, so it stays equal across rebuilds and the film
  /// doesn't restart; it reads the latest URLs from the widget.
  ImageProvider? _photo(String id) {
    final url = widget.state.imageUrlForPhoto(id);
    return url == null ? null : WrapUpFilmPhoto.sourceFor(url);
  }

  @override
  Widget build(BuildContext context) {
    return SkyStoryCanvas(
      story: widget.story,
      photo: _photo,
      music: widget.music,
      muted: widget.muted,
      onFailure: widget.onFailure,
      preview: widget.preview,
    );
  }
}

/// The Golden Vows film over the memory's photos (#346). Its clock waits
/// for the photos (at most a few seconds) so no page turns over an empty
/// print.
class _GoldenVowsFilm extends StatefulWidget {
  const _GoldenVowsFilm({
    required this.preview,
    required this.state,
    required this.story,
    required this.music,
    required this.muted,
    required this.onFailure,
  });

  final WrapUpState state;
  final GoldenVowsStory story;
  final FilmMusicPlayer Function() music;
  final bool muted;
  final void Function(Object error, StackTrace stack) onFailure;
  final FilmPreviewGate preview;

  @override
  State<_GoldenVowsFilm> createState() => _GoldenVowsFilmState();
}

class _GoldenVowsFilmState extends State<_GoldenVowsFilm> {
  /// A method tear-off, so it stays equal across rebuilds and the film
  /// doesn't restart; it reads the latest URLs from the widget.
  ImageProvider? _photo(String id) {
    final url = widget.state.imageUrlForPhoto(id);
    return url == null ? null : WrapUpFilmPhoto.sourceFor(url);
  }

  @override
  Widget build(BuildContext context) {
    return GoldenVowsCanvas(
      story: widget.story,
      photo: _photo,
      music: widget.music,
      muted: widget.muted,
      onFailure: widget.onFailure,
      preview: widget.preview,
    );
  }
}

/// The Neon Night film over the memory's photos (#363), on its music's
/// beat. Its clock waits for the photos (at most a few seconds); it plays
/// the softer version under Reduce flashing or the phone's reduced motion.
class _NeonNightFilm extends ConsumerStatefulWidget {
  const _NeonNightFilm({
    required this.preview,
    required this.state,
    required this.story,
    required this.music,
    required this.muted,
    required this.onFailure,
  });

  final WrapUpState state;
  final NeonNightStory story;
  final FilmMusicPlayer Function() music;
  final bool muted;
  final void Function(Object error, StackTrace stack) onFailure;
  final FilmPreviewGate preview;

  @override
  ConsumerState<_NeonNightFilm> createState() => _NeonNightFilmState();
}

class _NeonNightFilmState extends ConsumerState<_NeonNightFilm> {
  /// A method tear-off, so it stays equal across rebuilds and the film
  /// doesn't restart; it reads the latest URLs from the widget.
  ImageProvider? _photo(String id) {
    final url = widget.state.imageUrlForPhoto(id);
    return url == null ? null : WrapUpFilmPhoto.sourceFor(url);
  }

  @override
  Widget build(BuildContext context) {
    return NeonNightCanvas(
      story: widget.story,
      photo: _photo,
      reducedFlashing: watchReduceFlashing(context, ref),
      beat: NeonTrack.beat,
      music: widget.music,
      muted: widget.muted,
      onFailure: widget.onFailure,
      preview: widget.preview,
    );
  }
}

class _ResolvedFilmAssets {
  const _ResolvedFilmAssets({this.coverImage, this.grainImage});

  final ImageProvider? coverImage;
  final ui.Image? grainImage;
}

class _WrapUpFilmReady extends ConsumerStatefulWidget {
  const _WrapUpFilmReady({
    required this.state,
    required this.onReady,
    super.key,
  });

  final WrapUpState state;

  /// Its photos are in: the building screen may lift off (#618).
  final VoidCallback onReady;

  @override
  ConsumerState<_WrapUpFilmReady> createState() => _WrapUpFilmReadyState();
}

class _WrapUpFilmReadyState extends ConsumerState<_WrapUpFilmReady> {
  late final Future<_ResolvedFilmAssets> _assetsFuture;
  final _photoPins = WrapUpFilmPhotoPins();

  @override
  void initState() {
    super.initState();
    _assetsFuture = _prepareAssets();
  }

  @override
  void dispose() {
    _photoPins.dispose();
    super.dispose();
  }

  Future<void> _safePrecache(ImageProvider provider) async {
    if (!mounted) return;
    try {
      await precacheImage(provider, context);
    } catch (_) {
      // A broken/unreachable photo shouldn't block the whole film.
    }
  }

  Future<_ResolvedFilmAssets> _prepareAssets() async {
    final wrapUp = widget.state.wrapUp;

    ImageProvider? coverImage;
    final coverPath = wrapUp.coverPhoto.imagePath;
    if (coverPath != null && coverPath.isNotEmpty) {
      final assetPath = resolveAssetCoverPath(coverPath);
      if (assetPath != null) {
        coverImage = AssetImage(assetPath);
      } else {
        try {
          final url = await ref.read(coverImageUrlProvider(coverPath).future);
          coverImage = CachedNetworkImageProvider(
            url,
            cacheKey: storageCacheKey(url),
          );
        } catch (_) {
          coverImage = null;
        }
      }
    }

    // Only what the film can ever show: the ≤8 moment photos with their
    // collage tiles (≤6 per moment) and the two Flurries' photos (≤15
    // each) — bounded regardless of trip size.
    //
    // Each Moment's own photo is the one a print flips face-up onto, so
    // those are pinned live for the whole film — the rest (≤ 8×5 collage
    // extras + ≤ 30 Flurry prints) are best-effort in the LRU image cache,
    // where pinning them all could cost hundreds of MB on a big memory.
    final pinnedUrls = <String>{
      for (final moment in wrapUp.moments)
        ?widget.state.imageUrlForPhoto(moment.photoId),
    };
    final urls = <String>{};
    for (final photoRef in [
      for (final moment in wrapUp.moments) ...moment.allPhotoRefs,
      ...wrapUp.flurry1Photos,
      ...wrapUp.flurry2Photos,
    ]) {
      final url = widget.state.imageUrlForPhoto(photoRef.photoId);
      if (url != null && !pinnedUrls.contains(url)) urls.add(url);
    }

    final grainFuture = WrapUpFilmGrain.generate();

    // Closed during the cover-URL await: pins taken now would outlive
    // dispose() and never be released.
    if (!mounted) return const _ResolvedFilmAssets();

    // A single slow/unreachable photo must not hold up the whole film
    // indefinitely — precaching is best-effort within a bounded wait, not a
    // hard prerequisite (the frame widgets already degrade gracefully when
    // an image is still loading or missing).
    await Future.wait([
      for (final url in pinnedUrls)
        _photoPins.pin(WrapUpFilmPhoto.providerFor(url)),
      for (final url in urls) _safePrecache(WrapUpFilmPhoto.providerFor(url)),
      if (coverImage != null) _safePrecache(coverImage),
    ]).timeout(const Duration(seconds: 6), onTimeout: () => const []);

    final grainImage = await grainFuture;
    return _ResolvedFilmAssets(coverImage: coverImage, grainImage: grainImage);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ResolvedFilmAssets>(
      future: _assetsFuture,
      builder: (context, snapshot) {
        final assets = snapshot.data;
        if (assets == null) {
          return const ColoredBox(color: AppColors.filmBackground);
        }
        WidgetsBinding.instance.addPostFrameCallback((_) => widget.onReady());

        return WrapUpFilmCanvas(
          wrapUp: widget.state.wrapUp,
          photoUrlById: widget.state.photoUrlById,
          coverImage: assets.coverImage,
          grainImage: assets.grainImage,
        );
      },
    );
  }
}
