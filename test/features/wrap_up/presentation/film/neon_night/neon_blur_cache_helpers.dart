import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// Renders [draw] over the film's black, 1080 × 1920, as RGBA bytes.
Future<Uint8List> renderNeonFrame(void Function(Canvas canvas) draw) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(
      const Rect.fromLTWH(0, 0, 1080, 1920),
      Paint()..color = const Color(0xFF0A0512),
    );
  draw(canvas);
  final picture = recorder.endRecording();
  final image = await picture.toImage(1080, 1920);
  final bytes = await image.toByteData();
  image.dispose();
  picture.dispose();
  return bytes!.buffer.asUint8List();
}

/// [a] against [b]: the mean difference per colour channel, out of 255,
/// and the share of channel values more than 12/255 apart.
/// With [inset], only the frame's pixels at least that far from its edges.
({double mean, double over}) neonFrameDiff(
  Uint8List a,
  Uint8List b, {
  int inset = 0,
}) {
  var sum = 0;
  var over = 0;
  var values = 0;
  for (var i = 0; i < a.length; i++) {
    if (i % 4 == 3) continue;
    final x = (i ~/ 4) % 1080;
    final y = (i ~/ 4) ~/ 1080;
    if (x < inset || x >= 1080 - inset || y < inset || y >= 1920 - inset) {
      continue;
    }
    values++;
    final d = (a[i] - b[i]).abs();
    sum += d;
    if (d > 12) over++;
  }
  return (mean: sum / values, over: over / values);
}
