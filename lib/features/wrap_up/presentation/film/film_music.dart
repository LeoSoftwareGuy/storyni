import 'dart:async';
import 'dart:math' as math;

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// What a film's music needs from an audio player (#345, shared since
/// #346): a seam so tests drive a fake and a film never depends on a
/// plugin.
abstract interface class FilmMusicPlayer {
  /// Loads the track; throws if it can't.
  Future<void> load();
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> setVolume(double volume);

  /// Plays the track [speed] times as fast, its pitch kept (#557: a film
  /// slower than its track).
  Future<void> setSpeed(double speed);
  Duration get position;
  Future<void> dispose();
}

/// A film's track, played by just_audio from a bundled asset (credits in
/// `assets/audio/CREDITS.md`).
///
/// The audio session is "ambient": the iPhone's silent switch mutes it and
/// it mixes with whatever else is playing instead of stopping it; the
/// player never takes audio focus.
class JustAudioFilmMusicPlayer implements FilmMusicPlayer {
  JustAudioFilmMusicPlayer(this.asset);

  /// Sky Story's track (#345).
  static const skyStoryAsset = 'assets/audio/sky_story_upbeat.m4a';
  static FilmMusicPlayer skyStory() => JustAudioFilmMusicPlayer(skyStoryAsset);

  /// Golden Vows' track (#346).
  static const goldenVowsAsset = 'assets/audio/golden_vows_wedding.m4a';
  static FilmMusicPlayer goldenVows() =>
      JustAudioFilmMusicPlayer(goldenVowsAsset);

  final String asset;
  final _player = AudioPlayer(handleAudioSessionActivation: false);

  @override
  Future<void> load() async {
    await _configureAmbientSession();
    await _player.setAsset(asset);
  }

  @override
  Future<void> play() async {
    // just_audio's play() completes when playback stops; don't wait.
    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  // just_audio keeps the pitch when it changes the speed (iOS and
  // Android).
  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Duration get position => _player.position;

  @override
  Future<void> dispose() => _player.dispose();
}

/// The "ambient" audio session every film's music plays in.
Future<void> _configureAmbientSession() async {
  final session = await AudioSession.instance;
  await session.configure(
    const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.ambient,
      androidAudioAttributes: AndroidAudioAttributes(
        contentType: AndroidAudioContentType.music,
        usage: AndroidAudioUsage.media,
      ),
      androidWillPauseWhenDucked: false,
    ),
  );
}

/// Keeps the music on the film clock: plays from 0 with the film, fades in
/// and out, pauses and resumes with it, starts again when it loops, and
/// pulls the audio back when it drifts. Any failure (no track, a decode
/// error) is logged once and the film goes on silent.
class FilmMusic {
  FilmMusic(this._player, {required this.filmLength, this.speed = 1}) {
    _ready = _load();
  }

  final FilmMusicPlayer _player;

  /// The film's length, s: the fade-out ends here.
  final double filmLength;

  /// The track's speed: film bpm / track bpm (#557), so a film slower than
  /// its track still lands on its beats. Film time t is track time
  /// t · speed.
  final double speed;

  static const fadeIn = 0.4;
  static const fadeOut = 2.5;

  /// How far the audio may wander from the picture before it is pulled
  /// back, and how soon after a seek it may be pulled again.
  static const maxDrift = 0.12;
  static const seekCooldown = 0.5;

  late final Future<void> _ready;
  bool _loaded = false;
  bool _failed = false;
  bool _disposed = false;
  bool _playing = false;
  bool _muted = false;
  double _volume = -1;
  double _lastT = 0;
  double? _lastSeekAt;

  /// The preview's fades (#600): a gain over the film's own volume, and
  /// whether the music keeps playing while the picture holds.
  double _gain = 1;
  bool _fadingOut = false;
  Timer? _fade;

  /// How the preview's music fades when the film freezes, and comes back
  /// when it's unlocked (FILM_PASSES.md §4).
  static const freezeFade = Duration(milliseconds: 600);
  static const thawFade = Duration(milliseconds: 400);

  /// Whether the track failed and the film is silent.
  bool get failed => _failed;

  bool get muted => _muted;
  set muted(bool value) {
    _muted = value;
    _applyVolume(_lastT);
  }

  /// Resolves once the track has loaded (or failed).
  Future<void> get ready => _ready;

