import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../export/film_frame_source.dart';
import 'fn_track.dart';
import '../film_music.dart';
import '../sky_story/guarded_painter.dart';
import 'field_notes_story.dart';
import 'fn_images.dart';
import 'fn_photos.dart';
import 'fn_scenes.dart';
import 'fn_text.dart';
import 'fn_timeline.dart';
import 'fn_tokens.dart';
import '../preview/film_preview_cut.dart';
import '../preview/film_preview_gate.dart';

/// The Field Notes film (#494): a hand-kept trail journal, one 1080 × 1920
/// composition on one looping clock, every frame a pure function of film
/// time ([FnFilmPainter]). It plays the scenes and beats the server cut
/// (`content.field_notes`), held to its length on the player's clock
/// ([FnFit]). No frame is drawn before its backgrounds and photos are
/// decoded. Its fixed words are in the film's language.
class FieldNotesCanvas extends StatefulWidget {
  const FieldNotesCanvas({
    required this.story,
    required this.photo,
    this.reduced = false,
    this.beat,
    this.music,
    this.muted = false,
    this.onFailure,
    this.preview,
    super.key,
  });

  final FieldNotesStory story;

  /// Each photo's full-size image; the film decodes it at the sizes it
  /// needs. Null → a warm empty print.
  final ImageProvider? Function(String id) photo;

  /// The still version: no camera moves, sway or drift; prints appear in
  /// place. Follows the phone's reduce motion.
  final bool reduced;

  /// The film's clock: the track's tempo, else the story's (96 bpm).
  final FnBeat? beat;

  /// Makes the player for the film's music, or null for a silent film.
  final FilmMusicPlayer Function()? music;

  final bool muted;

  /// Called once, after the frame, if painting throws.
  final void Function(Object error, StackTrace stack)? onFailure;

  /// A locked memory's preview (#600): stops the film at the end of
  /// chapter 1 until it's unlocked. Null plays the whole film.
  final FilmPreviewGate? preview;

  /// The film as it plays [story] on [beat].
  static ({FieldNotesStory story, FnTimeline timeline}) filmFor(
    FieldNotesStory story, {
    FnBeat? beat,
  }) {
    final clock = beat ?? FnBeat(story.bpm);
    final fitted = FnFit.toLimit(story, beat: clock);
    return (
      story: fitted,
      timeline: FnTimeline.forStory(fitted, beat: clock),
    );
  }

  @override
  State<FieldNotesCanvas> createState() => _FieldNotesCanvasState();
}

/// The running film, for tests: how long the player loops it.
abstract interface class FieldNotesPlayback {
  Duration get playLength;
}

class _FieldNotesCanvasState extends State<FieldNotesCanvas>
    with SingleTickerProviderStateMixin, FilmFrameOffer
    implements FieldNotesPlayback {
  @override
  Duration get playLength => _controller.duration ?? Duration.zero;

  late final AnimationController _controller = AnimationController(
    vsync: this,
  );
  late final _clock = _FilmClock(_controller);
  FilmMusic? _music;
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: () => _music?.pause(),
  );
  late FieldNotesStory _story;
  late FnTimeline _timeline;
  final FnText _text = FnText();
  ui.Image? _grain;
  FnImages? _images;
  FnFilmPainter? _painter;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _clock.addListener(_syncMusic);
    _lifecycle;
    try {
      _grain = FnGrain.make();
    } catch (error, stack) {
      _fail(error, stack);
    }
    _start();
  }

  void _load() {
    withdrawFrames();
    _images?.dispose();
    _ready = false;
    final images = _images = FnImages(widget.photo, story: _story);
    _painter = null;
    unawaited(
      images.ready().then((_) {
        if (!mounted || _images != images) return;
        setState(() {
          _ready = true;
          _painter = FnFilmPainter(
            story: _story,
            timeline: _timeline,
            photos: FnPhotoPainter(images, _text),
            backgrounds: images,
            text: _text,
            grain: _grain,
          );
        });
        _play();
      }),
    );
  }

  void _syncMusic() =>
      _music?.sync(_clock.value, running: _controller.isAnimating);

  void _start() {
    try {
      final film = FieldNotesCanvas.filmFor(widget.story, beat: widget.beat);
      _story = film.story;
      _timeline = film.timeline;
    } catch (error, stack) {
      _story = widget.story;
      _timeline = FnTimeline.forStory(widget.story);
      _fail(error, stack);
      return;
    }
    unawaited(_music?.dispose());
    final player = widget.music?.call();
    _music = player == null
        ? null
        : (FilmMusic(player, filmLength: _timeline.total)
            ..muted = widget.muted);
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
      stopAt: FilmPreviewCut.fieldNotes(_timeline),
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
  void didUpdateWidget(FieldNotesCanvas oldWidget) {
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
    debugPrint('Field Notes failed; the film stops: $error\n$stack');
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
    _text.dispose();
    _images?.dispose();
    _lifecycle.dispose();
    _clock.removeListener(_syncMusic);
    unawaited(_music?.dispose());
    _clock.dispose();
    widget.preview?.detach(_controller);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final painter = _painter;
    if (_failed || !_ready || painter == null) {
      return const ColoredBox(color: FnColors.base);
    }
    // A video export (#617) paints the film as it is, never Reduce
    // Motion's stills.
    final images = _images;
    offerFrames(
      () => FilmFrameSource(
        template: 'field_notes',
        length: _timeline.total,
        track: const FilmTrack(FnTrack.asset),
        ready: () async => images?.ready(cap: FilmFrameSource.photoWait),
        paint: (canvas, t) => painter.paint(canvas, t, reduce: false),
      ),
    );
    return ColoredBox(
      color: Colors.black,
      child: FittedBox(
        child: SizedBox(
          width: FnFrame.width,
          height: FnFrame.height,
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

  final FnFilmPainter film;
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
