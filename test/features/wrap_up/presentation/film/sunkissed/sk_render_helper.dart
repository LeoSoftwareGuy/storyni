import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_layers.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_print.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scenes.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

/// The real bundled plates, cut-outs and sprites, and generated photos, for
/// drawing Sunkissed scenes in tests. Call [load] inside `runAsync`.
class SkTestImages implements SkImageSource {
  final _plates = <SkPlate, ui.Image>{};
  final _cutouts = <SkCutout, ui.Image>{};
  final _sprites = <SkSprite, ui.Image>{};
  final _photos = <String, ui.Image>{};

  static Future<ui.Image> _decode(String path) async {
    final bytes = await File(path).readAsBytes();
    final codec = await ui.instantiateImageCodec(Uint8List.fromList(bytes));
    return (await codec.getNextFrame()).image;
  }

  Future<void> load(Iterable<SkPhoto> photos) async {
    for (final p in SkPlate.values) {
      _plates[p] = await _decode(p.asset);
    }
    for (final c in SkCutout.values) {
      _cutouts[c] = await _decode(c.asset);
    }
    for (final s in SkSprite.values) {
      _sprites[s] = await _decode(s.asset);
    }
    for (final p in photos) {
      _photos[p.id] = await _photo(p);
    }
  }

  /// A photo-like image of [p]'s shape: a sky gradient, a sun and a ridge.
  static Future<ui.Image> _photo(SkPhoto p) async {
    final (w, h) = switch (p.orientation) {
      SkOrientation.portrait => (270, 360),
      SkOrientation.landscape => (360, 270),
      SkOrientation.square => (320, 320),
    };
    final seed = p.id.hashCode & 0xFF;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawRect(
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset.zero,
          ui.Offset(0, h.toDouble()),
          [
            ui.Color.fromARGB(255, 120 + seed % 80, 190, 235),
            const ui.Color(0xFFFBE3C4),
          ],
        ),
    );
    c.drawCircle(
      ui.Offset(w * 0.7, h * 0.3),
      w * 0.08,
      ui.Paint()..color = const ui.Color(0xFFFFF4D6),
    );
    c.drawRect(
      ui.Rect.fromLTWH(0, h * 0.7, w.toDouble(), h * 0.3),
      ui.Paint()..color = ui.Color.fromARGB(255, 60 + seed % 60, 140, 110),
    );
    final pic = rec.endRecording();
    final image = await pic.toImage(w, h);
    pic.dispose();
    return image;
  }

  @override
  ui.Image? photo(String id) => _photos[id];

  @override
  ui.Image? plate(SkPlate plate) => _plates[plate];

  @override
  ui.Image? cutout(SkCutout cutout) => _cutouts[cutout];

  @override
  ui.Image? sprite(SkSprite sprite) => _sprites[sprite];

  void dispose() {
    for (final i in [
      ..._plates.values,
      ..._cutouts.values,
      ..._sprites.values,
      ..._photos.values,
    ]) {
      i.dispose();
    }
  }
}

const skTestTrip = SkTrip(title: 'Tuscany', dates: '12 – 24 JUL 2026');

/// [n] test photos with the given orientations in turn.
List<SkPhoto> skTestPhotos(int n, {int from = 0}) => [
  for (var i = 0; i < n; i++)
    SkPhoto(
      id: 'p${from + i}',
      orientation: SkOrientation.values[(from + i) % 3],
      caption: [
        'Siena',
        'Pienza',
        'Lucca',
        'Cortona',
        'Florence',
        'Elba',
      ][(from + i) % 6],
      hour: 9.0 + 2 * i,
    ),
];

/// Scene [spec] at local time [u], with the film-wide vignette and grain,
/// scaled to [width] px wide.
ui.Image skFrame(
  SkImageSource images,
  SkSceneSpec spec,
  double u, {
  double width = 135,
  String? hide,
}) {
  final k = width / SkFrame.width;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)..scale(k);
  canvas.clipRect(SkFrame.rect);
  final t = spec.start + u;
  SkScenes.of(spec.type)!.draw(
    SkSceneContext(
      canvas: canvas,
      spec: spec,
      u: u,
      t: t,
      images: images,
      trip: skTestTrip,
      hide: hide,
    ),
  );
  SkLayers.vignette(canvas);
  SkLayers.grain(canvas, images, t);
  final pic = rec.endRecording();
  final image = pic.toImageSync(width.round(), (SkFrame.height * k).round());
  pic.dispose();
  return image;
}

/// Loads Sunkissed's bundled Caveat (FNHand / FNHandBold), so text in tests
/// measures as on a phone. Call in `setUpAll`.
Future<void> loadSkFonts() async {
  for (final (family, asset) in [
    ('FNHand', 'assets/fonts/FieldHand-Caveat-500.ttf'),
    ('FNHandBold', 'assets/fonts/FieldHand-Caveat-700.ttf'),
  ]) {
    final bytes = File(asset).readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
}
