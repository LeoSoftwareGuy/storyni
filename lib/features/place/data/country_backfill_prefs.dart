import 'package:shared_preferences/shared_preferences.dart';

/// Device-local record of which place-list version the country backfill
/// (#487) last finished with, per account — so it runs once per account
/// and again only when the bundled list changes.
class CountryBackfillPrefs {
  const CountryBackfillPrefs();

  static String keyFor(String userId) => 'country_backfill_version_$userId';

  /// 0 when it never ran (or prefs can't be read — it then runs again,
  /// which is harmless: it only fills rows without a country).
  Future<int> doneVersion(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(keyFor(userId)) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> markDone(String userId, int version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(keyFor(userId), version);
  }
}
