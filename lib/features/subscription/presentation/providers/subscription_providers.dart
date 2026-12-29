import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/providers/supabase_providers.dart';
import '../../../analytics/presentation/controllers/analytics_consent_controller.dart';
import '../../data/datasources/entitlements_remote_data_source.dart';
import '../../data/film_pass_links.dart';
import '../../domain/entities/film_plan_entity.dart';
import '../../data/datasources/film_access_remote_data_source.dart';
import '../../data/datasources/purchases_remote_data_source.dart';
import '../../data/datasources/revenuecat_purchases_remote_data_source.dart';
import '../../data/datasources/supabase_entitlements_remote_data_source.dart';
import '../../data/datasources/supabase_film_access_remote_data_source.dart';
import '../../data/repositories/film_access_repository_impl.dart';
import '../../data/repositories/film_purchase_repository_impl.dart';
import '../../data/repositories/subscription_repository_impl.dart';
import '../../domain/repositories/film_access_repository.dart';
import '../../domain/repositories/film_purchase_repository.dart';
import '../../domain/repositories/subscription_repository.dart';

part 'subscription_providers.g.dart';

/// Whether `Purchases.configure` ran this session. `main.dart` overrides this
/// with the real result; the default is the safe answer — never call into an
/// unconfigured RevenueCat SDK (#156).
@Riverpod(keepAlive: true)
bool revenueCatConfigured(Ref ref) => false;

@riverpod
PurchasesRemoteDataSource purchasesRemoteDataSource(Ref ref) =>
    RevenueCatPurchasesRemoteDataSource(
      isConfigured: ref.watch(revenueCatConfiguredProvider),
    );

@riverpod
EntitlementsRemoteDataSource entitlementsRemoteDataSource(Ref ref) =>
    SupabaseEntitlementsRemoteDataSource(
      client: ref.watch(supabaseClientProvider),
    );

@riverpod
SubscriptionRepository subscriptionRepository(Ref ref) =>
    SubscriptionRepositoryImpl(
      purchases: ref.watch(purchasesRemoteDataSourceProvider),
      entitlements: ref.watch(entitlementsRemoteDataSourceProvider),
    );

@riverpod
FilmAccessRemoteDataSource filmAccessRemoteDataSource(Ref ref) =>
    SupabaseFilmAccessRemoteDataSource(
      client: ref.watch(supabaseClientProvider),
    );

@riverpod
FilmAccessRepository filmAccessRepository(Ref ref) => FilmAccessRepositoryImpl(
  remote: ref.watch(filmAccessRemoteDataSourceProvider),
);

@riverpod
FilmPurchaseRepository filmPurchaseRepository(Ref ref) =>
    FilmPurchaseRepositoryImpl(
      purchases: ref.watch(purchasesRemoteDataSourceProvider),
      entitlements: ref.watch(entitlementsRemoteDataSourceProvider),
      filmAccess: ref.watch(filmAccessRemoteDataSourceProvider),
    );

/// The options sheet's Terms and Privacy links, from `.env` (#600).
@Riverpod(keepAlive: true)
FilmPassLinks filmPassLinks(Ref ref) =>
    FilmPassLinks.fromEnv(dotenv.isInitialized ? dotenv.env : const {});

/// The account's Film passes, Pro and first free film (`film_plan()`,
/// #600): the Profile plan card and the Film button read it. Invalidate it
/// after a purchase, a pass spent or a film started.
@riverpod
Future<FilmPlanEntity> filmPlan(Ref ref) async =>
    (await ref.watch(filmAccessRepositoryProvider).filmPlan()).fold(
      (failure) => throw failure,
      (plan) {
        ref
            .read(analyticsConsentControllerProvider.notifier)
            .setPlan(isPro: plan.isProActive, hasPasses: plan.passes > 0);
        return plan;
      },
    );

/// Whether [tripId]'s film plays as a preview (#600, FILM_PASSES.md §8):
/// the server says preview **and** the first free film is used. Before that
/// the next film played is the free one, so its button still reads "Film".
/// A failed read says no: the label is a hint, the server decides on play.
@riverpod
Future<bool> filmIsPreview(Ref ref, String tripId) async {
  final access = await ref
      .watch(filmAccessRepositoryProvider)
      .filmAccess(tripId);
  final isPreview = access.fold((_) => false, (a) => !a.isFull);
  if (!isPreview) return false;
  try {
    return (await ref.watch(filmPlanProvider.future)).firstFilmUsed;
  } on Object {
    return false;
  }
}
