import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../debug/film_memory_probe.dart';

/// Resolves the film's photos to decoded images for painting (#345). Where
/// they come from is the caller's: bundled assets in the preview, signed
/// URLs once a real memory plays. A photo that fails, or has no provider,
/// stays null and the polaroid paints a warm placeholder.
class SkyPhotoImages extends ChangeNotifier {
  SkyPhotoImages(this._provider, {this.group = 'photos'});

  final ImageProvider? Function(String id) _provider;

  /// What these images count as in [FilmImageBytes] (#634).
  final String group;

  static int _bytesOf(ImageInfo info) =>
      info.image.width * info.image.height * 4;
  final _infos = <String, ImageInfo>{};
  final _streams = <String, (ImageStream, ImageStreamListener)>{};
  final _pending = <String, Completer<void>>{};
  bool _disposed = false;

  /// Photos waiting for a decode slot, in the order asked for.
  final _queue = <String>[];
  final _decoding = <String>{};

  /// How many photos decode at once (#634): the decoder unpacks a stored
  /// photo at full size (2048 × 2730, 22 MB) before shrinking it, so a
  /// film that asked for all of them at once peaked near 1.9 GB.
  static const maxDecoding = 3;

  ui.Image? operator [](String id) => _infos[id]?.image;

  /// How many photos have arrived so far.
  int get loadedCount => _infos.length;

  /// Starts loading [ids]; repaints as each arrives.
  void load(Iterable<String> ids) {
    for (final id in ids) {
      if (_streams.containsKey(id) || _infos.containsKey(id)) continue;
      if (_pending.containsKey(id)) continue;
      _pending[id] = Completer<void>();
      _queue.add(id);
    }
    _pump();
  }

  void _pump() {
    while (!_disposed && _decoding.length < maxDecoding && _queue.isNotEmpty) {
      final id = _queue.removeAt(0);
      final provider = _provider(id);
      if (provider == null) {
        _settle(id);
        continue;
      }
      _decoding.add(id);
      _start(id, provider);
    }
  }

  void _start(String id, ImageProvider provider) {
    {
      final stream = provider.resolve(ImageConfiguration.empty);
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (info, _) {
          if (_disposed) {
            info.dispose();
            return;
          }
          final old = _infos.remove(id);
          if (old != null) {
            FilmImageBytes.remove(group, _bytesOf(old));
            old.dispose();
          }
          _infos[id] = info;
          FilmImageBytes.add(group, _bytesOf(info));
          _settle(id);
          notifyListeners();
        },
        onError: (_, _) => _settle(id),
      );
      _streams[id] = (stream, listener);
      stream.addListener(listener);
    }
  }

  void _settle(String id) {
    final done = _pending.remove(id);
    if (done != null && !done.isCompleted) done.complete();
    if (_decoding.remove(id)) _pump();
  }

  /// Lets [ids] go (#634): a decode under way stops, a decoded image is
  /// disposed and dropped from Flutter's image cache too, so its memory
  /// (and its GPU copy) goes. [load] brings one back.
  void release(Iterable<String> ids) {
    for (final id in ids.toList()) {
      _queue.remove(id);
      final stream = _streams.remove(id);
      if (stream != null) stream.$1.removeListener(stream.$2);
      final info = _infos.remove(id);
      if (info != null) {
        FilmImageBytes.remove(group, _bytesOf(info));
        info.dispose();
      }
      unawaited(_provider(id)?.evict());
      _settle(id);
    }
  }

  /// What is loaded, loading or waiting to.
  Set<String> get held => {..._infos.keys, ..._streams.keys, ..._queue};

  /// Completes once each of [ids] asked for has loaded or failed.
  Future<void> readyFor(Iterable<String> ids) => Future.wait([
    for (final id in ids) ?_pending[id]?.future,
  ]);

  /// Completes once every photo asked for so far has loaded or failed.
  Future<void> get ready => Future.wait([
    for (final pending in _pending.values) pending.future,
  ]);

  @override
  void dispose() {
    _disposed = true;
    for (final (stream, listener) in _streams.values) {
      stream.removeListener(listener);
    }
    for (final info in _infos.values) {
      FilmImageBytes.remove(group, _bytesOf(info));
      info.dispose();
    }
    _infos.clear();
    super.dispose();
  }
}
