import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Offset;

import '../../../../../core/utils/storage_cache_key.dart';
import '../debug/film_memory_probe.dart';
import 'film_export_quality.dart';
import 'film_frame_source.dart';
import 'film_text_canvas.dart';
import 'film_video_encoder.dart';

/// The #617 spike: exports one film to an MP4 and measures it, so the
/// rest of Save video is built on real numbers (time, heat, file size).
/// With the film's music mixed in as AAC (PR 2).
///
/// Each frame is painted on a [ui.PictureRecorder] at film time
/// `t = i / fps`, rasterised, read back as RGBA and sent to the encoder.
/// The encoder takes frame i while frame i + 1 is painted.
class FilmExportSpike {
  FilmExportSpike(
    this.source, {
    this.bitrate = FilmExportQuality.bitrate,
    this.fps = FilmExportQuality.fps,
    this.encoder = const FilmVideoEncoder(),
    this.inFlight = defaultInFlight,
  }) : assert(inFlight >= 1, 'inFlight: $inFlight');

  final FilmFrameSource source;

  /// Bits a second.
  final int bitrate;
  final int fps;
  final FilmVideoEncoder encoder;

  /// Frames rasterised and read back at once (#633): frame i + 1 is
  /// painted and sent to the GPU while frame i is still being read back,
  /// so the GPU never waits on the loop. Frames still reach the encoder
  /// one by one, in order.
  final int inFlight;
  static const defaultInFlight = 3;

  bool _cancelled = false;

  void cancel() => _cancelled = true;

  /// Exports the film to [path]. Null when cancelled (the partial file is
  /// deleted).
  Future<FilmExportSpikeResult?> run({
    required String path,
    void Function(int done, int total)? onProgress,
  }) async {
    final width = FilmFrameSource.size.width.toInt();
    final height = FilmFrameSource.size.height.toInt();
    final frames = (source.length * fps).ceil();
    final frame = Offset.zero & FilmFrameSource.size;

    final waitWatch = Stopwatch()..start();
    await source.ready();
    final photoWait = waitWatch.elapsed;

    final startState = await encoder.deviceState();

    try {
      return await _encode(
        path: path,
        width: width,
        height: height,
        frames: frames,
        frame: frame,
        photoWait: photoWait,
        startState: startState,
        onProgress: onProgress,
      );
    } catch (error) {
      // Nothing half-written is kept, whatever stopped the export.
      debugPrint('FilmExport: ${source.template} failed: $error');
      try {
        await encoder.cancel();
      } catch (_) {
        // Already cancelled by the encoder itself.
      }
      rethrow;
    }
  }

  /// A backstop over the encoder's own 30 s stall guard: a call that never
  /// answers (a hung channel) counts as a stall of [step].
  static Future<T> _within<T>(Future<T> call, Duration limit, String step) =>
      call.timeout(
        limit,
        onTimeout: () => throw FilmExportStall(
          step,
          'no answer from the encoder in ${limit.inSeconds} s',
        ),
      );

