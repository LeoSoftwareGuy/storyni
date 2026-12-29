import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';

/// The storage and tables [SmallPhotoCopies] works on.
abstract interface class SmallPhotoStore {
  /// The memory's photos shown in the film that the Director hasn't
  /// described yet.
  Future<List<String>> pathsToDescribe(String tripId);

  /// Every stored file in [storagePath]'s folder, as full paths.
  Future<Set<String>> filesBeside(String storagePath);

  Future<Uint8List> download(String storagePath);

  Future<void> upload(String storagePath, Uint8List bytes);
}

class SupabaseSmallPhotoStore implements SmallPhotoStore {
  const SupabaseSmallPhotoStore({required SupabaseClient client})
    : _client = client;

  final SupabaseClient _client;

  static const _pageSize = 1000;

  StorageFileApi get _bucket => _client.storage.from(Storage.tripPhotos);

  @override
  Future<List<String>> pathsToDescribe(String tripId) async {
    final photos = await _client
        .from(Tables.photos)
        .select('storage_path')
        .eq('trip_id', tripId)
        .eq('use_in_wrap_up', true);
    final described = await _client
        .from(Tables.photoAnalysis)
        .select('storage_path')
        .eq('trip_id', tripId);
    final done = {for (final row in described) row['storage_path'] as String};
    return [
      for (final row in photos)
        if (!done.contains(row['storage_path'])) row['storage_path'] as String,
    ];
  }

  @override
  Future<Set<String>> filesBeside(String storagePath) async {
    final folder = storagePath.substring(0, storagePath.lastIndexOf('/'));
    final paths = <String>{};
    while (true) {
      final page = await _bucket.list(
        path: folder,
        searchOptions: SearchOptions(limit: _pageSize, offset: paths.length),
      );
      paths.addAll([for (final file in page) '$folder/${file.name}']);
      if (page.length < _pageSize) return paths;
    }
  }

  @override
  Future<Uint8List> download(String storagePath) =>
      _bucket.download(storagePath);

  @override
  Future<void> upload(String storagePath, Uint8List bytes) async {
    await _bucket.uploadBinary(
      storagePath,
      bytes,
      fileOptions: const FileOptions(contentType: 'image/jpeg'),
    );
  }
}
