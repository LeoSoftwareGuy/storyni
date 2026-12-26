import 'dart:async';

import 'package:flutter/material.dart';

import '../film_cover_image.dart';
import '../../../../../core/l10n/context_l10n.dart';
import 'guarded_painter.dart';
import 'sky_mosaic.dart';
import 'sky_polaroid.dart';
import 'sky_outro_painter.dart';
import 'sky_pages_painter.dart';
import 'sky_photo_images.dart';
import 'sky_scene_spec.dart';
import 'sky_story.dart';
import 'sky_story_copy.dart';
import '../export/film_frame_source.dart';
import '../film_music.dart';
import '../film_loop.dart';
import 'sky_story_texts.dart';
import 'sky_story_timeline.dart';
import 'sky_world.dart';
import 'sky_world_painter.dart';
import '../preview/film_preview_cut.dart';
import '../preview/film_preview_gate.dart';

/// The Sky Story film (#345): one 1080×1920 composition on one looping
/// clock, like `WrapUpFilmCanvas`. The world (sky, clouds, embers, stars,
/// far balloons) underneath; the title, the chapter pages and the big
/// balloon over it. Its words follow the surrounding locale.
class SkyStoryCanvas extends StatefulWidget {
  const SkyStoryCanvas({
    required this.story,
    required this.photo,
    this.music,
    this.muted = false,
    this.onFailure,
    this.preview,
    super.key,
  });

  final SkyStory story;

  /// Where each photo's pixels come from, by photo id. Null (or a failed
  /// load) paints a warm placeholder.
  final ImageProvider? Function(String photoId) photo;

  /// Makes the player for the film's music, or null for a silent film
  /// (tests, goldens).
  final FilmMusicPlayer Function()? music;

  /// Silences the music without stopping its clock.
  final bool muted;

  /// Called once, after the frame, if laying out the words or painting
  /// the film throws (#345): the film stops and goes black, and the caller
  /// can play something else instead.
  final void Function(Object error, StackTrace stack)? onFailure;

  /// A locked memory's preview (#600): stops the film at the end of
  /// chapter 1 until it's unlocked. Null plays the whole film.
  final FilmPreviewGate? preview;

  @override
  State<SkyStoryCanvas> createState() => _SkyStoryCanvasState();
}