  Future<FilmExportSpikeResult?> _encode({
    required String path,
    required int width,
    required int height,
    required int frames,
    required ui.Rect frame,
    required Duration photoWait,
    required FilmDeviceState startState,
    void Function(int done, int total)? onProgress,
  }) async {
    var worst = startState;
    var worstAt = 0;
    var peakMemory = startState.memoryMb;
    // The music is rendered here (seconds); its reader and encoder have
    // their own 30 s guards.
    await _within(
      encoder.start(
        path: path,
        width: width,
        height: height,
        fps: fps,
        bitrate: bitrate,
        length: source.length,
        track: source.track,
      ),
      const Duration(minutes: 2),
      'music render',
    );

    var paint = Duration.zero;
    var raster = Duration.zero;
    var readBack = Duration.zero;
    var encodeWait = Duration.zero;
    var encodeRoundTrip = Duration.zero;
    var prepare = Duration.zero;
    // The loop waiting for its oldest frame to come off the GPU.
    var gpuWait = Duration.zero;
    // Each film second's share, to find where a slow export spends it.
    final seconds = <FilmExportSecond>[];
    FilmMemoryProbe.mark('export started');
    final wall = Stopwatch()..start();
    final stage = Stopwatch();
    Future<void>? pending;
    var textRenders = 0;
    var textTime = Duration.zero;
    // Text rendered once and moved as an image, so it never snaps to the
    // pixel grid apart from its box ([FilmTextCanvas]).
    final texts = FilmTextRasters();
    // A frame's failure, held until the loop next waits on it: the frame
    // is in flight while the next one paints, so its future has no
    // listener when it fails.
    Object? failed;
    StackTrace? failedAt;
    Future<void> settle() async {
      await pending;
      if (failed != null) Error.throwWithStackTrace(failed!, failedAt!);
    }

    // Frames on the GPU, oldest first, with the film second each belongs
    // to.
    final reads =
        <(Future<(ByteData, Duration, Duration)>, FilmExportSecond)>[];
    Future<(ByteData, Duration, Duration)> readBack0(
      ui.Picture picture,
      int i,
    ) {
      Future<(ByteData, Duration, Duration)> go() async {
        final watch = Stopwatch()..start();
        final image = await picture.toImage(width, height);
        picture.dispose();
        final rastered = watch.elapsed;
        watch
          ..reset()
          ..start();
        final bytes = await image.toByteData();
        image.dispose();
        if (bytes == null) throw StateError('Frame $i read back nothing');
        return (bytes, rastered, watch.elapsed);
      }

      // Its error reaches the loop when it waits on this frame.
      return go()..ignore();
    }

    Future<void> sendOldest() async {
      final (read, second) = reads.removeAt(0);
      stage
        ..reset()
        ..start();
      final (bytes, rastered, readTime) = await read;
      gpuWait += stage.elapsed;
      raster += rastered;
      readBack += readTime;
      second
        ..raster += rastered
        ..readBack += readTime;
      if (pending != null) {
        stage
          ..reset()
          ..start();
        await settle();
        encodeWait += stage.elapsed;
        second.encodeWait += stage.elapsed;
      }
      final sent = Stopwatch()..start();
      pending =
          _within(
            encoder.addFrame(bytes),
            FilmExportStall.limit + const Duration(seconds: 15),
            'frames',
          ).then(
            (_) => encodeRoundTrip += sent.elapsed,
            onError: (Object error, StackTrace stack) {
              failed = error;
              failedAt = stack;
            },
          );
    }

    try {
      for (var i = 0; i < frames; i++) {
        if (_cancelled) {
          for (final (read, _) in reads) {
            await read.then((_) {}, onError: (Object _) {});
          }
          await settle();
          await encoder.cancel();
          return null;
        }
        if (i % fps == 0) {
          seconds.add(
            FilmExportSecond(texts.renders, texts.renderTime, wall.elapsed),
          );
        }
        final second = seconds.last;
        // The scenes this frame paints are decoded first (#634).
        stage
          ..reset()
          ..start();
        await source.prepare(i / fps).timeout(FilmFrameSource.photoWait);
        prepare += stage.elapsed;
        second.prepare += stage.elapsed;
        stage
          ..reset()
          ..start();
        final recorder = ui.PictureRecorder();
        final canvas = FilmTextCanvas(ui.Canvas(recorder, frame), texts)
          ..clipRect(frame)
          ..drawColor(const ui.Color(0xFF000000), ui.BlendMode.src);
        FilmTextCanvas.exporting(
          texts,
          FilmFrameSource.size.width / source.design.width,
          () => source.paintFrame(canvas, i / fps),
        );
        final picture = recorder.endRecording();
        paint += stage.elapsed;
        second.paint += stage.elapsed;

        final read = readBack0(picture, i);
        reads.add((read, second));
        if (reads.length >= inFlight) await sendOldest();

        if (i % fps == 0) {
          final state = await encoder.deviceState();
          peakMemory = math.max(peakMemory, state.memoryMb);
          if (state.thermal > worst.thermal) {
            worst = state;
            worstAt = i;
          }
        }
        // 15 times a film second: Save video's balloon is updated at least
        // 10 times a second (BALLOON-LOADING.md §3.2).
        if (i % math.max(1, fps ~/ 15) == 0) onProgress?.call(i, frames);
        second.close(texts.renders, texts.renderTime, wall.elapsed);
      }
      while (reads.isNotEmpty) {
        await sendOldest();
      }
      await settle();
    } finally {
      textRenders = texts.renders;
      textTime = texts.renderTime;
      texts.dispose();
    }
    final bytes = await _within(
      encoder.finish(),
      const Duration(minutes: 2),
      'finish',
    );
    wall.stop();
    FilmMemoryProbe.mark('export finished');
    final endState = await encoder.deviceState();
    peakMemory = math.max(peakMemory, endState.memoryMb);
    if (endState.thermal > worst.thermal) {
      worst = endState;
      worstAt = frames;
    }
    onProgress?.call(frames, frames);

    return FilmExportSpikeResult(
      template: source.template,
      music: source.track?.asset.split('/').last,
      length: source.length,
      frames: frames,
      fps: fps,
      width: width,
      height: height,
      bitrate: bitrate,
      fileBytes: bytes,
      photoWait: photoWait,
      wall: wall.elapsed,
      paint: paint,
      raster: raster,
      readBack: readBack,
      encodeWait: encodeWait,
      encodeRoundTrip: encodeRoundTrip,
      prepare: prepare,
      gpuWait: gpuWait,
      inFlight: inFlight,
      textRenders: textRenders,
      textTime: textTime,
      seconds: seconds,
      start: startState,
      worst: worst,
      worstAtFrame: worstAt,
      end: endState,
      peakMemoryMb: peakMemory,
    );
  }
}

