// Sky Story's hero photos through the export path, on a phone (#637).
//
// Draws two phone-sized test photos full of fine detail (a 2048 × 2730
// portrait and a 4032 × 2268 16:9 shot) as the heroes of the reference
// film's first two pages, and saves their frames as PNGs in the app's tmp
// folder: at the hero's entry pop and at rest, at the export's 1080 px
// width and at a 1320 px screen's. Build it on two branches to compare a
// decode before and after:
//
//   flutter build ios --release -t tool/sky_decode_check/main.dart
//
// then copy `tmp/sky_*.png` off the phone with `xcrun devicectl`.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_frame_source.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_page_beats.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_fixture.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_timeline.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final portrait = await _testPhoto(2048, 2730);
  final wide = await _testPhoto(4032, 2268);
  runApp(_Check(portrait: portrait, wide: wide));
}

/// A photo-sized image of 1-px lines, checks and small text: detail that
/// blurs visibly when a photo is drawn larger than it was decoded.
Future<Uint8List> _testPhoto(int w, int h) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..color = const Color(0xFFF4EBDD),
    );
  final line = Paint()
    ..color = const Color(0xFF1B2A44)
    ..strokeWidth = 1;
  for (var x = 0.5; x < w; x += 4) {
    canvas.drawLine(Offset(x, 0), Offset(x, h / 3), line);
  }
  for (var y = h / 3 + 0.5; y < 2 * h / 3; y += 4) {
    canvas.drawLine(Offset(0, y), Offset(w.toDouble(), y), line);
  }
  const style = TextStyle(
    color: Color(0xFF7A1F2B),
    fontSize: 22,
    height: 1,
  );
  for (var y = 2 * h / 3; y < h; y += 26) {
    final text = TextPainter(
      text: TextSpan(text: 'Storyni sharp text 0123456789 ' * 20, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, Offset(0, y));
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(w, h);
  picture.dispose();
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

class _Check extends StatefulWidget {
  const _Check({required this.portrait, required this.wide});

  final Uint8List portrait;
  final Uint8List wide;

  @override
  State<_Check> createState() => _CheckState();
}

class _CheckState extends State<_Check> {
  final _tap = FilmFrameTap();
  final _story = SkyStoryFixtures.lisbon;
  String _status = 'drawing…';

  /// The heroes of pages 1 and 2 are the test photos; the rest are the
  /// bundled covers. A photo goes in as the app gives it to the film.
  ImageProvider? _photo(String id) {
    final bytes = id == _story.pages[0].hero.id
        ? widget.portrait
        : id == _story.pages[1].hero.id
        ? widget.wide
        : null;
    if (bytes == null) return SkyStoryFixtures.photo(id);
    final stored = MemoryImage(bytes);
    return _decode == 'fit1200'
        ? ResizeImage(
            stored,
            width: 1200,
            height: 1200,
            policy: ResizeImagePolicy.fit,
          )
        : stored;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  Future<void> _run() async {
    await Future<void>.delayed(const Duration(seconds: 4));
    final source = _tap.current;
    if (source == null) {
      setState(() => _status = 'no frames');
      return;
    }
    await source.ready();
    final beats = SkyPageBeats.all(SkyStoryTimeline.forStory(_story));
    final dir = Directory.systemTemp.path;
    for (final page in [0, 1]) {
      final b = beats[page];
      for (final (name, t) in [
        ('pop', b.heroAt + 0.02),
        ('rest', b.exitStart - 0.05),
      ]) {
        for (final width in [1080, 1320]) {
          final scale = width / FilmFrameSource.size.width;
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder)..scale(scale);
          source.paintFrame(canvas, t);
          final image = await recorder.endRecording().toImage(
            width,
            (FilmFrameSource.size.height * scale).round(),
          );
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          File(
            '$dir/sky_${page}_${name}_$width.png',
          ).writeAsBytesSync(png!.buffer.asUint8List());
        }
      }
    }
    File('$dir/sky_done.txt').writeAsStringSync('done');
    setState(() => _status = 'done');
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Stack(
      children: [
        FilmExportScope(
          tap: _tap,
          child: SkyStoryCanvas(story: _story, photo: _photo),
        ),
        Center(child: Text(_status)),
      ],
    ),
  );
}

/// `fit1200`: the photo fitted to 1200 px first, as the app gave Sky
/// Story its photos before #637 (`WrapUpFilmPhoto.providerFor`).
const _decode = String.fromEnvironment('DECODE');
