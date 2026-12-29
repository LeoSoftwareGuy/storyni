import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/providers/supabase_providers.dart';
import '../../data/datasources/photo_remote_data_source.dart';
import '../../data/datasources/supabase_photo_remote_data_source.dart';
import '../../data/repositories/photo_repository_impl.dart';
import '../../data/services/photo_compressor.dart';
import '../../data/services/photo_exif_reader.dart';
import '../../data/services/small_photo_copies.dart';
import '../../data/services/small_photo_store.dart';
import '../../domain/repositories/photo_repository.dart';

part 'photo_providers.g.dart';

@riverpod
PhotoRemoteDataSource photoRemoteDataSource(Ref ref) =>
    SupabasePhotoRemoteDataSource(
      client: ref.watch(supabaseClientProvider),
      smallCopies: ref.watch(smallPhotoCopiesProvider),
    );

/// The small copies the Storyni Director looks at (#672).
@riverpod
SmallPhotoCopies smallPhotoCopies(Ref ref) => SmallPhotoCopies(
  store: SupabaseSmallPhotoStore(client: ref.watch(supabaseClientProvider)),
  compressor: ref.watch(photoCompressorProvider),
);

@riverpod
PhotoRepository photoRepository(Ref ref) =>
    PhotoRepositoryImpl(remote: ref.watch(photoRemoteDataSourceProvider));

@riverpod
PhotoCompressor photoCompressor(Ref ref) => const PhotoCompressor();

@riverpod
PhotoExifReader photoExifReader(Ref ref) => const PhotoExifReader();
