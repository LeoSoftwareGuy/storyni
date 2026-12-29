import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/providers/supabase_providers.dart';
import '../../data/datasources/storyni_director_pending_store.dart';
import '../../data/datasources/supabase_storyni_director_remote_data_source.dart';
import '../../data/repositories/storyni_director_repository_impl.dart';
import '../../domain/repositories/storyni_director_repository.dart';

part 'storyni_director_providers.g.dart';

/// Kept alive: it holds an unsent answer in memory too.
@Riverpod(keepAlive: true)
StoryniDirectorRepository storyniDirectorRepository(Ref ref) =>
    StoryniDirectorRepositoryImpl(
      remote: SupabaseStoryniDirectorRemoteDataSource(
        client: ref.watch(supabaseClientProvider),
      ),
      pending: StoryniDirectorPendingStore(),
    );
