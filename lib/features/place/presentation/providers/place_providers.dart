import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/providers/supabase_providers.dart';
import '../../data/country_backfill_prefs.dart';
import '../../data/datasources/country_backfill_remote_data_source.dart';
import '../../data/datasources/supabase_country_backfill_remote_data_source.dart';
import '../../data/repositories/country_backfill_repository_impl.dart';
import '../../domain/repositories/country_backfill_repository.dart';

part 'place_providers.g.dart';

@riverpod
CountryBackfillRemoteDataSource countryBackfillRemoteDataSource(Ref ref) =>
    SupabaseCountryBackfillRemoteDataSource(
      client: ref.watch(supabaseClientProvider),
    );

@riverpod
CountryBackfillRepository countryBackfillRepository(Ref ref) =>
    CountryBackfillRepositoryImpl(
      remote: ref.watch(countryBackfillRemoteDataSourceProvider),
    );

@riverpod
CountryBackfillPrefs countryBackfillPrefs(Ref ref) =>
    const CountryBackfillPrefs();
