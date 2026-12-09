/// Sizes of the range calendar (create-memory spec § 2).
abstract final class CalendarMetrics {
  /// The month name above each month.
  static const headerHeight = 36.0;

  /// One week row: a 46 px cell plus the 2 px gap.
  static const rowHeight = 48.0;

  /// The circle behind a day number.
  static const capSize = 40.0;

  /// The soft band between the two ends, inset from the row's top and
  /// bottom by 5 px (of the 46 px cell).
  static const bandHeight = 36.0;

  /// Where the band's open ends round off.
  static const bandRadius = 18.0;

  /// A finger moving further than this before the hold is a scroll.
  static const touchSlop = 8.0;

  /// A mouse moving further than this starts a drag; so does a touch on a
  /// range end.
  static const pointerSlop = 4.0;

  /// A touch must rest this long on a day before a drag starts.
  static const holdDuration = Duration(milliseconds: 220);

  /// Auto-scroll zones sit this far inside the scroller's edges.
  static const edgeZone = 44.0;

  /// Depth into the zone (and past it) at which auto-scroll tops out.
  static const edgeFullDepth = 88.0;

  /// Auto-scroll speed in px/s: `min + (max - min) * p²`.
  static const scrollMinSpeed = 120.0;
  static const scrollMaxSpeed = 1100.0;

  /// Hit-testing ignores this much of the top — the sticky month header.
  static const headerClamp = 40.0;

  /// How far above the touch point the floating label's bottom edge sits.
  static const labelLiftTouch = 78.0;
  static const labelLiftMouse = 52.0;

  /// Months built each side of the anchor month (15 years).
  static const monthsEachSide = 180;
}
