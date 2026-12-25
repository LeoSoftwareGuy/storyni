import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_export_spike.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_frame_source.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_video_encoder.dart';

class _FakeEncoder implements FilmVideoEncoder {
  final frames = <int>[];
  int thermal = 0;
  bool started = false;
  bool finished = false;
  bool cancelled = false;

  @override
  Future<void> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    required int bitrate,
    required double length,
    FilmTrack? track,
  }) async {
    started = true;
    this.track = track;
    this.length = length;
  }

  FilmTrack? track;
  double? length;

  @override
  Future<void> addFrame(ByteData rgba) async {
    frames.add(rgba.lengthInBytes);
    // It gets hotter halfway through.
    if (frames.length == 30) thermal = 2;
  }

  @override
  Future<int> finish() async {
    finished = true;
    return 1000000;
  }

  @override
  Future<void> cancel() async => cancelled = true;

  @override
  Future<FilmDeviceState> deviceState() async => FilmDeviceState(
    thermal: thermal,
    lowPower: false,
    memoryMb: 100.0 + frames.length,
    model: 'iPhone18,2',
  );

  @override
  Future<bool> saveToPhotos(String path) async => true;
}

void main() {
  testWidgets('exports every frame at 1080×1920 and reports it (#617)', (
    tester,
  ) async {
    final painted = <double>[];
    final source = FilmFrameSource(
      template: 'test',
      length: 2,
      track: const FilmTrack('assets/audio/sky_story_upbeat.m4a'),
      paint: (canvas, t) {
        painted.add(t);
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, 100, 100),
          Paint()..color = const Color(0xFFFF0000),
        );
      },
    );
    final encoder = _FakeEncoder();
    final progress = <int>[];

    final result = await tester.runAsync(
      () => FilmExportSpike(
        source,
        bitrate: 8000000,
        encoder: encoder,
      ).run(path: '/tmp/x.mp4', onProgress: (done, _) => progress.add(done)),
    );

    expect(encoder.started, isTrue);
    expect(encoder.finished, isTrue);
    expect(encoder.track?.asset, 'assets/audio/sky_story_upbeat.m4a');
    expect(encoder.length, 2);
    expect(encoder.frames, hasLength(60));
    expect(encoder.frames.toSet(), {1080 * 1920 * 4});
    expect(painted.first, 0);
    expect(painted[30], closeTo(1, 1e-9));
    expect(progress.last, 60);

    expect(result, isNotNull);
    expect(result!.frames, 60);
    expect(result.fileBytes, 1000000);
    expect(result.worst.thermalName, 'serious');
    expect(result.peakMemoryMb, greaterThanOrEqualTo(150));
    expect(result.text, contains('test · 2.0 s · 60 frames @ 30 fps'));
    expect(result.text, contains('worst serious'));
    expect(result.text, contains('Music: sky_story_upbeat.m4a'));
  });

  testWidgets('cancelling stops and deletes the partial file', (
    tester,
  ) async {
    final encoder = _FakeEncoder();
    late FilmExportSpike spike;
    final source = FilmFrameSource(
      template: 'test',
      length: 10,
      paint: (_, t) {
        if (t >= 0.5) spike.cancel();
      },
    );
    spike = FilmExportSpike(source, bitrate: 8000000, encoder: encoder);

    final result = await tester.runAsync(() => spike.run(path: '/tmp/x.mp4'));

    expect(result, isNull);
    expect(encoder.cancelled, isTrue);
    expect(encoder.finished, isFalse);
    expect(encoder.frames.length, lessThan(30));
  });
}
