import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/providers/supabase_providers.dart';
import '../../data/datasources/supabase_wrap_up_remote_data_source.dart';
import '../../data/datasources/wrap_up_remote_data_source.dart';
import '../../data/repositories/wrap_up_repository_impl.dart';
import '../../domain/entities/stored_film_route.dart';
import '../../domain/repositories/wrap_up_repository.dart';

part 'wrap_up_providers.g.dart';

@riverpod
WrapUpRemoteDataSource wrapUpRemoteDataSource(Ref ref) =>
    SupabaseWrapUpRemoteDataSource(client: ref.watch(supabaseClientProvider));

@riverpod
WrapUpRepository wrapUpRepository(Ref ref) =>
    WrapUpRepositoryImpl(remote: ref.watch(wrapUpRemoteDataSourceProvider));

/// The draft's stored film route (#507) for the "Film style" labels; null
/// when there's none yet or it can't be read — the labels then fall back
/// to the vibes, which is what the edge function routes by for a new film.
final storedFilmRouteProvider = FutureProvider.autoDispose
    .family<StoredFilmRoute?, String>((ref, tripId) async {
      final result = await ref
          .watch(wrapUpRepositoryProvider)
          .getFilmRoute(tripId);
      return result.getOrElse((_) => null);
    });
