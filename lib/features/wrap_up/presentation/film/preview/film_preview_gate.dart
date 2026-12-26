import 'dart:async';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import '../film_music.dart';

/// A locked memory's film plays as a preview (#600, docs/design/
/// film-passes/FILM_PASSES.md §4): to the end of chapter 1, where the
/// picture holds and the music fades out; once unlocked it plays on from
/// there, and chapter 2 begins.
///
/// The page owns one gate for the film; whichever template plays it
/// attaches its clock, its stop ([FilmPreviewCut]) and its music. Every
/// tick past the stop is pulled back to it while the film is locked, so
/// a replay, a resumed clock or a scrub never gets further (§4: "clamped
/// there"). An unlocked film's gate does nothing.
///
/// It also holds the film on its first frame while the building screen is
/// up (#618, BALLOON-LOADING.md §2.5): with [holdStart], the first tick of
/// the attached clock (the template starts it once its photos are in)
/// marks [firstFrameReady] and parks the film at 0 with its music silent,
/// until [releaseStart] after the lift-off.
class FilmPreviewGate extends ChangeNotifier {
  FilmPreviewGate({required bool isPreview, bool holdStart = false})
    : _isPreview = isPreview,
      _holding = holdStart;

  bool _isPreview;
  bool _holding;
  bool _firstFrameReady = false;
  bool _unlocked = false;
  bool _reached = false;
  AnimationController? _controller;
  FilmMusic? _music;
  double _total = 0;
  double _stopAt = 0;

  /// Whether the film still stops at the end of chapter 1.
  bool get isPreview => _isPreview;

  /// Whether the film is held on its first frame (building screen up).
  bool get isHoldingStart => _holding;

  /// Whether the playing template has its first frame ready: its clock
  /// started, so its photos are in.
  bool get firstFrameReady => _firstFrameReady;

  /// Whether the preview is holding at its stop (the end card shows).
  bool get reached => _reached;

  /// The film's time where the preview stops, s.
  double get stopAt => _stopAt;

  /// The film's running time after the stop, s: the end card's "52 more
  /// seconds".
  double get remainingSeconds => (_total - _stopAt).clamp(0.0, _total);

  /// The playing template's clock ([controller] runs 0–1 over [total] s),
  /// its preview stop and its music. A template that takes over (Sky
  /// Story after another film failed) attaches its own, from its top.
  void attach({
    required AnimationController controller,
    required double total,
    required double stopAt,
    FilmMusic? music,
  }) {
    _controller?.removeListener(_check);
    _controller = controller;
    _total = total;
    _stopAt = stopAt;
    _music = music;
    controller.addListener(_check);
    // A template taking over shows its own first frame.
    final wasReady = _firstFrameReady;
    if (_holding) _firstFrameReady = false;
    if (_reached || wasReady != _firstFrameReady) {
      _reached = false;
      notifyListeners();
    }
    _check();
  }

  /// The building screen is gone: the held film plays from its first
  /// frame (unless it hasn't one yet: it then plays as soon as it starts).
  void releaseStart() {
    if (!_holding) return;
    _holding = false;
    final c = _controller;
    if (_firstFrameReady && c != null && !c.isAnimating) {
      unawaited(c.repeat());
    }
  }

  /// Parks a started clock at 0 while the building screen is up.
  bool _holdFirstFrame(AnimationController c) {
    if (!_holding) return false;
    if (!c.isAnimating) return true;
    c.stop();
    if (c.value != 0) c.value = 0;
    if (!_firstFrameReady) {
      _firstFrameReady = true;
      notifyListeners();
    }
    return true;
  }

  /// [music] replaced the attached template's track (a restart).
  void attachMusic(FilmMusic? music) => _music = music;

  /// The template stops playing (it's disposed or replaced).
  void detach(AnimationController controller) {
    if (_controller != controller) return;
    controller.removeListener(_check);
    _controller = null;
    _music = null;
  }

  void _check() {
    final c = _controller;
    if (c == null || _holdFirstFrame(c)) return;
    if (!_isPreview || _total <= 0) return;
    if (c.value * _total < _stopAt - 1e-6) return;
    // Marked first: setting the value below runs the clock's listeners
    // again, this one and the music's sync. The music starts its fade
    // first, so that sync doesn't cut it off.
    final first = !_reached;
    _reached = true;
    if (first) _music?.freeze();
    if (c.isAnimating) c.stop();
    final hold = (_stopAt / _total).clamp(0.0, 1.0);
    if ((c.value - hold).abs() > 1e-9) c.value = hold;
    if (first) notifyListeners();
  }

  /// What start_film answered as the film started (#600): full unlocks
  /// it (the first free film, Pro); a preview makes it stop at chapter 1's
  /// end unless it was unlocked here already.
  void confirm({required bool isFull}) {
    if (isFull) {
      unlock();
      return;
    }
    if (_isPreview || _unlocked) return;
    _isPreview = true;
    notifyListeners();
    _check();
  }

  /// The film was unlocked (a pass, Pro): it plays on from the stop, the
  /// music comes back in, and the gate never stops it again.
  void unlock() {
    _unlocked = true;
    if (!_isPreview) return;
    _isPreview = false;
    final wasHeld = _reached;
    _reached = false;
    if (wasHeld) {
      _music?.thaw();
      _controller?.repeat();
    }
    notifyListeners();
  }

  bool _paused = false;

  /// Whether the film is held for Save video ([pause]).
  bool get isPaused => _paused;

  /// Save video (#617): the film holds still behind the saving sheet and
  /// its music fades out, until [resume]. The export paints its own frames,
  /// so the film on screen spends nothing meanwhile.
  void pause() {
    final c = _controller;
    if (_paused || c == null || !c.isAnimating) return;
    _paused = true;
    c.stop();
    _music?.freeze();
  }

  /// The saving sheet closed: the film plays on from where it held, unless
  /// something else holds it (a preview's stop, the building screen).
  void resume() {
    if (!_paused) return;
    _paused = false;
    final c = _controller;
    if (c == null || _reached || _holding) return;
    _music?.thaw();
    unawaited(c.repeat());
  }

  @override
  void dispose() {
    _controller?.removeListener(_check);
    _controller = null;
    super.dispose();
  }
}
