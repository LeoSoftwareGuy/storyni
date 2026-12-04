import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/events/global_event.dart';
import '../../../../core/events/global_event_bus.dart';
import '../../../../core/places/place_index_provider.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../auth/presentation/controllers/auth_state.dart';
import '../../domain/run_country_backfill.dart';
import '../providers/place_providers.dart';

part 'country_backfill_lifecycle_controller.g.dart';

/// Runs the country backfill (#487) once per account after sign-in, and
/// again when the bundled place list's version changes. `keepAlive`,
/// instantiated by `TraviatoApp.build()` like the other lifecycle
/// controllers. A failure is logged and retried on the next sign-in or
/// launch — it never surfaces to the user.
@Riverpod(keepAlive: true)
class CountryBackfillLifecycleController
    extends _$CountryBackfillLifecycleController {
  /// The user a run is in flight for, so a repeated auth event can't start
  /// a second one.
  String? _running;

  @override
  void build() {
    ref.listen<AuthState>(
      authControllerProvider,
      (previous, next) => unawaited(_maybeRun(next)),
      fireImmediately: true,
    );
  }

  Future<void> _maybeRun(AuthState auth) async {
    final userId = auth.user?.id;
    if (auth.status != AuthStatus.authenticated || userId == null) return;
    if (_running == userId) return;
    _running = userId;
    try {
      final index = await ref.read(placeIndexProvider.future);
      final prefs = ref.read(countryBackfillPrefsProvider);
      if (await prefs.doneVersion(userId) >= index.version) return;
      final result = await runCountryBackfill(
        repository: ref.read(countryBackfillRepositoryProvider),
        index: index,
      );
      if (!ref.mounted) return;
      await result.fold(
        (failure) async => debugPrint('Country backfill failed: $failure'),
        (plan) async {
          await prefs.markDone(userId, index.version);
          if (!ref.mounted) return;
          // Home's stats refetch the Countries count.
          ref.read(globalEventBusProvider).add(const StarsAwardedDispatched());
        },
      );
    } catch (e) {
      debugPrint('Country backfill failed: $e');
    } finally {
      _running = null;
    }
  }
}
