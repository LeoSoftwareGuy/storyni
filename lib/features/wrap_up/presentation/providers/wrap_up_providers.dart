import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/providers/supabase_providers.dart';
import '../../../photo/presentation/providers/photo_providers.dart';
import '../../data/datasources/supabase_wrap_up_remote_data_source.dart';
import '../../data/datasources/wrap_up_remote_data_source.dart';
import '../../data/repositories/wrap_up_repository_impl.dart';
import '../../domain/film_template.dart';
import '../../domain/repositories/wrap_up_repository.dart';

part 'wrap_up_providers.g.dart';

@riverpod
WrapUpRemoteDataSource wrapUpRemoteDataSource(Ref ref) =>
    SupabaseWrapUpRemoteDataSource(
      client: ref.watch(supabaseClientProvider),
      smallCopies: ref.watch(smallPhotoCopiesProvider),
    );

@riverpod
WrapUpRepository wrapUpRepository(Ref ref) =>
    WrapUpRepositoryImpl(remote: ref.watch(wrapUpRemoteDataSourceProvider));

/// Which film a memory with some vibes plays, as the server routes it
/// (#628): the Journal's "Film style" line and the edit sheet's "changes
/// from X to Y". Keyed by [filmStyleQuery]; null while it can't be asked
/// (offline, an error): the lines hide rather than guess.
final filmStyleProvider = FutureProvider.autoDispose
    .family<FilmTemplate?, (String, String)>((ref, query) async {
      final (tripId, vibesKey) = query;
      final vibes = vibesKey.isEmpty ? <String>[] : vibesKey.split('\n');
      final result = await ref
          .watch(wrapUpRepositoryProvider)
          .previewFilm(tripId, vibes);
      return result.fold((_) => null, (template) => template);
    });

/// [filmStyleProvider]'s key: the memory and its vibes in a stable order.
(String, String) filmStyleQuery(String tripId, Iterable<String> vibes) =>
    (tripId, (vibes.toList()..sort()).join('\n'));
