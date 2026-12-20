import 'dart:async';

import '../../domain/entities/film_purchase_result.dart';

/// Keeps looking for a purchase's credit while the user is on its preview
/// (#603): Ask to Buy waiting for approval, or charged with the webhook
/// still on its way. Looks after 3, 5 and 8 s, then every 15 s, for up to
/// 10 minutes; [onCredited] once, when it lands. A look that fails is
/// just a miss.
class FilmCreditWatch {
  FilmCreditWatch({
    required Future<FilmPurchaseDone?> Function() check,
    required void Function(FilmPurchaseDone done) onCredited,
    this.first = const [
      Duration(seconds: 3),
      Duration(seconds: 5),
      Duration(seconds: 8),
    ],
    this.every = const Duration(seconds: 15),
    this.giveUpAfter = const Duration(minutes: 10),
  }) : _check = check,
       _onCredited = onCredited;

  final Future<FilmPurchaseDone?> Function() _check;
  final void Function(FilmPurchaseDone done) _onCredited;
  final List<Duration> first;
  final Duration every;
  final Duration giveUpAfter;

  Timer? _timer;
  var _looks = 0;
  var _waited = Duration.zero;
  var _stopped = true;

  bool get isWatching => !_stopped;

  void start() {
    if (!_stopped) return;
    _stopped = false;
    _looks = 0;
    _waited = Duration.zero;
    _schedule();
  }

  void stop() {
    _stopped = true;
    _timer?.cancel();
    _timer = null;
  }

  void _schedule() {
    final next = _looks < first.length ? first[_looks] : every;
    if (_waited + next > giveUpAfter) {
      stop();
      return;
    }
    _timer = Timer(next, () async {
      _waited += next;
      _looks++;
      FilmPurchaseDone? done;
      try {
        done = await _check();
      } on Object {
        done = null;
      }
      if (_stopped) return;
      if (done != null) {
        stop();
        _onCredited(done);
        return;
      }
      _schedule();
    });
  }
}
