import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../export/film_frame_source.dart';
import '../film_effect_tier.dart';
import '../film_loop.dart';
import '../film_music.dart';
import '../sky_story/guarded_painter.dart';
import 'first_snow_story.dart';
import 'fs_images.dart';
import 'fs_motion.dart';
import 'fs_painter.dart';
import 'fs_text.dart';
import 'fs_timeline.dart';
import 'fs_tokens.dart';
import 'fs_track.dart';
import '../preview/film_preview_cut.dart';
import '../preview/film_preview_gate.dart';

/// The First Snow film (#508): a quiet winter film, one 1080 × 1920
/// composition on one looping clock, every frame a pure function of film
/// time ([FsFilmPainter]). It plays the scenes and beats the server cut
/// (`content.first_snow`), held to its limit on the player's clock
/// ([FsFit]). With [music] it plays its track on the track's clock
/// ([FsTrack], 92 bpm), the music following the film. No frame is drawn
/// before its plates and photos are decoded. Its fixed words are in the
/// film's language.
class FirstSnowCanvas extends StatefulWidget {
  const FirstSnowCanvas({
    required this.story,
    required this.photo,
    this.reduced = false,
    this.quality,
    this.beat,
    this.music,
    this.muted = false,
    this.onFailure,
    this.preview,
    super.key,
  });

  final FirstSnowStory story;

  /// Each photo's full-size image; the film decodes it at the sizes it
  /// needs. Null → a cold grey print.
  final ImageProvider? Function(String id) photo;

  /// Spec §9: no push-ins, pans, turning or drift; ice only fades; snow at
  /// half speed. Follows the phone's reduce motion.
  final bool reduced;

  /// How many particles it draws. Null: the phone's ([FilmEffectTier],
  /// from its memory). A saved video always draws [FsQuality.full]
  /// ([exportFrames]).
  final FsQuality? quality;

  /// The film's clock: the story's tempo (92 bpm) unless given.
  final FsBeat? beat;

  /// Makes the player for the film's music, or null for a silent film.
  final FilmMusicPlayer Function()? music;

  final bool muted;

  /// Called once, after the frame, if painting throws.
  final void Function(Object error, StackTrace stack)? onFailure;

  /// A locked memory's preview (#600): stops the film at the end of
  /// chapter 1 until it's unlocked. Null plays the whole film.
  final FilmPreviewGate? preview;

  /// The film as it plays [story] on [beat].
  /// A film on [timeline] as a saved video sees it (#617): never Reduce
  /// Motion's stills, and always the full particle tier whatever the phone
  /// plays on screen ([FilmEffectTier.export], #634). [painterAt] makes the
  /// film's painter at a tier.
  static FilmFrameSource exportFrames(
    FsTimeline timeline,
    FsFilmPainter Function(FsQuality quality) painterAt, {
    Future<void> Function()? ready,
    Future<void> Function(double t)? prepare,
  }) {
    final painter = painterAt(
      FilmEffectTier.export == FilmEffects.light
          ? FsQuality.light
          : FsQuality.full,
    );
    return FilmFrameSource(
      template: 'first_snow',
      length: timeline.total,
      track: FilmTrack(
        FsTrack.asset,
        speed: FsTrack.speedFor(timeline.beat.bpm),
      ),
      ready: ready,
      prepare: prepare,
      paint: (canvas, t) => painter.paint(canvas, t, reduce: false),
    );
  }

  static ({FirstSnowStory story, FsTimeline timeline}) filmFor(
    FirstSnowStory story, {
    FsBeat? beat,
  }) {
    final clock = beat ?? FsBeat(story.bpm);
    final fitted = FsFit.toLimit(story, beat: clock);
    return (story: fitted, timeline: FsTimeline.forStory(fitted, beat: clock));
  }

  @override
  State<FirstSnowCanvas> createState() => _FirstSnowCanvasState();
}

/// The running film, for tests: how long the player loops it.
abstract interface class FirstSnowPlayback {
  Duration get playLength;
}

