import 'dart:convert';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_export_spike.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_frame_source.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_video_encoder.dart';

class _FakeEncoder implements FilmVideoEncoder {
  final frames = <int>[];

  /// Each frame's top-left pixel (RGBA), in the order received.
  final corners = <int>[];
  ByteData? first;
  int thermal = 0;
  bool started = false;
  bool finished = false;
  bool cancelled = false;

  /// Frame index at which the encoder reports a stall, if any.
  int? stallAt;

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
    if (frames.length == stallAt) {
      throw const FilmExportStall('video encoder', 'took no frame for 30 s');
    }
    frames.add(rgba.lengthInBytes);
    corners.add(rgba.getUint32(0));
    first ??= rgba;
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

  final shared = <String>[];

  @override
  Future<bool> share(String path) async {
    shared.add(path);
    return true;
  }

  @override
  Future<FilmPhotoAccess> photoAccess({bool request = false}) async =>
      FilmPhotoAccess.granted;

  @override
  Future<void> openSettings() async {}

  @override
  Future<int> freeSpace() async => 1 << 40;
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
        fps: 30,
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

  testWidgets('frames in flight send the same frames, in order (#633)', (
    tester,
  ) async {
    // Each frame paints its own red: frame i is (i, 0, 0).
    final source = FilmFrameSource(
      template: 'test',
      length: 1,
      paint: (canvas, t) => canvas.drawColor(
        Color.fromARGB(255, (t * 30).round(), 0, 0),
        BlendMode.src,
      ),
    );
    Future<List<int>> export(int inFlight) async {
      final encoder = _FakeEncoder();
      final result = await tester.runAsync(
        () => FilmExportSpike(
          source,
          fps: 30,
          encoder: encoder,
          inFlight: inFlight,
        ).run(path: '/tmp/x.mp4'),
      );
      expect(result!.inFlight, inFlight);
      expect(result.text, contains('Frames in flight: $inFlight'));
      return encoder.corners;
    }

    final one = await export(1);
    expect(one, hasLength(30));
    expect([for (final c in one) c >> 24], [for (var i = 0; i < 30; i++) i]);
    expect(await export(3), one);
  });

  test('Save video has one quality: 60 fps at 12 Mbps (#617)', () {
    final spike = FilmExportSpike(
      FilmFrameSource(
        template: 'test',
        length: 1,
        track: const FilmTrack('assets/audio/sky_story_upbeat.m4a'),
        paint: (_, _) {},
      ),
    );
    expect(spike.fps, 60);
    expect(spike.bitrate, 12000000);
  });

  testWidgets('at 60 fps, twice the frames at half the step (#617)', (
    tester,
  ) async {
    final painted = <double>[];
    final encoder = _FakeEncoder();
    final source = FilmFrameSource(
      template: 'test',
      length: 2,
      paint: (_, t) => painted.add(t),
    );
    final result = await tester.runAsync(
      () => FilmExportSpike(
        source,
        bitrate: 12000000,
        fps: 60,
        encoder: encoder,
      ).run(path: '/tmp/x.mp4'),
    );

    expect(encoder.frames, hasLength(120));
    expect(painted[1], closeTo(1 / 60, 1e-9));
    expect(result!.text, contains('120 frames @ 60 fps'));
  });

  testWidgets('a film in smaller units fills the whole frame (#617)', (
    tester,
  ) async {
    // Sunkissed draws in 540 × 960: its export once filled only the top
    // left quarter of the video.
    final source = FilmFrameSource(
      template: 'small',
      length: 1 / 30,
      design: const Size(540, 960),
      paint: (canvas, _) => canvas.drawRect(
        const Rect.fromLTWH(0, 0, 540, 960),
        Paint()..color = const Color(0xFFFF0000),
      ),
    );
    final encoder = _FakeEncoder();
    await tester.runAsync(
      () => FilmExportSpike(
        source,
        bitrate: 8000000,
        encoder: encoder,
      ).run(path: '/tmp/x.mp4'),
    );

    final rgba = encoder.first!;
    int red(int x, int y) => rgba.getUint8((y * 1080 + x) * 4);
    for (final (x, y) in [(0, 0), (1079, 0), (0, 1919), (1079, 1919)]) {
      expect(red(x, y), 255, reason: 'pixel ($x, $y)');
    }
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
    spike = FilmExportSpike(
      source,
      bitrate: 8000000,
      fps: 30,
      encoder: encoder,
    );

    final result = await tester.runAsync(() => spike.run(path: '/tmp/x.mp4'));

    expect(result, isNull);
    expect(encoder.cancelled, isTrue);
    expect(encoder.finished, isFalse);
    expect(encoder.frames.length, lessThan(30));
  });

  testWidgets('a stalled encoder fails the export and deletes it (#617)', (
    tester,
  ) async {
    final encoder = _FakeEncoder()..stallAt = 10;
    final source = FilmFrameSource(
      template: 'test',
      length: 2,
      paint: (_, _) {},
    );
    final spike = FilmExportSpike(
      source,
      bitrate: 8000000,
      fps: 30,
      encoder: encoder,
    );

    Object? error;
    await tester.runAsync(() async {
      try {
        await spike.run(path: '/tmp/x.mp4');
      } catch (e) {
        error = e;
      }
    });

    expect(error, isA<FilmExportStall>());
    expect((error! as FilmExportStall).step, 'video encoder');
    expect(encoder.cancelled, isTrue);
    expect(encoder.finished, isFalse);
  });

  group('FilmVideoEncoder reads a stall (#617)', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() {
      messenger.setMockMessageHandler('storyni/film_export/frames', null);
      messenger.setMockMethodCallHandler(
        const MethodChannel('storyni/film_export'),
        null,
      );
    });

    test('from a frame reply', () async {
      messenger.setMockMessageHandler(
        'storyni/film_export/frames',
        (_) async => ByteData.sublistView(
          utf8.encode('stalled|video encoder|Stalled: the video encoder…'),
        ),
      );
      await expectLater(
        const FilmVideoEncoder().addFrame(ByteData(4)),
        throwsA(
          isA<FilmExportStall>().having((e) => e.step, 'step', 'video encoder'),
        ),
      );
    });

    test('from start and finish', () async {
      messenger.setMockMethodCallHandler(
        const MethodChannel('storyni/film_export'),
        (call) async => throw PlatformException(
          code: 'stalled',
          message: 'Stalled: the music reader gave no sample for 30 s',
          details: 'music reader',
        ),
      );
      const encoder = FilmVideoEncoder();
      await expectLater(
        encoder.start(
          path: '/tmp/x.mp4',
          width: 1080,
          height: 1920,
          fps: 30,
          bitrate: 8000000,
          length: 10,
        ),
        throwsA(
          isA<FilmExportStall>().having((e) => e.step, 'step', 'music reader'),
        ),
      );
      await expectLater(encoder.finish(), throwsA(isA<FilmExportStall>()));
    });

    test('any other failure stays a failure', () async {
      messenger.setMockMessageHandler(
        'storyni/film_export/frames',
        (_) async => ByteData.sublistView(utf8.encode('No pixel buffer')),
      );
      await expectLater(
        const FilmVideoEncoder().addFrame(ByteData(4)),
        throwsA(isA<StateError>()),
      );
    });
  });
}
