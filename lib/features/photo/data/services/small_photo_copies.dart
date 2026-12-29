import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../small_photo_path.dart';
import 'photo_compressor.dart';
import 'small_photo_store.dart';

/// Keeps a small copy next to every photo the Storyni Director may look at
/// (#672): only these go to Anthropic, never the photo itself. A photo
/// without one is left out of what the Director sees; the film still plays
/// it. So nothing here ever throws: a missing copy is made at the next film.
class SmallPhotoCopies {
  const SmallPhotoCopies({
    required SmallPhotoStore store,
    required PhotoCompressor compressor,
  }) : _store = store,
       _compressor = compressor;

  final SmallPhotoStore _store;
  final PhotoCompressor _compressor;

  /// Downloads at once, each held in memory.
  static const _parallel = 4;

  /// One download or upload may take this long.
  static const _oneTransfer = Duration(seconds: 30);

  /// No new copies are started after this: the film doesn't wait forever.
  static const _longest = Duration(minutes: 2);

  /// Makes and stores the copy of a photo just uploaded to [storagePath].
  Future<void> make(String storagePath, Uint8List bytes) async {
    try {
      final copy = await _compressor.smallCopy(bytes);
      await _store
          .upload(smallPhotoPath(storagePath), copy)
          .timeout(_oneTransfer);
    } catch (e) {
      debugPrint('small copy of $storagePath failed: $e');
    }
  }

  /// Makes [tripId]'s missing copies, for photos the Director hasn't
  /// described yet: once each, for photos from before the copies.
  Future<void> makeMissing(String tripId) async {
    try {
      final wanted = await _store.pathsToDescribe(tripId);
      if (wanted.isEmpty) return;
      final stored = await _store.filesBeside(wanted.first);
      final missing = Queue.of([
        for (final path in wanted)
          if (!stored.contains(smallPhotoPath(path))) path,
      ]);
      final time = Stopwatch()..start();
      Future<void> work() async {
        while (missing.isNotEmpty && time.elapsed < _longest) {
          final path = missing.removeFirst();
          try {
            final bytes = await _store.download(path).timeout(_oneTransfer);
            await make(path, bytes);
          } catch (e) {
            debugPrint('reading $path for its small copy failed: $e');
          }
        }
      }

      await Future.wait([for (var i = 0; i < _parallel; i++) work()]);
    } catch (e) {
      debugPrint('small copies for $tripId failed: $e');
    }
  }
}
