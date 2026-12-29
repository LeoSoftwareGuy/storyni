import 'package:shared_preferences/shared_preferences.dart';

/// What the phone keeps about analytics (#670). The keys that end in the
/// user id are cleared by Delete account.
class AnalyticsPrefs {
  const AnalyticsPrefs();

  static String consentKey(String userId) => 'analytics_consent_$userId';
  static String idsKey(String userId) => 'analytics_ids_$userId';
  static const _lastIdKey = 'analytics_last_id';

  /// The user's answer; null when never asked on this phone.
  Future<bool?> consent(String userId) async =>
      (await SharedPreferences.getInstance()).getBool(consentKey(userId));

  Future<void> setConsent(String userId, {required bool allowed}) async =>
      (await SharedPreferences.getInstance()).setBool(
        consentKey(userId),
        allowed,
      );

  /// The random PostHog ids this account has sent under from this phone, so
  /// Delete account can delete them.
  Future<List<String>> ids(String userId) async =>
      (await SharedPreferences.getInstance()).getStringList(idsKey(userId)) ??
      const [];

  /// Whether [id] was last used by another account: one since signed out or
  /// deleted. It must not be used for [userId].
  Future<bool> belongsToAnother(String userId, String id) async {
    final last = (await SharedPreferences.getInstance()).getString(_lastIdKey);
    return id == last && !(await ids(userId)).contains(id);
  }

  Future<void> rememberId(String userId, String id) async {
    final prefs = await SharedPreferences.getInstance();
    final known = await ids(userId);
    if (!known.contains(id)) {
      await prefs.setStringList(idsKey(userId), [...known, id]);
    }
    await prefs.setString(_lastIdKey, id);
  }
}
