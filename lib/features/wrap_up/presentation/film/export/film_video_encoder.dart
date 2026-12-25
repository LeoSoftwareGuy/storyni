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
  });

  factory FilmDeviceState.fromMap(Map<Object?, Object?> map) => FilmDeviceState(
    thermal: (map['thermal'] as int?) ?? -1,
    lowPower: (map['lowPower'] as bool?) ?? false,
    memoryMb: ((map['memoryMb'] as num?) ?? 0).toDouble(),
    model: (map['model'] as String?) ?? '?',
  );

  /// iOS `ProcessInfo.thermalState`: 0 nominal, 1 fair, 2 serious,
  /// 3 critical; -1 unknown.
  final int thermal;
  final bool lowPower;

  /// The app's memory footprint (`phys_footprint`), MB.
  final double memoryMb;

  /// The hardware model, e.g. `iPhone18,2`.
  final String model;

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
  }) => _control.invokeMethod<void>('start', {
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
  });

  /// Appends the next frame: `width × height` RGBA bytes. Completes once
  /// the encoder took it, so a caller never runs ahead of it.
  Future<void> addFrame(ByteData rgba) async {
    final error = await _frames.send(rgba);
    if (error != null && error.lengthInBytes > 0) {
      throw StateError(
        utf8.decode(
          error.buffer.asUint8List(error.offsetInBytes, error.lengthInBytes),
        ),
      );
    }
  }

  /// Closes the file; its size in bytes.
  Future<int> finish() async =>
      (await _control.invokeMethod<int>('finish')) ?? 0;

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
}
