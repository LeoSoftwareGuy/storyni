import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/providers/supabase_providers.dart';
import '../../data/datasources/client_event_remote_data_source.dart';
import '../../data/datasources/supabase_client_event_remote_data_source.dart';
import '../../data/repositories/client_event_repository_impl.dart';
import '../../domain/repositories/client_event_repository.dart';
import '../film/film_fallback_log.dart';

part 'client_event_providers.g.dart';

@riverpod
ClientEventRemoteDataSource clientEventRemoteDataSource(Ref ref) =>
    SupabaseClientEventRemoteDataSource(
      client: ref.watch(supabaseClientProvider),
    );

@riverpod
ClientEventRepository clientEventRepository(Ref ref) =>
    ClientEventRepositoryImpl(
      remote: ref.watch(clientEventRemoteDataSourceProvider),
    );

/// Logs a film's playback hand-over (#632).
@riverpod
FilmFallbackLog filmFallbackLog(Ref ref) =>
    FilmFallbackLog(repository: ref.watch(clientEventRepositoryProvider));
