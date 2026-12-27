import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_frame_source.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_text_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/golden_vows/golden_vows_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_fixture.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_canvas.dart';
import 'package:traviato/l10n/app_localizations.dart';

import 'sunkissed/sk_examples.dart';

/// #639: no film draws a photo bigger than it decoded it, in a saved video
/// or on a 1320 × 2868 phone screen. Each film is mounted on that screen
/// with big camera-shaped photos (solid colours that name them), every
/// frame is painted the way Save video paints it, and each photo's largest
/// magnification is read off [FilmTextCanvas.debugImageDrawn].
///
/// Draws through a perspective (Golden Vows' page turn) are left out: the
/// canvas doesn't track a clip set under one, so they'd count parts clipped
/// off. `gv_photo_sizes_test.dart` checks the turn on its own.

/// The phone: an iPhone 17 Pro Max's screen, which fits a 1080 × 1920
/// film (and Sunkissed's 540 × 960) at 1.22 × the video's scale.
const _screen = Size(1320, 2868);
final _screenFit = [
  _screen.width / 1080,
  _screen.height / 1920,
].reduce((a, b) => a < b ? a : b);

/// Frames painted per film second.
const _fps = 10;

/// The camera shapes the photos take in turn.
const _shapes = [
  (4032, 3024), // 4:3
  (3024, 4032), // 3:4
  (4032, 2268), // 16:9
  (3024, 3024), // square
  (2268, 4032), // 9:16
];

/// Marks a test photo's pixels (blue), its index in red and green.
const _marker = 0x5A;

/// A photo of [width] × [height], every pixel [index]'s colour: an 8-bit
/// BMP, so a 12-megapixel photo costs nothing to make.
class _SolidPhoto extends ImageProvider<_SolidPhoto> {
  _SolidPhoto(this.index, this.width, this.height);

  final int index;
  final int width;
  final int height;

  @override
  Future<_SolidPhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _SolidPhoto key,
    ImageDecoderCallback decode,
  ) => _LateSafeCompleter(_load(decode));

  Future<ImageInfo> _load(ImageDecoderCallback decode) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(_bmp());
    final codec = await decode(buffer);
    final frame = await codec.getNextFrame();
    return ImageInfo(image: frame.image);
  }

  Uint8List _bmp() {
    final row = (width + 3) & ~3;
    const header = 14 + 40 + 4;
    final bytes = Uint8List(header + row * height);
    final d = ByteData.sublistView(bytes)
      ..setUint8(0, 0x42)
      ..setUint8(1, 0x4D)
      ..setUint32(2, bytes.length, Endian.little)
      ..setUint32(10, header, Endian.little)
      ..setUint32(14, 40, Endian.little)
      ..setInt32(18, width, Endian.little)
      ..setInt32(22, height, Endian.little)
      ..setUint16(26, 1, Endian.little)
      ..setUint16(28, 8, Endian.little)
      ..setUint32(46, 1, Endian.little)
      // The one palette entry: B, G, R, 0.
      ..setUint8(54, _marker)
      ..setUint8(55, 0x40 + (index >> 8))
      ..setUint8(56, index & 0xFF);
    assert(d.lengthInBytes == bytes.length);
    return bytes;
  }
}

/// A one-frame completer that drops an image no one waits for any more (a
/// film that gave up on a photo past its cap, on the test's fake clock).
class _LateSafeCompleter extends ImageStreamCompleter {
  _LateSafeCompleter(Future<ImageInfo> image) {
    image.then(
      (info) {
        try {
          setImage(info);
        } on StateError {
          info.dispose();
        }
      },
      onError: (Object e, StackTrace s) => reportError(exception: e, stack: s),
    );
  }
}

/// Hands each photo id a [_SolidPhoto], in [_shapes] turn by turn.
class _Photos {
  final _byId = <String, _SolidPhoto>{};
  final ids = <String>[];

  ImageProvider? call(String id) => _byId.putIfAbsent(id, () {
    final i = ids.length;
    ids.add(id);
    final (w, h) = _shapes[i % _shapes.length];
    return _SolidPhoto(i, w, h);
  });
}

/// Runs the real event loop until [future] completes, pumping frames
/// [step] apart on the film's clock (none while it exports: the film holds
/// still behind Save video's sheet, and a player moving on would take the
/// export's decoded scenes from it).
Future<T> _settle<T>(
  WidgetTester tester,
  Future<T> future, {
  Duration step = const Duration(milliseconds: 20),
}) async {
  var done = false;
  late T value;
  unawaited(
    future.then((v) {
      value = v;
      done = true;
    }),
  );
  for (var i = 0; i < 2000 && !done; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(step);
  }
  expect(done, isTrue, reason: 'never settled');
  return value;
}

/// The photo index [image] shows, or null when it isn't a test photo: its
/// centre and its corner both a test photo's colour. A blurred backdrop
/// (First Snow's, soft by design) fades at its edges and isn't one.
Future<int?> _photoIndex(WidgetTester tester, ui.Image image) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (final (i, at) in [
    Offset(image.width / 2, image.height / 2),
    const Offset(0.5, 0.5),
  ].indexed) {
    canvas.drawImageRect(
      image,
      Rect.fromCenter(center: at, width: 1, height: 1),
      Rect.fromLTWH(i.toDouble(), 0, 1, 1),
      Paint(),
    );
  }
  final picture = recorder.endRecording();
  final pixels = picture.toImageSync(2, 1);
  picture.dispose();
  final data = await tester.runAsync(
    () => pixels.toByteData(format: ui.ImageByteFormat.rawRgba),
  );
  pixels.dispose();
  final rgba = data!.buffer.asUint8List();
  for (var c = 0; c < 4; c++) {
    if (rgba[c] != rgba[4 + c]) return null;
  }
  if (rgba[2] != _marker || rgba[3] != 255 || rgba[1] < 0x40) return null;
  return ((rgba[1] - 0x40) << 8) | rgba[0];
}

