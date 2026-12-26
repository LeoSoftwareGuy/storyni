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
  });

  final FilmFrameSource source;

  /// Bits a second.
  final int bitrate;
  final int fps;
  final FilmVideoEncoder encoder;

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
    FilmMemoryProbe.mark('export started');
    final wall = Stopwatch()..start();
    final stage = Stopwatch();
    Future<void>? pending;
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

    try {
      for (var i = 0; i < frames; i++) {
        if (_cancelled) {
          await settle();
          await encoder.cancel();
          return null;
        }
        // The scenes this frame paints are decoded first (#634).
        await source.prepare(i / fps).timeout(FilmFrameSource.photoWait);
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

        stage
          ..reset()
          ..start();
        final image = await picture.toImage(width, height);
        picture.dispose();
        raster += stage.elapsed;

        stage
          ..reset()
          ..start();
        final bytes = await image.toByteData();
        image.dispose();
        readBack += stage.elapsed;
        if (bytes == null) throw StateError('Frame $i read back nothing');

        if (pending != null) {
          stage
            ..reset()
            ..start();
          await settle();
          encodeWait += stage.elapsed;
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
      }
      await settle();
    } finally {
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
          '(encode round trip ${ms(encodeRoundTrip)})',
      'Heat: start ${start.thermalName} · worst ${worst.thermalName} '
          '(frame $worstAtFrame) · end ${end.thermalName}',
      'Low power: start ${start.lowPower ? 'on' : 'off'} · '
          'end ${end.lowPower ? 'on' : 'off'}',
      'Memory: start ${start.memoryMb.round()} MB · '
          'peak ${peakMemoryMb.round()} MB',
      'Longest encoder wait: ${end.longestWaitMs} ms',
    ].join('\n');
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