  /// The music's loudness at film time [t] (0–1), before muting.
  static double volumeAt(double t, double filmLength) {
    if (t <= 0 || t >= filmLength) return 0;
    final rampIn = (t / fadeIn).clamp(0.0, 1.0);
    final rampOut = ((filmLength - t) / fadeOut).clamp(0.0, 1.0);
    return rampIn < rampOut ? rampIn : rampOut;
  }

  Future<void> _load() async {
    try {
      await _player.load();
      if (speed != 1) await _player.setSpeed(speed);
      _loaded = true;
    } catch (e) {
      _fail('load', e);
    }
  }

  void _fail(String what, Object error) {
    if (_failed) return;
    _failed = true;
    debugPrint('Film music $what failed; the film plays silent: $error');
  }

  /// Called every frame with the film's time [t] and whether it is
  /// running.
  void sync(double t, {required bool running}) {
    if (_disposed || _failed || !_loaded) {
      _lastT = t;
      return;
    }
    final looped = t + 1 < _lastT;
    _lastT = t;
    _applyVolume(t);
    if (!running) {
      // The preview's freeze: the picture holds, the music fades out.
      if (_fadingOut) return;
      if (_playing) {
        _playing = false;
        _guard('pause', _player.pause());
      }
      return;
    }
    if (!_playing || looped) {
      _seekTo(t);
      if (!_playing) {
        _playing = true;
        _guard('play', _player.play());
      }
      return;
    }
    final drift = (_player.position.inMicroseconds / 1e6 / speed - t).abs();
    final cooled =
        _lastSeekAt == null || (t - _lastSeekAt!).abs() >= seekCooldown;
    if (drift > maxDrift && cooled) {
      // Should be rare with one continuous asset (#388): each one is an
      // audible jump, so a device run logs them.
      if (kDebugMode) {
        debugPrint(
          'Film music drifted ${drift.toStringAsFixed(3)} s at '
          '${t.toStringAsFixed(2)} s; seeking back',
        );
      }
      _seekTo(t);
    }
  }

  /// The preview reached its stop (#600): the music fades to silence with
  /// an equal-power curve over [freezeFade] while the picture holds, then
  /// pauses. It plays again with the film, after [thaw].
  void freeze() {
    _fade?.cancel();
    if (_disposed || _failed || !_loaded || !_playing) {
      _gain = 0;
      return;
    }
    _fadingOut = true;
    _runFade(freezeFade, (p) => math.cos(p * math.pi / 2), () {
      _fadingOut = false;
      pause();
    });
  }

  /// The film was unlocked and plays on (#600): the music comes back in
  /// over [thawFade] as the film runs again.
  void thaw() {
    _fade?.cancel();
    _fadingOut = false;
    _gain = 0;
    _runFade(thawFade, (p) => math.sin(p * math.pi / 2), () {});
  }

  void _runFade(
    Duration length,
    double Function(double p) curve,
    void Function() done,
  ) {
    // Timed by the timer's own ticks, so a test's fake clock drives it.
    const tick = Duration(milliseconds: 16);
    var ticks = 0;
    void step() {
      final p = (ticks * tick.inMicroseconds / length.inMicroseconds).clamp(
        0.0,
        1.0,
      );
      _gain = curve(p);
      _applyVolume(_lastT);
      if (p >= 1) {
        _fade?.cancel();
        _fade = null;
        done();
      }
    }

    _fade = Timer.periodic(tick, (_) {
      ticks++;
      step();
    });
    step();
  }

  /// Stops the music until the film runs again (the app was hidden).
  void pause() {
    if (_fadingOut) {
      _fade?.cancel();
      _fade = null;
      _fadingOut = false;
      _gain = 0;
    }
    if (_disposed || _failed || !_loaded || !_playing) return;
    _playing = false;
    _guard('pause', _player.pause());
  }

  void _seekTo(double t) {
    _lastSeekAt = t;
    _guard(
      'seek',
      _player.seek(Duration(microseconds: (t * speed * 1e6).round())),
    );
  }

  void _applyVolume(double t) {
    if (_disposed || _failed || !_loaded) return;
    final volume = _muted ? 0.0 : volumeAt(t, filmLength) * _gain;
    if ((volume - _volume).abs() < 0.01 &&
        !(volume == 0 && _volume != 0) &&
        !(volume == 1 && _volume != 1)) {
      return;
    }
    _volume = volume;
    _guard('volume', _player.setVolume(volume));
  }

  void _guard(String what, Future<void> call) {
    unawaited(call.catchError((Object e) => _fail(what, e)));
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _fade?.cancel();
    try {
      await _player.dispose();
    } catch (e) {
      debugPrint('Film music dispose failed: $e');
    }
  }
}