/// Each photo's largest magnification on the video, and when.
typedef _Worst = Map<String, ({double mag, double t})>;

Future<_Worst> _measure(
  WidgetTester tester,
  Widget Function(_Photos photos) film,
) async {
  tester.view
    ..physicalSize = _screen
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final photos = _Photos();
  final tap = FilmFrameTap();
  await tester.pumpWidget(
    Localizations(
      locale: const Locale('en'),
      delegates: AppLocalizations.localizationsDelegates,
      child: FilmExportScope(tap: tap, child: film(photos)),
    ),
  );
  for (var i = 0; i < 400 && tap.current == null; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  final source = tap.current;
  expect(source, isNotNull, reason: 'the film never offered its frames');
  await _settle(tester, source!.ready());

  // A clone of each image drawn, for reading it back after the film has
  // let it go (Sunkissed drops photos past its scene window).
  final drawn = <ui.Image, ({ui.Image clone, double mag, double t})>{};
  var t = 0.0;
  FilmTextCanvas.debugImageDrawn = (image, mag, perspective) {
    if (perspective) return;
    final had = drawn[image];
    if (had == null) {
      drawn[image] = (clone: image.clone(), mag: mag, t: t);
    } else if (had.mag < mag) {
      drawn[image] = (clone: had.clone, mag: mag, t: t);
    }
  };
  addTearDown(() => FilmTextCanvas.debugImageDrawn = null);
  final rasters = FilmTextRasters();
  final scale = FilmFrameSource.size.width / source.design.width;
  final frames = (source.length * _fps).floor();
  for (var f = 0; f < frames; f++) {
    t = f / _fps;
    await _settle(tester, source.prepare(t), step: Duration.zero);
    final recorder = ui.PictureRecorder();
    final canvas = FilmTextCanvas(Canvas(recorder), rasters);
    FilmTextCanvas.exporting(rasters, scale, () {
      source.paintFrame(canvas, t);
    });
    recorder.endRecording().dispose();
  }
  FilmTextCanvas.debugImageDrawn = null;

  final worst = <String, ({double mag, double t})>{};
  for (final d in drawn.values) {
    final i = await _photoIndex(tester, d.clone);
    d.clone.dispose();
    if (i == null || i >= photos.ids.length) continue;
    final id = photos.ids[i];
    final had = worst[id];
    if (had == null || had.mag < d.mag) worst[id] = (mag: d.mag, t: d.t);
    if (const bool.fromEnvironment('NEED')) {
      final k = d.mag / scale;
      debugPrint(
        'NEED $id ${d.clone.width}x${d.clone.height} '
        '${(d.clone.width * k).round()}x${(d.clone.height * k).round()} '
        '@${d.t.toStringAsFixed(1)}',
      );
    }
  }
  await tester.pumpWidget(const SizedBox());
  return worst;
}

void _report(String name, _Worst worst) {
  final sorted = worst.entries.toList()
    ..sort((a, b) => b.value.mag.compareTo(a.value.mag));
  final over = sorted.where((e) => e.value.mag * _screenFit > 1.01).length;
  debugPrint(
    '$name: ${worst.length} photos drawn, $over upscaled on the screen; '
    'worst ${[for (final e in sorted.take(6)) '${e.key} ×${(e.value.mag * _screenFit).toStringAsFixed(2)} @${e.value.t.toStringAsFixed(1)}s'].join(', ')}',
  );
}

void main() {
  final films = <String, Widget Function(_Photos)>{
    'golden_vows': (p) =>
        GoldenVowsCanvas(story: GoldenVowsFixtures.wedding, photo: p.call),
    'field_notes': (p) =>
        FieldNotesCanvas(story: FnExamples.roadtrip, photo: p.call),
    'neon_night': (p) =>
        NeonNightCanvas(story: NeonNightFixtures.reference, photo: p.call),
    'first_snow': (p) => FirstSnowCanvas(story: FsExamples.ski, photo: p.call),
    'sunkissed': (p) =>
        SunkissedCanvas(plan: SkExample.named('n30').plan, photo: p.call),
    'sky_story': (p) =>
        SkyStoryCanvas(story: SkyStoryFixtures.lisbon, photo: p.call),
  };
  for (final MapEntry(key: name, value: film) in films.entries) {
    Future<void> check(WidgetTester tester) async {
      final worst = await _measure(tester, film);
      _report(name, worst);
      expect(worst, isNotEmpty);
      for (final MapEntry(key: id, value: d) in worst.entries) {
        expect(
          d.mag * _screenFit,
          lessThanOrEqualTo(1.01),
          reason: '$id at ${d.t.toStringAsFixed(2)} s',
        );
      }
    }

    testWidgets(
      '$name never draws a photo bigger than it decoded it',
      check,
      timeout: const Timeout(Duration(minutes: 10)),
    );
  }
}
