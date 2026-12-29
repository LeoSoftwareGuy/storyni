import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../settings/presentation/controllers/app_language_controller.dart';
import '../../domain/analytics_event.dart';
import '../providers/analytics_providers.dart';

part 'analytics_consent_controller.g.dart';

enum AnalyticsConsent {
  /// Signed out, or this build sends no analytics: nothing to ask.
  unavailable,

  /// Reading the answer: the router waits on the splash screen.
  checking,

  /// Never asked on this phone: show the consent screen.
  notAsked,
  allowed,
  declined,
}

/// The one switch for analytics and crash reports (#670): asked once per
/// account on each phone, right after the Storyni Director's screen, and
/// changed in Profile. Nothing is sent unless it says [AnalyticsConsent.allowed].
@Riverpod(keepAlive: true)
class AnalyticsConsentController extends _$AnalyticsConsentController {
  static const _longestCheck = Duration(seconds: 2);

  var _check = 0;
  var _hasSentAppOpened = false;

  @override
  AnalyticsConsent build() {
    final client = ref.watch(analyticsClientProvider);
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    final check = ++_check;
    if (client == null) return AnalyticsConsent.unavailable;
    if (userId == null) {
      unawaited(client.stop());
      return AnalyticsConsent.unavailable;
    }
    unawaited(
      _find(userId).then((found) {
        if (ref.mounted && check == _check) _apply(found, userId);
      }),
    );
    return AnalyticsConsent.checking;
  }

  /// The user's answer, from the screen or Profile. It applies at once.
  void answer({required bool allowed}) {
    final userId = ref.read(authControllerProvider).user?.id;
    if (userId == null || state == AnalyticsConsent.unavailable) return;
    _check++;
    unawaited(_store(userId, allowed: allowed));
    _apply(
      allowed ? AnalyticsConsent.allowed : AnalyticsConsent.declined,
      userId,
    );
  }

  /// Around Delete account: nothing may be sent once the server deletes
  /// what was.
  Future<void> pause() async => ref.read(analyticsClientProvider)?.stop();

  /// The account wasn't deleted after all.
  void resume() {
    final userId = ref.read(authControllerProvider).user?.id;
    if (userId != null) _apply(state, userId);
  }

  void _apply(AnalyticsConsent consent, String userId) {
    state = consent;
    final client = ref.read(analyticsClientProvider);
    if (client == null) return;
    if (consent != AnalyticsConsent.allowed) {
      unawaited(client.stop());
      return;
    }
    unawaited(
      client.start(
        userId: userId,
        language: ref.read(appLocaleProvider).languageCode,
      ),
    );
    if (_hasSentAppOpened) return;
    _hasSentAppOpened = true;
    unawaited(client.capture(AnalyticsEvent.appOpened));
  }

  /// An answer that can't be read counts as no for this start.
  Future<AnalyticsConsent> _find(String userId) async {
    try {
      final allowed = await ref
          .read(analyticsPrefsProvider)
          .consent(userId)
          .timeout(_longestCheck);
      return switch (allowed) {
        null => AnalyticsConsent.notAsked,
        true => AnalyticsConsent.allowed,
        false => AnalyticsConsent.declined,
      };
    } catch (e) {
      debugPrint('reading the analytics answer failed: $e');
      return AnalyticsConsent.declined;
    }
  }

  Future<void> _store(String userId, {required bool allowed}) async {
    try {
      await ref
          .read(analyticsPrefsProvider)
          .setConsent(userId, allowed: allowed);
    } catch (e) {
      debugPrint('storing the analytics answer failed: $e');
    }
  }
}
