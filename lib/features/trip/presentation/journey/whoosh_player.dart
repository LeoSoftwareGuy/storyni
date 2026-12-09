import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Plays the journey's whoosh. A seam so tests use a fake and the journey
/// never depends on a plugin.
abstract interface class WhooshPlayer {
  /// Plays it once. Never throws: a sound that can't play is just silence.
  Future<void> play();

  Future<void> dispose();
}

/// just_audio playing `assets/sfx/whoosh.m4a` in an "ambient" session: the
/// iPhone's silent switch mutes it, it mixes with other audio and never
/// takes audio focus — "only if system sounds are on" (spec § 5), as far as
/// the platforms let an app know.
class JustAudioWhooshPlayer implements WhooshPlayer {
  static const asset = 'assets/sfx/whoosh.m4a';

  AudioPlayer? _player;
  Future<void>? _loading;

  Future<void> _load() async {
    final session = await AudioSession.instance;
    await session.configure(
      const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.ambient,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.sonification,
          usage: AndroidAudioUsage.assistanceSonification,
        ),
        androidWillPauseWhenDucked: false,
      ),
    );
    final player = AudioPlayer(handleAudioSessionActivation: false);
    _player = player;
    await player.setAsset(asset);
  }

  @override
  Future<void> play() async {
    try {
      await (_loading ??= _load());
      final player = _player;
      if (player == null) return;
      await player.seek(Duration.zero);
      unawaited(player.play());
    } catch (error) {
      debugPrint('Whoosh not played: $error');
    }
  }

  @override
  Future<void> dispose() async => _player?.dispose();
}
