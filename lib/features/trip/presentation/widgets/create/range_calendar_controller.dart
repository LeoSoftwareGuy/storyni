/// Lets the Dates step ask its calendar to scroll — after a quick pick
/// moves the range, so the start row stays in view.
class RangeCalendarController {
  void Function(DateTime day)? _scrollToDay;

  /// Scrolls so [day]'s week is visible. A no-op while detached.
  void scrollToDay(DateTime day) => _scrollToDay?.call(day);

  // ignore: use_setters_to_change_properties
  void attach(void Function(DateTime day) scrollToDay) {
    _scrollToDay = scrollToDay;
  }

  void detach() => _scrollToDay = null;
}
