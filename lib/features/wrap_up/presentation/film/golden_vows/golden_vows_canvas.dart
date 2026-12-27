import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../export/film_frame_source.dart';
import '../film_cover_image.dart';
import '../film_music.dart';
import '../film_loop.dart';
import '../sky_story/guarded_painter.dart';
import '../sky_story/sky_photo_images.dart';
import 'golden_vows_album.dart';
import 'golden_vows_album_painter.dart';
import 'golden_vows_ambient.dart';
import 'golden_vows_ambient_painter.dart';
import 'golden_vows_ending.dart';
import 'golden_vows_ending_painter.dart';
import 'golden_vows_heart.dart';
import 'golden_vows_heart_painter.dart';
import 'golden_vows_intro_painter.dart';
import 'golden_vows_story.dart';
import 'golden_vows_texts.dart';
import 'golden_vows_timeline.dart';
import 'gv_photo_sizes.dart';
import '../preview/film_preview_cut.dart';
import '../preview/film_preview_gate.dart';

/// The Golden Vows film (#346): one 1080×1920 composition on one looping
/// clock, like `SkyStoryCanvas`, painted in the spec's layer order:
/// background and light leaks; the invitation and packing card; the
/// album; the heart; the Storyni ending; the gold frame, flare and petals
/// on top. Its fixed words follow the surrounding locale.
class GoldenVowsCanvas extends StatefulWidget {
  const GoldenVowsCanvas({
    required this.story,
    this.photo = _noPhoto,
    this.music,
    this.muted = false,
    this.onFailure,
    this.preview,
    super.key,
  });

  final GoldenVowsStory story;

  /// Where each photo id's image comes from: signed URLs for a real
  /// memory, generated placeholders in tests. Null → an empty mat.
  final ImageProvider? Function(String photoId) photo;

  static ImageProvider? _noPhoto(String _) => null;

  /// Makes the player for the film's music
  /// ([JustAudioFilmMusicPlayer.goldenVows]), or null for a silent film
  /// (tests, goldens). It plays from the top with the film and fades out
  /// as the film ends.
  final FilmMusicPlayer Function()? music;

  /// Silences the music without stopping its clock.
  final bool muted;

  /// An album photo as the film decodes it: just covering the largest
  /// frame [story]'s album draws it in, on this screen or in a saved video
  /// (#639). Null for a photo the album doesn't show.
  static ImageProvider? albumImage(
    ImageProvider photo,
    String id,
    GoldenVowsStory story,
  ) {
    final box = GvPhotoSizes.album(story)[id];
    return box == null
        ? null
        : FilmCoverImage.box(photo, box * GvPhotoSizes.pixelScale());
  }

  /// A heart photo as the film decodes it: just covering its tile, 46–107
  /// units (200 down to 44 photos) (#639).
  static ImageProvider heartImage(ImageProvider photo, int photoCount) =>
      FilmCoverImage.box(
        photo,
        GvPhotoSizes.heart(photoCount) * GvPhotoSizes.pixelScale(),
      );

  /// The film doesn't start until every photo has loaded or failed (no
  /// frame is drawn with a photo still missing), or this long has passed.
  static const photoWait = Duration(seconds: 5);

  /// Called once, after the frame, if laying out the words or painting
  /// throws: the film stops and goes blank, and the caller can play
  /// something else.
  final void Function(Object error, StackTrace stack)? onFailure;

  /// A locked memory's preview (#600): stops the film at the end of
  /// chapter 1 until it's unlocked. Null plays the whole film.
  final FilmPreviewGate? preview;

  @override
  State<GoldenVowsCanvas> createState() => _GoldenVowsCanvasState();
}

/// What the playing film lasts on its own clock (#458's length test).
abstract interface class GoldenVowsPlayback {
  Duration get playLength;
}

