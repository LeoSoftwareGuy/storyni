import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../trip/presentation/providers/trip_providers.dart';
import '../../data/second_memory_note_prefs.dart';
import '../providers/subscription_providers.dart';

part 'second_memory_note_controller.g.dart';

/// Device prefs for the second-memory card.
@Riverpod(keepAlive: true)
SecondMemoryNotePrefs secondMemoryNotePrefs(Ref ref) =>
    const SecondMemoryNotePrefs();

/// Whether the journal shows the once-only card "Your journal is always
/// free. Next films unlock with a Film pass or Pro." (#600, §8): until it's
/// dismissed, on a journal opened once the user has 2+ memories, unless
/// they're Pro. Any failed read hides it.
@riverpod
class SecondMemoryNoteController extends _$SecondMemoryNoteController {
  @override
  Future<bool> build() async {
    final userId = ref.watch(authControllerProvider).user?.id;
    if (userId == null) return false;
    if (await ref.read(secondMemoryNotePrefsProvider).isSeen(userId)) {
      return false;
    }
    final trips = await ref.read(tripRepositoryProvider).getTripCards();
    final count = trips.fold((_) => 0, (t) => t.length);
    if (count < 2) return false;
    try {
      final plan = await ref.read(filmPlanProvider.future);
      return !plan.isProActive;
    } on Object {
      return false;
    }
  }

  /// "Got it": never again on this device for this account.
  Future<void> dismiss() async {
    state = const AsyncData(false);
    final userId = ref.read(authControllerProvider).user?.id;
    if (userId == null) return;
    await ref.read(secondMemoryNotePrefsProvider).markSeen(userId);
  }
}
