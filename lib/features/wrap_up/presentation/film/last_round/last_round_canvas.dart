import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../film_music.dart';
import '../neon_night/neon_grain.dart';
import '../sky_story/guarded_painter.dart';
import 'last_round_story.dart';
import 'last_round_timeline.dart';
import 'lr_ambient.dart';
import 'lr_background.dart';
import 'lr_beat.dart';
import 'lr_frame.dart';
import 'lr_photo_images.dart';
import 'lr_text.dart';
import 'lr_textures.dart';
import 'lr_tokens.dart';
import 'lr_variety.dart';
import 'lr_words.dart';

/// The Last Round film (#476): one 1080 × 1920 composition on one looping
/// clock, every frame a pure function of film time ([LrFrame]). No frame
/// is drawn before the bar photo, the grain and the photos are ready.
/// Its fixed words follow the surrounding locale.
class LastRoundCanvas extends StatefulWidget {
  const LastRoundCanvas({
    required this.story,
    required this.photo,
    this.reduced = false,
    this.beat = const LrBeat(),
    this.music,
    this.muted = false,
    this.onFailure,
    super.key,
  });

  final LastRoundStory story;

  /// Each photo's full-size image; the film decodes it at the sizes it
  /// needs. Null → a warm empty print.
  final ImageProvider? Function(String id) photo;

  /// The calm version: no hand-held drift, no camera flashes, softer
  /// sparkle and smoke, the sign fades on instead of buzzing. Follows
  /// Reduce flashing and the phone's reduce motion.
  final bool reduced;

  /// The film's clock: `LastRoundTrack.beat` with music.
  final LrBeat beat;

  /// Makes the player for the film's music, or null for a silent film.
  final FilmMusicPlayer Function()? music;

  final bool muted;

  /// Called once, after the frame, if painting throws.
  final void Function(Object error, StackTrace stack)? onFailure;

  /// The film as it plays [story]: never 3 scenes of a kind in a row
  /// ([LrVariety]), laid out on [beat].
  static ({LastRoundStory story, LastRoundTimeline timeline}) filmFor(
    LastRoundStory story, {
    LrBeat beat = const LrBeat(),
  }) {
    final varied = LrVariety.vary(story);
    return (
      story: varied,
      timeline: LastRoundTimeline.forStory(varied, beat: beat),
    );
  }

  @override
  State<LastRoundCanvas> createState() => _LastRoundCanvasState();
}

/// The running film, for tests: how long the player loops it.
abstract interface class LastRoundPlayback {
  Duration get playLength;
}

class _LastRoundCanvasState extends State<LastRoundCanvas>
    with SingleTickerProviderStateMixin
    implements LastRoundPlayback {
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
  late LastRoundStory _story;
  late LastRoundTimeline _timeline;
  final LrText _text = LrText();
  LrWords? _words;
  Locale? _wordsLocale;
  ui.Image? _grain = NeonGrain.cached;
  ui.Image? _background = LrBackground.cached();
  LrPhotoImages? _photos;
  bool _photosReady = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _clock.addListener(_syncMusic);
    _lifecycle;
    _start();
    if (_grain == null) unawaited(_loadGrain());
    if (_background == null || LrChalkMask.cached == null) {
      unawaited(_loadBackground());
    }
  }

  Future<void> _loadGrain() async {
    try {
      final grain = await NeonGrain.load();
      if (!mounted) return;
      setState(() => _grain = grain);
      _play();
    } catch (error, stack) {
      _fail(error, stack);
    }
  }

  Future<void> _loadBackground() async {
    try {
      final bg = await LrBackground.load();
      await LrChalkMask.load();
      if (!mounted) return;
      setState(() => _background = bg);
      _play();
    } catch (error, stack) {
      _fail(error, stack);
    }
  }

  void _loadPhotos() {
    _photos?.dispose();
    _photosReady = false;
    final photos = _photos = LrPhotoImages(
      widget.photo,
      story: _story,
      timeline: _timeline,
    );
    unawaited(
      photos.ready().then((_) {
        if (!mounted || _photos != photos) return;
        setState(() => _photosReady = true);
        _play();
      }),
    );
  }

  void _syncMusic() =>
      _music?.sync(_clock.value, running: _controller.isAnimating);

  void _start({bool restartMusic = true}) {
    final film = LastRoundCanvas.filmFor(widget.story, beat: widget.beat);
    _story = film.story;
    _timeline = film.timeline;
    if (restartMusic) {
      unawaited(_music?.dispose());
      final player = widget.music?.call();
      _music = player == null
          ? null
          : (FilmMusic(player, filmLength: _timeline.total)
              ..muted = widget.muted);
    }
    _clock.total = _timeline.total;
    _loadPhotos();
    _controller
      ..stop()
      ..duration = Duration(microseconds: (_timeline.total * 1e6).round())
      ..value = 0;
    _play();
  }

  void _play() {
    if (_grain == null ||
        _background == null ||
        !_photosReady ||
        _failed ||
        !mounted) {
      return;
    }
    unawaited(_controller.repeat());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) _music?.pause();
    _layoutWords();
  }

  @override
  void didUpdateWidget(LastRoundCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _music?.muted = widget.muted;
    final storyChanged =
        oldWidget.story != widget.story ||
        oldWidget.photo != widget.photo ||
        oldWidget.beat.bpm != widget.beat.bpm;
    if (storyChanged) {
      _start();
      _wordsLocale = null;
      _layoutWords();
    } else if (oldWidget.reduced != widget.reduced) {
      // The same film, calmer or not: it keeps playing where it was.
      setState(() {});
    }
  }

  void _layoutWords() {
    if (_failed) return;
    final locale = Localizations.maybeLocaleOf(context);
    if (_words != null && locale == _wordsLocale) return;
    try {
      _words = LrWords(_story, context.l10n);
      _wordsLocale = locale;
      _text.dispose();
    } catch (error, stack) {
      _fail(error, stack);
    }
  }

  void _fail(Object error, StackTrace stack) {
    if (_failed) return;
    _failed = true;
    debugPrint('Last Round failed; the film stops: $error\n$stack');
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
    _text.dispose();
    _photos?.dispose();
    _lifecycle.dispose();
    _clock.removeListener(_syncMusic);
    unawaited(_music?.dispose());
    _clock.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final grain = _grain;
    final words = _words;
    final photos = _photos;
    final background = _background;
    if (_failed ||
        grain == null ||
        words == null ||
        photos == null ||
        background == null ||
        !_photosReady) {
      return const ColoredBox(color: LrColors.base);
    }
    final frame = LrFrame(
      story: _story,
      timeline: _timeline,
      words: words,
      text: _text,
      photos: photos,
      background: background,
      grain: grain,
      reduced: widget.reduced,
    );
    return ColoredBox(
      color: Colors.black,
      child: FittedBox(
        child: SizedBox(
          width: LrAmbient.width,
          height: LrAmbient.height,
          child: ClipRect(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: GuardedPainter(
                  _FramePainter(frame, _clock),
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
  _FramePainter(this.frame, this.time) : super(repaint: time);

  final LrFrame frame;
  final ValueNotifier<double> time;

  @override
  void paint(Canvas canvas, Size size) => frame.paint(canvas, time.value);

  @override
  bool shouldRepaint(_FramePainter old) => old.frame != frame;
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