class _GoldenVowsCanvasState extends State<GoldenVowsCanvas>
    with SingleTickerProviderStateMixin, FilmFrameOffer
    implements GoldenVowsPlayback {
  @override
  Duration get playLength => _controller.duration ?? Duration.zero;

  late final AnimationController _controller = AnimationController(
    vsync: this,
  );
  late final _clock = _FilmClock(_controller);
  late final FilmLoopWatcher _loops;
  late GoldenVowsTimeline _timeline;
  late GoldenVowsAmbient _ambient;
  late GoldenVowsAlbum _album;
  late GoldenVowsHeart _heart;
  late GoldenVowsEnding _ending;
  SkyPhotoImages? _images;

  /// The heart's photos, decoded small (see [GoldenVowsCanvas.heartImage]).
  SkyPhotoImages? _heartImages;
  GoldenVowsTexts? _texts;
  Locale? _textsLocale;
  bool _failed = false;
  FilmMusic? _music;
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: () => _music?.pause(),
  );

  @override
  void initState() {
    super.initState();
    _clock.addListener(_syncMusic);
    _loops = FilmLoopWatcher(_controller, _announceLoop);
    _lifecycle;
    _start();
  }

  /// Tells the page a pass of the film ended (#479).
  void _announceLoop() {
    if (mounted) const FilmLoopNotification().dispatch(context);
  }

  void _syncMusic() =>
      _music?.sync(_clock.value, running: _controller.isAnimating);

  void _start() {
    withdrawFrames();
    _timeline = GoldenVowsTimeline.forStory(widget.story);
    _ambient = GoldenVowsAmbient(_timeline);
    _album = GoldenVowsAlbum(_timeline);
    _ending = GoldenVowsEnding(_ambient);
    _heart = GoldenVowsHeart(
      start: _timeline.heartStart,
      photoCount: widget.story.heartPhotos.length,
    );
    _clock.total = _timeline.total;
    _controller
      ..stop()
      ..duration = Duration(milliseconds: (_timeline.total * 1000).round())
      ..value = 0;
    _images?.dispose();
    _heartImages?.dispose();
    unawaited(_music?.dispose());
    final player = widget.music?.call();
    _music = player == null
        ? null
        : (FilmMusic(player, filmLength: _timeline.total)
            ..muted = widget.muted);
    widget.preview?.attach(
      controller: _controller,
      total: _timeline.total,
      stopAt: FilmPreviewCut.goldenVows(_timeline, widget.story),
      music: _music,
    );
    final scale = GvPhotoSizes.pixelScale();
    final boxes = GvPhotoSizes.album(widget.story);
    final images = _images = SkyPhotoImages((id) {
      final photo = widget.photo(id);
      final box = boxes[id];
      if (photo == null || box == null) return null;
      return FilmCoverImage.box(photo, box * scale);
    })..load(widget.story.albumPhotoIds);
    final heart = GvPhotoSizes.heart(widget.story.heartPhotos.length) * scale;
    final heartImages = _heartImages = SkyPhotoImages((id) {
      final photo = widget.photo(id);
      return photo == null ? null : FilmCoverImage.box(photo, heart);
    })..load(widget.story.heartPhotos);
    unawaited(_playWhenReady(images, heartImages));
  }

  /// Starts the clock once every photo has loaded or failed, or after
  /// [GoldenVowsCanvas.photoWait].
  Future<void> _playWhenReady(
    SkyPhotoImages images,
    SkyPhotoImages heartImages,
  ) async {
    await Future.wait([
      images.ready,
      heartImages.ready,
    ]).then<void>((_) {}).timeout(GoldenVowsCanvas.photoWait, onTimeout: () {});
    if (!mounted || _failed || _images != images) return;
    unawaited(_controller.repeat());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Another screen covers the film: its clock stops ticking, so the
    // music has to be stopped here. It picks up again with the clock.
    if (!TickerMode.valuesOf(context).enabled) _music?.pause();
    _layoutTexts();
  }

  @override
  void didUpdateWidget(GoldenVowsCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _music?.muted = widget.muted;
    if (oldWidget.story == widget.story) return;
    _start();
    _textsLocale = null;
    _layoutTexts();
  }

  void _layoutTexts() {
    if (_failed) return;
    final locale = Localizations.maybeLocaleOf(context);
    if (_texts != null && locale == _textsLocale) return;
    try {
      final texts = GoldenVowsTexts(widget.story, context.l10n);
      withdrawFrames();
      _texts?.dispose();
      _texts = texts;
      _textsLocale = locale;
    } catch (error, stack) {
      _fail(error, stack);
    }
  }

  void _fail(Object error, StackTrace stack) {
    if (_failed) return;
    _failed = true;
    withdrawFrames();
    debugPrint('Golden Vows failed; the film stops: $error\n$stack');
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
    _texts?.dispose();
    _images?.dispose();
    _heartImages?.dispose();
    _lifecycle.dispose();
    _clock.removeListener(_syncMusic);
    unawaited(_music?.dispose());
    _loops.dispose();
    _clock.dispose();
    widget.preview?.detach(_controller);
    _controller.dispose();
    super.dispose();
  }

  /// The film's layers on [clock], bottom to top.
  List<CustomPainter> _layers(
    ValueListenable<double> clock,
    GoldenVowsTexts texts,
    SkyPhotoImages images,
    SkyPhotoImages heartImages,
  ) => [
    GoldenVowsBackPainter(ambient: _ambient, time: clock),
    GoldenVowsIntroPainter(timeline: _timeline, texts: texts, time: clock),
    GoldenVowsAlbumPainter(
      album: _album,
      story: widget.story,
      texts: texts.album,
      images: images,
      time: clock,
    ),
    GoldenVowsHeartPainter(
      heart: _heart,
      photoIds: widget.story.heartPhotos,
      images: heartImages,
      texts: texts.album,
      time: clock,
    ),
    GoldenVowsEndingPainter(ending: _ending, texts: texts.ending, time: clock),
    GoldenVowsFrontPainter(ambient: _ambient, time: clock),
  ];

  @override
  Widget build(BuildContext context) {
    final texts = _texts;
    final images = _images;
    final heartImages = _heartImages;
    if (_failed || texts == null || images == null || heartImages == null) {
      return const ColoredBox(color: Colors.black);
    }
    offerFrames(() {
      // A video export (#617): the same layers on their own clock, once
      // every photo is in.
      final clock = ValueNotifier<double>(0);
      final layers = _Layers(_layers(clock, texts, images, heartImages));
      return FilmFrameSource(
        template: 'golden_vows',
        length: _timeline.total,
        track: const FilmTrack(JustAudioFilmMusicPlayer.goldenVowsAsset),
        ready: () => Future.wait([images.ready, heartImages.ready]),
        paint: (canvas, t) {
          clock.value = t;
          layers.paint(canvas, FilmFrameSource.size);
        },
      );
    });
    return ColoredBox(
      color: Colors.black,
      child: FittedBox(
        child: SizedBox(
          width: GoldenVowsAmbient.width,
          height: GoldenVowsAmbient.height,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: GuardedPainter(
                _Layers(_layers(_clock, texts, images, heartImages)),
                repaint: Listenable.merge([_clock, images, heartImages]),
                onError: _fail,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The film's layers, painted bottom to top.
class _Layers extends CustomPainter {
  _Layers(this.layers);

  final List<CustomPainter> layers;

  @override
  void paint(Canvas canvas, Size size) {
    for (final layer in layers) {
      layer.paint(canvas, size);
    }
  }

  @override
  bool shouldRepaint(_Layers oldDelegate) =>
      layers.length != oldDelegate.layers.length ||
      [
        for (var i = 0; i < layers.length; i++)
          layers[i].shouldRepaint(oldDelegate.layers[i]),
      ].any((repaint) => repaint);
}

/// The controller's 0–1 value as film seconds.
class _FilmClock extends ValueNotifier<double> {
  _FilmClock(this._controller) : super(0) {
    _controller.addListener(_tick);
  }

  final AnimationController _controller;

  /// The film's length, s.
  double total = 0;

  void _tick() => value = _controller.value * total;

  @override
  void dispose() {
    _controller.removeListener(_tick);
    super.dispose();
  }
}
