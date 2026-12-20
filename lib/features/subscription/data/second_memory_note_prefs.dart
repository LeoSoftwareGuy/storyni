import 'package:shared_preferences/shared_preferences.dart';

/// Device-local record that the second-memory card was dismissed, per
/// account (#600, FILM_PASSES.md §8 `seenSecondMemoryNote`). A reinstall
/// shows it once more, which is harmless.
class SecondMemoryNotePrefs {
  const SecondMemoryNotePrefs();

  static String keyFor(String userId) => 'seen_second_memory_note_$userId';

  /// True when prefs can't be read: the card is a nicety, never a nag.
  Future<bool> isSeen(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(keyFor(userId)) ?? false;
    } catch (_) {
      return true;
    }
  }

  Future<void> markSeen(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyFor(userId), true);
  }
}
