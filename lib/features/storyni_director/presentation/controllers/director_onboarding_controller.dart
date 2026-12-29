import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../analytics/domain/analytics_event.dart';
import '../../../analytics/presentation/controllers/analytics_consent_controller.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import 'storyni_director_controller.dart';

part 'director_onboarding_controller.g.dart';

/// Whether the sign-up screen that introduces the Storyni Director is due.
enum DirectorOnboarding {
  /// Finding out: the router waits on the splash screen.
  checking,

  /// Never asked: show it.
  ask,

  /// Asked before (on any device), or it can't be told: go on.
  done,
}

/// Asks each account once (#672, STORYNI-DIRECTOR.md §1). The server's
/// answer says whether it was asked; the phone remembers that, so later
/// starts don't wait. When it can't be read (offline) the app goes on, and
/// the next start checks again.
@Riverpod(keepAlive: true)
class DirectorOnboardingController extends _$DirectorOnboardingController {
  /// The app's start never waits longer.
  static const _longestCheck = Duration(seconds: 5);

  /// Ends in the user id: Delete account clears it.
  static String keyFor(String userId) => 'storyni_director_asked_$userId';

  var _check = 0;

  @override
  DirectorOnboarding build() {
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    final check = ++_check;
    if (userId == null) return DirectorOnboarding.done;
    unawaited(
      _find(userId)
          .timeout(_longestCheck, onTimeout: () => DirectorOnboarding.done)
          .then((found) {
            if (!ref.mounted || check != _check) return;
            state = found;
            if (found == DirectorOnboarding.ask) {
              _analytics.track(AnalyticsEvent.directorOnboardingShown);
            }
          }),
    );
    return DirectorOnboarding.checking;
  }

  AnalyticsConsentController get _analytics =>
      ref.read(analyticsConsentControllerProvider.notifier);

  /// The screen's answer: Turn on or Not now. The app goes on at once.
  void answer({required bool enabled}) {
    final userId = ref.read(authControllerProvider).user?.id;
    if (userId == null) return;
    unawaited(
      ref
          .read(storyniDirectorControllerProvider.notifier)
          .answer(enabled: enabled),
    );
    if (enabled) {
      _analytics.track(AnalyticsEvent.directorTurnedOn, {
        AnalyticsProperty.source: 'onboarding',
      });
    } else {
      _analytics.track(AnalyticsEvent.directorNotNow);
    }
    unawaited(_remember(userId));
    _check++;
    state = DirectorOnboarding.done;
  }

  Future<DirectorOnboarding> _find(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(keyFor(userId)) ?? false) {
        return DirectorOnboarding.done;
      }
    } catch (e) {
      debugPrint('reading whether the director was asked failed: $e');
    }
    try {
      final answer = await ref.read(
        storyniDirectorControllerProvider.future,
      );
      if (answer == null) return DirectorOnboarding.ask;
      await _remember(userId);
    } catch (e) {
      debugPrint('checking the director answer at start failed: $e');
    }
    return DirectorOnboarding.done;
  }

  Future<void> _remember(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyFor(userId), true);
    } catch (e) {
      debugPrint('storing that the director was asked failed: $e');
    }
  }
}