/// What one spike export measured.
class FilmExportSpikeResult {
  const FilmExportSpikeResult({
    required this.template,
    required this.music,
    required this.length,
    required this.frames,
    required this.fps,
    required this.width,
    required this.height,
    required this.bitrate,
    required this.fileBytes,
    required this.photoWait,
    required this.wall,
    required this.paint,
    required this.raster,
    required this.readBack,
    required this.encodeWait,
    required this.encodeRoundTrip,
    this.prepare = Duration.zero,
    this.gpuWait = Duration.zero,
    this.inFlight = 1,
    this.textRenders = 0,
    this.textTime = Duration.zero,
    this.seconds = const [],
    required this.start,
    required this.worst,
    required this.worstAtFrame,
    required this.end,
    required this.peakMemoryMb,
  });

  final String template;

  /// The track's file name, or null for a silent film.
  final String? music;
  final double length;
  final int frames;
  final int fps;
  final int width;
  final int height;
  final int bitrate;
  final int fileBytes;
  final Duration photoWait;
  final Duration wall;
  final Duration paint;
  final Duration raster;
  final Duration readBack;
  final Duration encodeWait;
  final Duration encodeRoundTrip;

  /// Waiting for each frame's scenes to decode (`FilmFrameSource.prepare`).
  final Duration prepare;

  /// The loop waiting for its oldest frame off the GPU, and how many
  /// frames were in flight. With more than one, raster and read back
  /// overlap the next frames' work: their sum is more than the wait.
  final Duration gpuWait;
  final int inFlight;

  /// Paragraphs rendered (text cache misses) and the time they took, in
  /// paint.
  final int textRenders;
  final Duration textTime;

  /// Each film second's share of the export (#633).
  final List<FilmExportSecond> seconds;
  final FilmDeviceState start;
  final FilmDeviceState worst;
  final int worstAtFrame;
  final FilmDeviceState end;
  final double peakMemoryMb;

  double _perFrameMs(Duration d) => d.inMicroseconds / 1000 / frames;

  String get text {
    String ms(Duration d) => _perFrameMs(d).toStringAsFixed(1);
    final seconds = wall.inMilliseconds / 1000;
    final mb = fileBytes / 1e6;
    final actualMbps = fileBytes * 8 / length / 1e6;
    return [
      'Film: $template · ${length.toStringAsFixed(1)} s · $frames frames '
          '@ $fps fps · $width×$height',
      'Bitrate: ${bitrate ~/ 1000000} Mbps → ${mb.toStringAsFixed(1)} MB '
          '(${actualMbps.toStringAsFixed(1)} Mbps actual, with music)',
      'Music: ${music ?? 'none'}',
      'Export: ${seconds.toStringAsFixed(1)} s '
          '(${(seconds / length).toStringAsFixed(2)}× the film) · '
          '${(frames / seconds).toStringAsFixed(1)} frames/s',
      'Waited for photos: ${(photoWait.inMilliseconds / 1000).toStringAsFixed(1)} s',
      'Per frame, ms: paint ${ms(paint)} · raster ${ms(raster)} · '
          'read back ${ms(readBack)} · waited for encoder ${ms(encodeWait)} '
          '(encode round trip ${ms(encodeRoundTrip)}) · '
          'waited for scenes ${ms(prepare)}',
      'Frames in flight: $inFlight · waited for the GPU ${ms(gpuWait)}',
      'Text renders: $textRenders '
          '(${(textTime.inMicroseconds / 1000).toStringAsFixed(0)} ms, '
          'in paint)',
      'Heat: start ${start.thermalName} · worst ${worst.thermalName} '
          '(frame $worstAtFrame) · end ${end.thermalName}',
      'Low power: start ${start.lowPower ? 'on' : 'off'} · '
          'end ${end.lowPower ? 'on' : 'off'}',
      'Memory: start ${start.memoryMb.round()} MB · '
          'peak ${peakMemoryMb.round()} MB',
      'Longest encoder wait: ${end.longestWaitMs} ms',
      if (this.seconds.isNotEmpty) ...[
        'Slowest film seconds (wall · prepare · paint · text · raster · '
            'read back · encoder wait, ms):',
        for (final (i, sec) in _slowest(8)) '  ${i}s: ${sec.text}',
      ],
    ].join('\n');
  }

  /// Every film second, in order: one line each (as [text]'s slowest).
  String get secondsText => [
    for (final (i, sec) in seconds.indexed) '${i}s: ${sec.text}',
  ].join('\n');

