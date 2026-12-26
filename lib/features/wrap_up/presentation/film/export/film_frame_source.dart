import 'package:flutter/widgets.dart';

import '../debug/film_memory_probe.dart';

/// A film as a video export sees it (#617): its length and a way to paint
/// any frame at film time `t` onto a 1080 × 1920 canvas, with no widget
/// tree and no vsync. Every template is a pure function of film time, so an
/// MP4 paints `t = frame / fps`.
///
/// Painted with the same images and words as the film on screen; the film
/// stays mounted (covered by the export's screen) while it exports.
class FilmFrameSource {
  FilmFrameSource({
    required this.template,
    required this.length,
    required this.paint,
    this.design = size,
    this.track,
    Future<void> Function()? ready,
    Future<void> Function(double t)? prepare,
  }) : ready = ready ?? _now,
       prepare = prepare ?? _nowAt;

  static Future<void> _now() async {}
  static Future<void> _nowAt(double t) async {}

  /// The export's frame, in pixels.
  static const Size size = Size(1080, 1920);

  /// The film's own drawing units: 1080 × 1920 for most films, 540 × 960
  /// for Sunkissed (its prototype's). The film on screen is scaled to fit
  /// the phone; an export scales [design] to [size], so every film fills
  /// the whole video whatever its units (#617: Sunkissed filled a quarter).
  final Size design;

  /// Which film this is, for the report (`first_snow`, `sunkissed`…).
  final String template;

  /// The film's length, s.
  final double length;

  /// How long an export waits for the film's photos (#617). A film on
  /// screen starts after a few seconds without the late ones; a saved video
  /// waits for every photo that is coming.
  static const photoWait = Duration(minutes: 5);

  /// Paints the frame at film time `t` (s), in [design] units.
  final void Function(Canvas canvas, double t) paint;

  /// Paints the frame at `t` filling a [size] canvas.
  void paintFrame(Canvas canvas, double t) {
    canvas
      ..save()
      ..scale(size.width / design.width, size.height / design.height);
    paint(canvas, t);
    canvas.restore();
  }

  /// Completes once every photo the film paints has loaded or failed. A
  /// film that streams its photos in while it plays (Sky Story) offers its
  /// frames before then; an export waits for this first.
  final Future<void> Function() ready;

  /// Completes once what the frame at film time `t` paints is decoded. A
  /// film that keeps only the scenes around the playing one (Sunkissed,
  /// #634) loads the next ones here; an export awaits it before each frame
  /// and never paints a placeholder for an image still on its way. Fast
  /// while `t` stays in the same scene.
  final Future<void> Function(double t) prepare;

  /// The film's music, or null for a silent film.
  final FilmTrack? track;
}

/// A film's music as an export mixes it (#617): the bundled track from
/// film time 0, [speed] times as fast (film time t is track time
/// t · speed, as `FilmMusic`), with the player's fades.
class FilmTrack {
  const FilmTrack(this.asset, {this.speed = 1});

  /// The bundled track, e.g. `assets/audio/sky_story_upbeat.m4a`.
  final String asset;
  final double speed;
}

/// Where the playing film offers its frames (#617). The film offers them
/// once it is ready to paint, and withdraws them when it restarts or goes.
class FilmFrameTap {
  FilmFrameSource? _current;

  /// The film's frames, or null while it isn't ready.
  FilmFrameSource? get current => _current;

  void offer(FilmFrameSource source) {
    // Plan inspector builds: which film the memory log is measuring (#634).
    if (!identical(_current, source)) {
      FilmMemoryProbe.mark('playing ${source.template}');
    }
    _current = source;
  }

  void withdraw(FilmFrameSource source) {
    if (identical(_current, source)) _current = null;
  }
}

/// Puts a [FilmFrameTap] above the film, for an export to read from.
class FilmExportScope extends InheritedWidget {
  const FilmExportScope({required this.tap, required super.child, super.key});

  final FilmFrameTap tap;

  static FilmFrameTap? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<FilmExportScope>()?.tap;

  @override
  bool updateShouldNotify(FilmExportScope oldWidget) => tap != oldWidget.tap;
}

/// A film canvas's side of [FilmFrameTap]: [offerFrames] from `build` once
/// it can paint, [withdrawFrames] whenever what it paints changes, and in
/// `dispose`.
mixin FilmFrameOffer<T extends StatefulWidget> on State<T> {
  FilmFrameTap? _tap;
  FilmFrameSource? _offered;

  /// Offers the film's frames to an export above it, if there is one.
  /// [make] runs once until [withdrawFrames].
  void offerFrames(FilmFrameSource Function() make) {
    final tap = _tap = FilmExportScope.maybeOf(context);
    if (tap == null) return;
    tap.offer(_offered ??= make());
  }

  void withdrawFrames() {
    final offered = _offered;
    if (offered != null) _tap?.withdraw(offered);
    _offered = null;
  }
}
