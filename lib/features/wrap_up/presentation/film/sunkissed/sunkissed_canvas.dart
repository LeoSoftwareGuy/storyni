import 'dart:async';

import 'package:flutter/material.dart';

import '../film_loop.dart';
import '../export/film_frame_source.dart';
import 'sk_track.dart';
import '../film_music.dart';
import '../sky_story/guarded_painter.dart';
import 'sk_film.dart';
import 'sk_images.dart';
import 'sk_story.dart';
import 'sk_tokens.dart';
import '../film_effect_tier.dart';
import '../preview/film_preview_cut.dart';
import '../preview/film_preview_gate.dart';

/// The Sunkissed film (#551): a warm-weather film, one 540 × 960
/// composition on one looping clock, every frame a pure function of film
/// time ([SkFilm.paint]). It plays the scenes, beats, photos and words the
/// server cut (`content.sunkissed`) as sent, on the track's clock (100 bpm).
/// No frame is drawn before its plates, sprites and photos are
/// decoded (at most a few seconds). The particle tier is the phone's
/// ([FilmEffectTier], from its memory) unless [lowTier] is given; a saved
/// video always draws the full tier ([exportFrames]).
///
/// [reduced] (the phone's Reduce Motion): the cameras are held, the ambient
/// layers and the grain stand still, the balloon is parked, and every cut
/// is a half-beat crossfade with no photo flying across it.
class SunkissedCanvas extends StatefulWidget {
  const SunkissedCanvas({
    required this.plan,
    required this.photo,
    this.reduced = false,
    this.lowTier,
    this.music,
    this.muted = false,
    this.onFailure,
    this.preview,
    super.key,
  });

  final SkPlan plan;

  /// Each photo's full-size image; the film decodes it at the size it
  /// needs. Null → a blank print.
  final ImageProvider? Function(String id) photo;

  final bool reduced;

  /// The light particle tier; null: picked once from the device when the
  /// film starts. An MP4 export passes false.
  final bool? lowTier;

  /// Makes the player for the film's music, or null for a silent film.
  final FilmMusicPlayer Function()? music;
  final bool muted;

  /// Called once, after the frame, if painting throws.
  final void Function(Object error, StackTrace stack)? onFailure;

  /// A locked memory's preview (#600): stops the film at the end of
  /// chapter 1 until it's unlocked. Null plays the whole film.
  final FilmPreviewGate? preview;

  /// [plan] as a saved video sees it (#617): the film as planned (never
  /// Reduce Motion's held cameras), always on the full particle tier,
  /// whatever the phone plays on screen ([FilmEffectTier.export], #634).
  static FilmFrameSource exportFrames(
    SkPlan plan,
    SkImageSource images, {
    Future<void> Function()? ready,
    Future<void> Function(double t)? prepare,
  }) => FilmFrameSource(
    template: 'sunkissed',
    length: plan.total,
    // Sunkissed draws in its prototype's 540 × 960.
    design: const Size(SkFrame.width, SkFrame.height),
    track: const FilmTrack(SkTrack.asset),
    ready: ready,
    prepare: prepare,
    paint: (canvas, t) => SkFilm.paint(
      canvas,
      plan,
      t,
      images,
      lowTier: FilmEffectTier.export == FilmEffects.light,
      reduced: false,
    ),
  );

  @override
  State<SunkissedCanvas> createState() => _SunkissedCanvasState();
}

/// The running film, for tests: how long the player loops it.
abstract interface class SunkissedPlayback {
  Duration get playLength;
}

class _SunkissedCanvasState extends State<SunkissedCanvas>
    with SingleTickerProviderStateMixin, FilmFrameOffer
    implements SunkissedPlayback {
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
  SkImages? _images;
  bool _ready = false;
  bool _failed = false;
  bool _light = false;

  /// The plan as it plays: cameras held under Reduce Motion.
  late SkPlan _plan;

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

  SkPlan get _playing => widget.reduced ? widget.plan.asStill() : widget.plan;

  void _syncMusic() {
    _music?.sync(_clock.value, running: _controller.isAnimating);
    // The scenes around the one playing are decoded, the rest let go
    // (#634). Only while it plays: an export moves them itself.
    if (_ready && _controller.isAnimating) {
      unawaited(_images?.prepare(_clock.value));
    }
  }

  void _start() {
    withdrawFrames();
    _plan = _playing;
    unawaited(_music?.dispose());
    final player = widget.music?.call();
    _music = player == null
        ? null
        : (FilmMusic(player, filmLength: _plan.total)..muted = widget.muted);
    _clock.total = _plan.total;
    _images?.dispose();
    _ready = false;
    final images = _images = SkImages(widget.photo, plan: widget.plan);
    unawaited(
      images.ready().then((_) {
        if (!mounted || _images != images) return;
        // Once, from the device; never per frame.
        _light = widget.lowTier ?? FilmEffectTier.light;
        setState(() => _ready = true);
        _play();
      }),
    );
    _controller
      ..stop()
      ..duration = Duration(microseconds: (_plan.total * 1e6).round())
      ..value = 0;
    widget.preview?.attach(
      controller: _controller,
      total: _plan.total,
      stopAt: FilmPreviewCut.sunkissed(_plan),
      music: _music,
    );
  }

  void _play() {
    if (!_ready || _failed || !mounted || _plan.total <= 0) return;
    unawaited(_controller.repeat());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) _music?.pause();
  }

  @override
  void didUpdateWidget(SunkissedCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _music?.muted = widget.muted;
    if (oldWidget.plan != widget.plan || oldWidget.photo != widget.photo) {
      _start();
    } else if (oldWidget.reduced != widget.reduced) {
      // The same film, stiller or not: it keeps playing where it was.
      setState(() => _plan = _playing);
    }
  }

  void _fail(Object error, StackTrace stack) {
    if (_failed) return;
    _failed = true;
    withdrawFrames();
    debugPrint('Sunkissed failed; the film stops: $error\n$stack');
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
    _images?.dispose();
    _clock.dispose();
    widget.preview?.detach(_controller);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;
    if (_failed || !_ready || images == null) {
      return const ColoredBox(color: Color(0xFFF3DFC0));
    }
    // A video export (#617).
    final plan = widget.plan;
    offerFrames(
      () => SunkissedCanvas.exportFrames(
        plan,
        images,
        ready: () => images.ready(cap: FilmFrameSource.photoWait),
        prepare: (t) => images.prepare(t, export: true),
      ),
    );
    return ColoredBox(
      color: Colors.black,
      child: FittedBox(
        child: SizedBox(
          width: SkFrame.width,
          height: SkFrame.height,
          child: ClipRect(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: GuardedPainter(
                  _FramePainter(
                    _plan,
                    images,
                    _clock,
                    lowTier: _light,
                    reduced: widget.reduced,
                  ),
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
  _FramePainter(
    this.plan,
    this.images,
    this.time, {
    required this.lowTier,
    required this.reduced,
  }) : super(repaint: time);

  final SkPlan plan;
  final SkImages images;
  final ValueNotifier<double> time;
  final bool lowTier;
  final bool reduced;

  @override
  void paint(Canvas canvas, Size size) => SkFilm.paint(
    canvas,
    plan,
    time.value,
    images,
    lowTier: lowTier,
    reduced: reduced,
  );

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.plan != plan ||
      old.images != images ||
      old.lowTier != lowTier ||
      old.reduced != reduced;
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