  List<(int, FilmExportSecond)> _slowest(int n) {
    final all = [...seconds.indexed]
      ..sort((a, b) => b.$2.wall.compareTo(a.$2.wall));
    return all.take(n).toList();
  }
}

/// One film second of an export (#633): where its frames' time went.
class FilmExportSecond {
  FilmExportSecond(this._renders0, this._text0, this._wall0);

  final int _renders0;
  final Duration _text0;
  final Duration _wall0;
  Duration prepare = Duration.zero;
  Duration paint = Duration.zero;
  Duration raster = Duration.zero;
  Duration readBack = Duration.zero;
  Duration encodeWait = Duration.zero;

  /// Wall time from this second's first frame to its last frame's end.
  Duration wall = Duration.zero;

  /// Paragraphs rendered in this second, and their time.
  int textRenders = 0;
  Duration textTime = Duration.zero;

  /// After each of the second's frames: the running totals so far.
  void close(int renders, Duration text, Duration now) {
    textRenders = renders - _renders0;
    textTime = text - _text0;
    wall = now - _wall0;
  }

  String get text {
    String ms(Duration d) => (d.inMicroseconds / 1000).toStringAsFixed(0);
    return '${ms(wall)} · ${ms(prepare)} · ${ms(paint)} · '
        '${ms(textTime)} ($textRenders) · ${ms(raster)} · ${ms(readBack)} · '
        '${ms(encodeWait)}';
  }
}

/// The memory's photos as stored on the phone (#617): are they wide
/// enough for a 1080-wide film, and what do they cost to download.
class FilmPhotoStats {
  const FilmPhotoStats({
    required this.total,
    required this.onDevice,
    required this.bytes,
    required this.minShortSide,
    required this.minWidth,
    required this.shortSideUnder1080,
    required this.widthUnder1080,
    required this.sizes,
  });

  final int total;
  final int onDevice;

  /// The downloaded files' total size.
  final int bytes;
  final int minShortSide;
  final int minWidth;
  final int shortSideUnder1080;
  final int widthUnder1080;

  /// Each photo's stored size, `w×h`, most common first.
  final Map<String, int> sizes;

  /// Reads each photo's file from the image cache and its size from the
  /// file's header (no full decode). A photo not on the phone counts as
  /// missing: a real export would download it first.
  static Future<FilmPhotoStats> measure(Iterable<String> urls) async {
    var total = 0;
    var onDevice = 0;
    var bytes = 0;
    var minShort = 1 << 30;
    var minWidth = 1 << 30;
    var shortUnder = 0;
    var widthUnder = 0;
    final sizes = <String, int>{};
    for (final url in urls) {
      total++;
      final key = storageCacheKey(url) ?? url;
      final info = await CachedNetworkImageProvider.defaultCacheManager
          .getFileFromCache(key);
      if (info == null) continue;
      final Uint8List data;
      try {
        data = await info.file.readAsBytes();
      } on FileSystemException {
        continue;
      }
      onDevice++;
      bytes += data.length;
      final buffer = await ui.ImmutableBuffer.fromUint8List(data);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        final w = descriptor.width;
        final h = descriptor.height;
        descriptor.dispose();
        final short = math.min(w, h);
        minShort = math.min(minShort, short);
        minWidth = math.min(minWidth, w);
        if (short < 1080) shortUnder++;
        if (w < 1080) widthUnder++;
        sizes.update('$w×$h', (n) => n + 1, ifAbsent: () => 1);
      } catch (error) {
        debugPrint('Export spike: photo header unreadable: $error');
      } finally {
        buffer.dispose();
      }
    }
    final sorted = sizes.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return FilmPhotoStats(
      total: total,
      onDevice: onDevice,
      bytes: bytes,
      minShortSide: onDevice == 0 ? 0 : minShort,
      minWidth: onDevice == 0 ? 0 : minWidth,
      shortSideUnder1080: shortUnder,
      widthUnder1080: widthUnder,
      sizes: {for (final e in sorted) e.key: e.value},
    );
  }

  String get text {
    final mb = bytes / 1e6;
    final avg = onDevice == 0 ? 0 : mb / onDevice;
    final common = sizes.entries
        .take(4)
        .map((e) => '${e.key} ×${e.value}')
        .join(', ');
    return [
      'Photos (whole memory): $total · on this phone $onDevice',
      'Download: ${mb.toStringAsFixed(1)} MB '
          '(${avg.toStringAsFixed(2)} MB a photo)',
      'Narrowest: width $minWidth px · short side $minShortSide px',
      'Under 1080 px: width $widthUnder1080 · short side $shortSideUnder1080',
      if (common.isNotEmpty) 'Most common sizes: $common',
    ].join('\n');
  }
}
