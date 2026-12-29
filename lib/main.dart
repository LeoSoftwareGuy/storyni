import 'dart:async';

import 'core/constants/app_constants.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/router/app_router.dart';
import 'core/l10n/context_l10n.dart';
import 'core/places/place_license.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_typography.dart';
import 'core/widgets/glass/glass_support.dart';
import 'features/auth/data/datasources/auth_deep_links.dart';
import 'features/auth/presentation/widgets/auth_link_failure_listener.dart';
import 'features/notifications/presentation/controllers/bonus_notifications_lifecycle_controller.dart';
import 'features/place/presentation/controllers/country_backfill_lifecycle_controller.dart';
import 'features/wrap_up/presentation/film/export/film_save_files.dart';
import 'features/wrap_up/presentation/film/film_effect_tier.dart';
import 'features/wrap_up/presentation/film/debug/film_memory_probe.dart';
import 'features/settings/data/app_language_prefs.dart';
import 'features/settings/data/dictation_language_prefs.dart';
import 'features/settings/data/reduce_flashing_prefs.dart';
import 'features/settings/presentation/controllers/app_language_controller.dart';
import 'features/settings/presentation/providers/settings_providers.dart';
import 'features/settings/presentation/widgets/locale_fade.dart';
import 'features/subscription/data/datasources/revenuecat_api_key.dart';
import 'features/subscription/presentation/controllers/subscription_identity_lifecycle_controller.dart';
import 'features/subscription/presentation/providers/subscription_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Save video's temporary files left by a save cut short (#617).
  unawaited(FilmSaveFiles().cleanUp());
  // The films' effects and the glass controls' blur are picked from the
  // phone's memory (#634, #663); awaited below, before the first frame.
  final memoryRead = FilmEffectTier.load();
  // Plan inspector builds log the app's memory (#634).
  FilmMemoryProbe.start();
  registerPlaceListLicense();
  // Never ask Google for a font: they are all bundled (#682).
  GoogleFonts.config.allowRuntimeFetching = false;
  // Storyni is designed for portrait phones only (#479); Info.plist and the
  // Android manifest lock it too, this keeps both platforms in step.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await dotenv.load(fileName: '.env');
  // Date symbols for every supported locale, so `DateFormat(…, locale)`
  // never throws for ru/et (#220).
  await initializeDateFormatting();
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_PUBLISHABLE_KEY']!,
    // PKCE is already the default; spelled out because the email
    // confirmation deep link (#157) depends on it — the SDK exchanges the
    // link's `?code=` for a session on cold and warm starts alike.
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
      // Notes whether a link is a password reset, so a failed one can offer
      // "Send a new link" (#485).
      detectSessionInUriPredicate: AuthDeepLinks.isAuthCallback,
    ),
  );
  final revenueCatConfigured = await _configureRevenueCat();
  // Read before runApp so the first frame is already in the chosen
  // language (#236).
  final initialLanguage = await const AppLanguagePrefs().read();
  final initialDictationLanguage = await const DictationLanguagePrefs().read();
  final initialReduceFlashing = await const ReduceFlashingPrefs().read();
  await memoryRead;
  // Disable Riverpod's silent auto-retry; retries are handled explicitly with
  // Retry buttons (guidelines doc 02).
  runApp(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        revenueCatConfiguredProvider.overrideWithValue(revenueCatConfigured),
        initialAppLanguageProvider.overrideWithValue(initialLanguage),
        initialDictationLanguageProvider.overrideWithValue(
          initialDictationLanguage,
        ),
        initialReduceFlashingProvider.overrideWithValue(initialReduceFlashing),
      ],
      child: const TraviatoApp(),
    ),
  );
}

/// RevenueCat is configured anonymously here; `SubscriptionIdentityLifecycleController`
/// calls `Purchases.logIn`/`logOut` once the Supabase auth state is known
/// (issue #138). Missing keys degrade to a debug log rather than a crash —
/// the app is still usable free-tier without a configured store. Returns
/// whether RevenueCat was configured; that flag guards every SDK call for
/// the rest of the session (#156).
Future<bool> _configureRevenueCat() async {
  final apiKey = revenueCatApiKey(
    platform: defaultTargetPlatform,
    env: dotenv.env,
  );
  if (apiKey == null) {
    debugPrint(
      'RevenueCat not configured (REVENUECAT_IOS_API_KEY/'
      'REVENUECAT_ANDROID_API_KEY missing from .env) — Pro purchases are '
      'unavailable this session.',
    );
    return false;
  }
  await Purchases.configure(PurchasesConfiguration(apiKey));
  return true;
}

class TraviatoApp extends ConsumerWidget {
  const TraviatoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // keepAlive — instantiates the bonus-notification lifecycle loop once
    // at launch (issue #65); it self-manages from here on.
    ref.watch(bonusNotificationsLifecycleControllerProvider);
    // keepAlive — keeps RevenueCat's identified user in step with the
    // signed-in Supabase account for the whole session (issue #138).
    ref.watch(subscriptionIdentityLifecycleControllerProvider);
    // keepAlive — mirrors the language choice to/from the profile on
    // sign-in (#236).
    ref.watch(languageProfileSyncControllerProvider);
    // keepAlive — fills countries for memories and photos saved before
    // #487, once per account after sign-in.
    ref.watch(countryBackfillLifecycleControllerProvider);
    final locale = ref.watch(appLocaleProvider);
    // Serif per UI language (Literata for Russian, #239) — set before the
    // theme and tree build below read it.
    AppTypography.useLocale(locale);
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppTypography.maxTextScale,
        child: GlassSupport(
          isLowMemory: FilmEffectTier.light,
          child: LocaleFade(
            locale: locale,
            child: AuthLinkFailureListener(
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
