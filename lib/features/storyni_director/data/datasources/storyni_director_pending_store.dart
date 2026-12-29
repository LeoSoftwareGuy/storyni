import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/storyni_director_answer.dart';

/// An answer the server doesn't have yet.
class PendingDirectorAnswer extends Equatable {
  const PendingDirectorAnswer({required this.answer, required this.answeredAt});

  final StoryniDirectorAnswer answer;
  final DateTime answeredAt;

  @override
  List<Object?> get props => [answer, answeredAt];
}

/// Keeps a [PendingDirectorAnswer] per account on the phone until it's sent.
/// Also in memory, so a "Turn off" holds for the session even when the
/// phone's storage fails. The key ends in the user id: Delete account
/// clears it.
class StoryniDirectorPendingStore {
  final _memory = <String, PendingDirectorAnswer>{};

  static String keyFor(String userId) => 'storyni_director_pending_$userId';

  Future<PendingDirectorAnswer?> read(String userId) async {
    final kept = _memory[userId];
    if (kept != null) return kept;
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(keyFor(userId));
      if (stored == null) return null;
      final json = jsonDecode(stored) as Map<String, dynamic>;
      return PendingDirectorAnswer(
        answer: StoryniDirectorAnswer(
          enabled: json['enabled'] as bool,
          wordingVersion: json['wording'] as int,
        ),
        answeredAt: DateTime.parse(json['at'] as String),
      );
    } catch (e) {
      debugPrint('reading the pending director answer failed: $e');
      return null;
    }
  }

  Future<void> write(String userId, PendingDirectorAnswer pending) async {
    _memory[userId] = pending;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        keyFor(userId),
        jsonEncode({
          'enabled': pending.answer.enabled,
          'wording': pending.answer.wordingVersion,
          'at': pending.answeredAt.toUtc().toIso8601String(),
        }),
      );
    } catch (e) {
      debugPrint('storing the pending director answer failed: $e');
    }
  }

  Future<void> clear(String userId) async {
    _memory.remove(userId);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(keyFor(userId));
    } catch (e) {
      // Sent once more next time, which changes nothing: the server keeps
      // the newest answer.
      debugPrint('clearing the pending director answer failed: $e');
    }
  }
}
