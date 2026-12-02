import 'package:flutter/widgets.dart';

/// Sent up the tree each time a film finishes one pass and starts again
/// (#479) — the films loop forever on `AnimationController.repeat()`, so
/// this is the only "it ended" moment the page gets. The wrap-up page
/// brings its controls back on it.
class FilmLoopNotification extends Notification {
  const FilmLoopNotification();
}

/// Watches a repeating film [controller] and calls [onLoop] when it wraps
/// from its end back to its start.
///
/// Only a jump from the last fifth to the first fifth counts, so a film
/// that restarts from the top mid-way (a new story, `value = 0`) is not
/// mistaken for a finished pass.
class FilmLoopWatcher {
  FilmLoopWatcher(this.controller, this.onLoop) : _last = controller.value {
    controller.addListener(_tick);
  }

  final AnimationController controller;
  final VoidCallback onLoop;
  double _last;

  void _tick() {
    final value = controller.value;
    if (_last > .8 && value < .2) onLoop();
    _last = value;
  }

  void dispose() => controller.removeListener(_tick);
}
