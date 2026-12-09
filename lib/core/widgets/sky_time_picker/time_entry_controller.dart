import 'package:flutter/foundation.dart';

import 'time_minutes.dart';

/// Which segment of the big time is being typed into.
enum TimeSegment { hour, minute }

/// Why a typed value was clamped, for the coral line under the big time.
enum TimeEntryError { hoursMax24, hoursRange12, minutesMax }

/// The state behind the sheet's big time: the minutes, whether the time is
/// untimed, and the typing of one segment. Pure Dart so every rule of spec
/// § 4 is testable without a widget.
class TimeEntryController extends ChangeNotifier {
  TimeEntryController({
    required int? initialMinutes,
    required this.use24h,
    int fallbackMinutes = 720,
  }) : _minutes = initialMinutes == null
           ? fallbackMinutes
           : wrapMinutes(initialMinutes),
       _isNone = initialMinutes == null;

  final bool use24h;

  int _minutes;
  bool _isNone;
  TimeSegment? _editing;
  String _draft = '';
  TimeEntryError? _error;
  var _errorCount = 0;
  var _clampedCount = 0;

  /// The time, kept even while untimed so turning "no time" off restores it.
  int get minutes => _minutes;

  /// The picked time, or null while untimed.
  int? get result => _isNone ? null : _minutes;

  bool get isNone => _isNone;
  TimeSegment? get editing => _editing;
  String get draft => _draft;
  TimeEntryError? get error => _error;

  /// Counts every clamp, so the field can shake each time it happens.
  int get errorCount => _errorCount;

  /// Counts the clamps, for the one heavy haptic each gets (spec § 5).
  int get clampedCount => _clampedCount;

  set isNone(bool value) {
    if (_isNone == value) return;
    _isNone = value;
    _editing = null;
    _draft = '';
    _error = null;
    notifyListeners();
  }

  /// Sets the time from the dial, a quick pick or the keyboard. Any time
  /// input turns "no time" off.
  void setMinutes(int minutes) {
    _minutes = wrapMinutes(minutes);
    _isNone = false;
    _editing = null;
    _draft = '';
    _error = null;
    notifyListeners();
  }

  /// − / +: one minute (or five once held long), wrapping past midnight.
  /// Does nothing while untimed.
  bool step(int delta) {
    _endTyping();
    if (_isNone) {
      notifyListeners();
      return false;
    }
    _minutes = wrapMinutes(_minutes + delta);
    _error = null;
    notifyListeners();
    return true;
  }

  void setPm({required bool pm}) {
    _endTyping();
    if (_isNone) {
      notifyListeners();
      return;
    }
    _minutes = withMeridiem(_minutes, pm: pm);
    notifyListeners();
  }

  /// Starts typing into [segment]. Switching from the other segment while
  /// typing keeps what was half typed there (#531).
  void startEditing(TimeSegment segment) {
    final current = _editing;
    if (current != null && current != segment && _draft.isNotEmpty) {
      _apply(current, _draft);
    } else {
      _error = null;
    }
    _editing = segment;
    _draft = '';
    notifyListeners();
  }

  /// Typing is over — the user left the two segments (a tap elsewhere, the
  /// keyboard dismissed). What was typed counts; nothing moves on (#531).
  void finishTyping() {
    if (_editing == null) return;
    _endTyping();
    notifyListeners();
  }

  /// Another control was used while typing (− / +, AM / PM): what was
  /// typed counts, the pad goes. Doesn't notify.
  void _endTyping() {
    final segment = _editing;
    if (segment == null) return;
    if (_draft.isNotEmpty) _apply(segment, _draft);
    _editing = null;
    _draft = '';
  }

  void cancelEditing() {
    if (_editing == null) return;
    _editing = null;
    _draft = '';
    notifyListeners();
  }

  /// The typed text changed. Keeps digits only, at most two, and commits as
  /// soon as the segment can't take another digit (spec § 4): complete
  /// hours move on to the minutes, complete minutes end the typing (the
  /// number pad goes, #537).
  void changeDraft(String text) {
    final segment = _editing;
    if (segment == null) return;
    final digits = text.replaceAll(RegExp(r'\D'), '');
    _draft = digits.length > 2 ? digits.substring(0, 2) : digits;
    if (_isComplete(segment, _draft)) {
      commit();
    } else {
      notifyListeners();
    }
  }

  /// A number pad key (#537).
  void typeDigit(int digit) {
    if (_editing == null) return;
    changeDraft('$_draft$digit');
  }

  /// The pad's ⌫: drops the last typed digit; with nothing typed in the
  /// minutes, goes back to the hours.
  void backspace() {
    final segment = _editing;
    if (segment == null) return;
    if (_draft.isNotEmpty) {
      _draft = _draft.substring(0, _draft.length - 1);
    } else if (segment == TimeSegment.minute) {
      _editing = TimeSegment.hour;
    } else {
      return;
    }
    _error = null;
    notifyListeners();
  }

  bool _isComplete(TimeSegment segment, String digits) {
    if (digits.length == 2) return true;
    if (digits.length != 1) return false;
    final first = int.parse(digits);
    return switch (segment) {
      TimeSegment.hour => first > (use24h ? 2 : 1),
      TimeSegment.minute => first > 5,
    };
  }

  /// Commits the draft (Enter). Hours move on to minutes; minutes end the
  /// typing. An empty draft just closes the field.
  void commit() {
    final segment = _editing;
    if (segment == null) return;
    if (_draft.isEmpty) {
      cancelEditing();
      return;
    }
    _apply(segment, _draft);
    _draft = '';
    _editing = segment == TimeSegment.hour ? TimeSegment.minute : null;
    notifyListeners();
  }

  /// Puts typed [digits] into [segment], clamping an out-of-range value
  /// with an error. Doesn't notify.
  void _apply(TimeSegment segment, String digits) {
    var value = int.parse(digits);
    TimeEntryError? error;
    switch (segment) {
      case TimeSegment.hour:
        final max = use24h ? 23 : 12;
        final min = use24h ? 0 : 1;
        if (value > max || value < min) {
          error = use24h
              ? TimeEntryError.hoursMax24
              : TimeEntryError.hoursRange12;
          value = value.clamp(min, max);
        }
        _minutes = withTypedHour(_minutes, value, use24h: use24h);
      case TimeSegment.minute:
        if (value > 59) {
          error = TimeEntryError.minutesMax;
          value = 59;
        }
        _minutes = withTypedMinute(_minutes, value);
    }
    _isNone = false;
    _error = error;
    if (error != null) {
      _errorCount++;
      _clampedCount++;
    }
  }
}