class _SkyStoryCanvasState extends State<SkyStoryCanvas>
    with SingleTickerProviderStateMixin, FilmFrameOffer {
  late final AnimationController _controller = AnimationController(
    vsync: this,
  );
  late final _FilmClock _clock = _FilmClock(_controller);
  late final FilmLoopWatcher _loops;
  late SkyWorld _world;
  late SkyPhotoImages _images;
  late SkyOutroLayer _outro;
  FilmMusic? _music;
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: () => _music?.pause(),
  );
  SkyStoryCopy? _copy;
  SkyStoryTexts? _texts;
  bool _failed = false;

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

  /// (Re)starts the film for the widget's story, from the top.
  void _start() {
    withdrawFrames();
    final timeline = SkyStoryTimeline.forStory(widget.story);
    _world = SkyWorld(timeline);
    _clock.total = timeline.total;
    _controller
      ..duration = Duration(milliseconds: (timeline.total * 1000).round())
      ..value = 0
      ..repeat();
    _scale = FilmCoverImage.pixelScale(
      designWidth: SkyWorld.width,
      designHeight: SkyWorld.height,
    );
    _images = SkyPhotoImages(_pagePhoto)..load(widget.story.photoIds);
    final player = widget.music?.call();
    _music = player == null
        ? null
        : (FilmMusic(player, filmLength: timeline.total)..muted = widget.muted);
    widget.preview?.attach(
      controller: _controller,
      total: timeline.total,
      stopAt: FilmPreviewCut.sky(timeline),
      music: _music,
    );
    final mosaicIds = widget.story.mosaicPhotoIds
        .take(SkyStory.maxMosaicPhotos)
        .toList();
    _outro = SkyOutroLayer(
      mosaic: SkyMosaic(
        gatherStart: timeline.first<SkyGatherSpec>()!.start,
        photoCount: mosaicIds.length,
      ),
      photoIds: mosaicIds,
      tiles: SkyPhotoImages(_tilePhoto, group: 'tiles')..load(mosaicIds),
      icon: SkyPhotoImages((_) => const AssetImage(SkyOutroLayer.iconAsset))
        ..load(const [SkyOutroLayer.iconId]),
    );
  }

  /// Design units to pixels at most: the screen's or the export's.
  double _scale = 1;

  /// A page photo, decoded to cover the largest it's drawn (#637).
  ImageProvider? _pagePhoto(String id) =>
      SkyPhotoSizes.page(widget.photo(id), _scale);

  /// A mosaic tile's photo, decoded to cover its tile (#637).
  ImageProvider? _tilePhoto(String id) =>
      SkyPhotoSizes.tile(widget.photo(id), _scale);

  /// The film for a video export (#617): the same layers on their own
  /// clock, once every photo is in.
  FilmFrameSource _exportFrames(SkyStoryTexts texts) {
    final clock = ValueNotifier<double>(0);
    final world = SkyWorldPainter(world: _world, time: clock);
    final pages = SkyPagesPainter(
      world: _world,
      story: widget.story,
      texts: texts,
      images: _images,
      outro: _outro,
      time: clock,
    );
    final images = _images;
    final outro = _outro;
    return FilmFrameSource(
      template: 'sky_story',
      length: _clock.total,
      track: const FilmTrack(JustAudioFilmMusicPlayer.skyStoryAsset),
      ready: () => Future.wait([
        images.ready,
        outro.tiles.ready,
        outro.icon.ready,
      ]),
      paint: (canvas, t) {
        clock.value = t;
        world.paint(canvas, FilmFrameSource.size);
        pages.paint(canvas, FilmFrameSource.size);
      },
    );
  }

  void _disposeOutro() {
    _outro
      ..dispose()
      ..tiles.dispose()
      ..icon.dispose();
  }

  @override
  void didUpdateWidget(SkyStoryCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _music?.muted = widget.muted;
    if (oldWidget.story == widget.story && oldWidget.photo == widget.photo) {
      return;
    }
    _images.dispose();
    _disposeOutro();
    unawaited(_music?.dispose());
    _start();
    _resolveCopy();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Another screen covers the film: its clock stops ticking, so the
    // music has to be stopped here. It picks up again with the clock.
    if (!TickerMode.valuesOf(context).enabled) _music?.pause();
    _resolveCopy();
  }

  void _resolveCopy() {
    if (_failed) return;
    try {
      final copy = SkyStoryCopy.resolve(
        widget.story,
        context.l10n,
        Localizations.localeOf(context).toLanguageTag(),
      );
      if (copy == _copy) return;
      withdrawFrames();
      _copy = copy;
      _texts?.dispose();
      _texts = SkyStoryTexts(copy);
    } catch (error, stack) {
      _fail(error, stack);
    }
  }

  /// Stops the film for good after its first failure and tells the caller,
  /// once, after the frame (this can run mid-paint).
  void _fail(Object error, StackTrace stack) {
    if (_failed) return;
    _failed = true;
    withdrawFrames();
    debugPrint('Sky Story failed; the film stops: $error\n$stack');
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
    _images.dispose();
    _disposeOutro();
    _lifecycle.dispose();
    _clock.removeListener(_syncMusic);
    unawaited(_music?.dispose());
    _loops.dispose();
    _clock.dispose();
    widget.preview?.detach(_controller);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final texts = _texts;
    if (_failed || texts == null) {
      return const ColoredBox(color: Colors.black);
    }
    offerFrames(() => _exportFrames(texts));
    return ColoredBox(
      color: Colors.black,
      child: FittedBox(
        child: SizedBox(
          width: SkyWorld.width,
          height: SkyWorld.height,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: GuardedPainter(
                SkyWorldPainter(world: _world, time: _clock),
                repaint: _clock,
                onError: _fail,
              ),
              foregroundPainter: GuardedPainter(
                SkyPagesPainter(
                  world: _world,
                  story: widget.story,
                  texts: texts,
                  images: _images,
                  outro: _outro,
                  time: _clock,
                ),
                repaint: Listenable.merge([
                  _clock,
                  _images,
                  _outro.tiles,
                  _outro.icon,
                ]),
                onError: _fail,
              ),
            ),
          ),
        ),
      ),
    );
  }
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

/// The sizes Sky Story's photos decode at (#637): each covers the largest
/// box it's drawn in, at [scale] pixels a design unit.
abstract final class SkyPhotoSizes {
  /// The most a page photo is scaled: the hero's entry pop (×1.12, the
  /// taped page and the deal) and its Ken Burns (×1.04), taken together
  /// though they never peak at once. The fly-out lands at ×1.07.
  static const pageScale = 1.12 * 1.04;

  /// A page photo: the hero's photo window, the largest (small polaroids
  /// are 380 px, the same photos).
  static Size get pageBox => SkyPolaroidFrame.hero.photo.size * pageScale;

  /// A mosaic tile, never scaled past 1.
  static const tileBox = Size(SkyMosaic.tileSize, SkyMosaic.tileSize);

  static ImageProvider? page(ImageProvider? photo, double scale) =>
      _cover(photo, pageBox * scale);

  static ImageProvider? tile(ImageProvider? photo, double scale) =>
      _cover(photo, tileBox * scale);

  static ImageProvider? _cover(ImageProvider? photo, Size box) => photo == null
      ? null
      : FilmCoverImage(
          photo,
          width: box.width.ceil(),
          height: box.height.ceil(),
        );
}