class _FirstSnowCanvasState extends State<FirstSnowCanvas>
    with SingleTickerProviderStateMixin, FilmFrameOffer
    implements FirstSnowPlayback {
  @override
  Duration get playLength => _controller.duration ?? Duration.zero;

  late final AnimationController _controller = AnimationController(
    vsync: this,
  );
  late final _clock = _FilmClock(_controller);
  late final _loop = FilmLoopWatcher(_controller, _onLoop);
  FilmMusic? _music;
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: () => _music?.pause(),
  );
  late FirstSnowStory _story;
  late FsTimeline _timeline;
  final FsText _text = FsText();
  List<ui.Image> _grain = const [];
  FsImages? _images;
  FsFilmPainter? _painter;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _clock.addListener(_syncMusic);
    _lifecycle;
    _loop;
    _start();
  }

  void _onLoop() {
    if (mounted) const FilmLoopNotification().dispatch(context);
  }

  void _load() {
    withdrawFrames();
    _images?.dispose();
    _ready = false;
    final images = _images = FsImages(
      widget.photo,
      story: _story,
      timeline: _timeline,
    );
    _painter = null;
    unawaited(
      Future.wait([
        images.ready(),
        FsGrain.make().then((g) => _grain = g),
      ]).then((_) {
        if (!mounted || _images != images) return;
        setState(() {
          _ready = true;
          _painter = _painterFor(images);
        });
        _play();
      }),
    );
  }

  /// The film's painter at the tier the caller gave, else the device's.
  FsFilmPainter _painterFor(FsImages images) {
    FsFilmPainter build(FsQuality q) => _painterAt(images, q);
    final given = widget.quality;
    if (given != null) return build(given);
    return build(FilmEffectTier.light ? FsQuality.light : FsQuality.full);
  }

  FsFilmPainter _painterAt(FsImages images, FsQuality quality) => FsFilmPainter(
    story: _story,
    timeline: _timeline,
    images: images,
    text: _text,
    grain: _grain,
    quality: quality,
  );

  FilmFrameSource _exportFrames(FsImages images) =>
      FirstSnowCanvas.exportFrames(
        _timeline,
        (quality) => _painterAt(images, quality),
        ready: () => images.ready(cap: FilmFrameSource.photoWait),
        prepare: (t) => images.prepare(t, export: true),
      );

  void _syncMusic() {
    _music?.sync(_clock.value, running: _controller.isAnimating);
    // The scenes around the one playing are decoded, the rest let go
    // (#642). Only while it plays: a save moves them itself.
    if (_ready && _controller.isAnimating) {
      unawaited(_images?.prepare(_clock.value));
    }
  }

  void _start() {
    try {
      final film = FirstSnowCanvas.filmFor(widget.story, beat: widget.beat);
      _story = film.story;
      _timeline = film.timeline;
    } catch (error, stack) {
      _story = widget.story;
      _timeline = FsTimeline.forStory(widget.story);
      _fail(error, stack);
      return;
    }
    unawaited(_music?.dispose());
    final player = widget.music?.call();
    _music = player == null
        ? null
        : (FilmMusic(
            player,
            filmLength: _timeline.total,
            // The track plays at the film's tempo (#557).
            speed: FsTrack.speedFor(_timeline.beat.bpm),
          )..muted = widget.muted);
    _clock.total = _timeline.total;
    _text.dispose();
    _load();
    _controller
      ..stop()
      ..duration = Duration(microseconds: (_timeline.total * 1e6).round())
      ..value = 0;
    widget.preview?.attach(
      controller: _controller,
      total: _timeline.total,
      stopAt: FilmPreviewCut.firstSnow(_timeline),
      music: _music,
    );
    _play();
  }

  void _play() {
    if (!_ready || _failed || !mounted || _timeline.total <= 0) return;
    unawaited(_controller.repeat());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) _music?.pause();
  }

  @override
  void didUpdateWidget(FirstSnowCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _music?.muted = widget.muted;
    if (oldWidget.story != widget.story ||
        oldWidget.photo != widget.photo ||
        oldWidget.beat?.bpm != widget.beat?.bpm) {
      _start();
    } else if (oldWidget.reduced != widget.reduced) {
      // The same film, stiller or not: it keeps playing where it was.
      setState(() {});
    }
  }

  void _fail(Object error, StackTrace stack) {
    if (_failed) return;
    _failed = true;
    withdrawFrames();
    debugPrint('First Snow failed; the film stops: $error\n$stack');
    _music?.pause();
    _controller.stop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {});
      widget.onFailure?.call(error, stack);
    });
  }

  @override
  void dispose() {
    withdrawFrames();
    _loop.dispose();
    _lifecycle.dispose();
    _clock.removeListener(_syncMusic);
    unawaited(_music?.dispose());
    _text.dispose();
    _images?.dispose();
    _clock.dispose();
    widget.preview?.detach(_controller);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final painter = _painter;
    final images = _images;
    if (_failed || !_ready || painter == null || images == null) {
      return const ColoredBox(color: FsColors.base);
    }
    offerFrames(() => _exportFrames(images));
    return ColoredBox(
      color: Colors.black,
      child: FittedBox(
        child: SizedBox(
          width: FsFrame.width,
          height: FsFrame.height,
          child: ClipRect(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: GuardedPainter(
                  _FramePainter(painter, _clock, reduced: widget.reduced),
                  repaint: _clock,
                  onError: _fail,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.film, this.time, {required this.reduced})
    : super(repaint: time);

  final FsFilmPainter film;
  final ValueNotifier<double> time;
  final bool reduced;

  @override
  void paint(Canvas canvas, Size size) =>
      film.paint(canvas, time.value, reduce: reduced);

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.film != film || old.reduced != reduced;
}

/// The controller's 0–1 value as film seconds.
class _FilmClock extends ValueNotifier<double> {
  _FilmClock(this._controller) : super(0) {
    _controller.addListener(_tick);
  }

  final AnimationController _controller;

  double total = 0;

  void _tick() => value = _controller.value * total;

  @override
  void dispose() {
    _controller.removeListener(_tick);
    super.dispose();
  }
}
