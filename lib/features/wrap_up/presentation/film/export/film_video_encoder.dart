import 'dart:convert';

import 'package:flutter/services.dart';

import '../film_music.dart';
import 'film_frame_source.dart';

/// The phone's state during an export (#617 spike): heat, low power and
/// memory, sampled while frames are encoded.
class FilmDeviceState {
  const FilmDeviceState({
    required this.thermal,
    required this.lowPower,
    required this.memoryMb,
    required this.model,
    this.longestWaitMs = 0,
    this.graphicsMb = 0,
    this.mallocMb = 0,
    this.physicalBytes = 0,
    this.appVersion = '?',
  });

  factory FilmDeviceState.fromMap(Map<Object?, Object?> map) => FilmDeviceState(
    thermal: (map['thermal'] as int?) ?? -1,
    lowPower: (map['lowPower'] as bool?) ?? false,
    memoryMb: ((map['memoryMb'] as num?) ?? 0).toDouble(),
    model: (map['model'] as String?) ?? '?',
    longestWaitMs: (map['longestWaitMs'] as int?) ?? 0,
    graphicsMb: ((map['graphicsMb'] as num?) ?? 0).toDouble(),
    mallocMb: ((map['mallocMb'] as num?) ?? 0).toDouble(),
    physicalBytes: ((map['physicalBytes'] as num?) ?? 0).toInt(),
    appVersion: (map['appVersion'] as String?) ?? '?',
  );

  /// The phone's RAM (`ProcessInfo.physicalMemory`), bytes; 0 unknown.
  /// Picks the films' effects (`FilmEffectTier`, #634).
  final int physicalBytes;

  /// iOS `ProcessInfo.thermalState`: 0 nominal, 1 fair, 2 serious,
  /// 3 critical; -1 unknown.
  final int thermal;
  final bool lowPower;

  /// The app's memory footprint (`phys_footprint`), MB.
  final double memoryMb;

  /// The part of [memoryMb] that is GPU memory (textures, render targets:
  /// the task's graphics ledger), MB (#634).
  final double graphicsMb;

  /// The task's malloc'd memory (`internal`), MB (#634).
  final double mallocMb;

  /// The hardware model, e.g. `iPhone18,2`.
  final String model;

  /// The app's version and build, e.g. `1.0.0 (12)` (#632).
  final String appVersion;

  /// The longest the encoder kept a frame (or the music) waiting since the
  /// export started, ms.
  final int longestWaitMs;

  static const _thermalNames = ['nominal', 'fair', 'serious', 'critical'];

  String get thermalName => thermal >= 0 && thermal < _thermalNames.length
      ? _thermalNames[thermal]
      : 'unknown';
}

/// The phone's video encoder (#617): an H.264 MP4 from raw RGBA frames,
/// in Runner (`FilmVideoEncoder.swift`, AVAssetWriter). iOS only.
class FilmVideoEncoder {
  const FilmVideoEncoder();

  static const _control = MethodChannel('storyni/film_export');
  static const _frames = BasicMessageChannel<ByteData?>(
    'storyni/film_export/frames',
    BinaryCodec(),
  );

  /// The music's AAC bitrate, bits a second.
  static const audioBitrate = 128000;

  /// Opens a new MP4 at [path] (an old file there is replaced). With a
  /// [track], the film's music is mixed in as AAC: from film time 0 to
  /// [length] (s), with the player's fades ([FilmMusic.volumeAt]).
  Future<void> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    required int bitrate,
    required double length,
    FilmTrack? track,
  }) => _stallAware(
    _control.invokeMethod<void>('start', {
      'path': path,
      'width': width,
      'height': height,
      'fps': fps,
      'bitrate': bitrate,
      'length': length,
      if (track != null) ...{
        'audioAsset': track.asset,
        'audioSpeed': track.speed,
        'audioBitrate': audioBitrate,
        'fadeIn': FilmMusic.fadeIn,
        'fadeOut': FilmMusic.fadeOut,
      },
    }),
  );

  /// Appends the next frame: `width × height` RGBA bytes. Completes once
  /// the encoder took it, so a caller never runs ahead of it.
  Future<void> addFrame(ByteData rgba) async {
    final error = await _frames.send(rgba);
    if (error != null && error.lengthInBytes > 0) {
      final message = utf8.decode(
        error.buffer.asUint8List(error.offsetInBytes, error.lengthInBytes),
      );
      // `stalled|<step>|<message>`: the encoder gave up and deleted the file.
      final parts = message.split('|');
      if (parts.length >= 3 && parts.first == 'stalled') {
        throw FilmExportStall(parts[1], parts.sublist(2).join('|'));
      }
      throw StateError(message);
    }
  }

  /// Closes the file; its size in bytes.
  Future<int> finish() async =>
      (await _stallAware<int?>(_control.invokeMethod<int>('finish'))) ?? 0;

  /// A `stalled` platform error as a [FilmExportStall].
  static Future<T> _stallAware<T>(Future<T> call) => call.catchError(
    (Object error) => throw FilmExportStall(
      ((error as PlatformException).details as String?) ?? 'encoder',
      error.message ?? 'stalled',
    ),
    test: (error) => error is PlatformException && error.code == 'stalled',
  );

  /// Stops and deletes the partial file.
  Future<void> cancel() => _control.invokeMethod<void>('cancel');

  Future<FilmDeviceState> deviceState() async {
    final map = await _control.invokeMethod<Map<Object?, Object?>>(
      'deviceState',
    );
    return FilmDeviceState.fromMap(map ?? const {});
  }

  /// Saves the MP4 at [path] to Photos (add-only permission). False when
  /// the permission is denied.
  Future<bool> saveToPhotos(String path) async =>
      (await _control.invokeMethod<bool>('saveToPhotos', {'path': path})) ??
      false;

  /// Save video's add-only Photos access. With [request], asks when it
  /// hasn't been asked yet.
  Future<FilmPhotoAccess> photoAccess({bool request = false}) async {
    final answer = await _control.invokeMethod<String>('photoAccess', {
      'request': request,
    });
    return switch (answer) {
      'granted' => FilmPhotoAccess.granted,
      'undetermined' => FilmPhotoAccess.undetermined,
      _ => FilmPhotoAccess.denied,
    };
  }

  /// Opens Storyni's page in Settings.
  Future<void> openSettings() => _control.invokeMethod<void>('openSettings');

  /// The system share sheet with the video at [path] (#617 PR 4). Completes
  /// when the sheet is gone: true when it was sent somewhere.
  Future<bool> share(String path) async =>
      (await _control.invokeMethod<bool>('share', {'path': path})) ?? false;

  /// Free space for a new file, bytes.
  Future<int> freeSpace() async =>
      (await _control.invokeMethod<int>('freeSpace')) ?? 0;
}

/// Whether Save video may add to Photos.
enum FilmPhotoAccess { granted, denied, undetermined }

/// An export step that stopped advancing for [FilmExportStall.limit]: the
/// export was cancelled and its partial file deleted (#617). The Save video
/// sheet shows "Couldn't save the video · Try again" for it (PR 3).
class FilmExportStall implements Exception {
  const FilmExportStall(this.step, this.message);

  /// How long a step may go without progress before it counts as stalled.
  /// The encoder (Swift) uses the same 30 s.
  static const limit = Duration(seconds: 30);

  /// What stopped: `video encoder`, `music reader`, `music encoder`,
  /// `video writer`, `music join`, or `frames` (no reply from the encoder).
  final String step;
  final String message;

  @override
  String toString() => 'FilmExportStall($step): $message';
}
