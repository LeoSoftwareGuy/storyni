import 'package:equatable/equatable.dart';

import '../../controllers/day_range.dart';

/// Which end a handle belongs to.
enum RangeSide { start, end }

/// What the calendar paints while a drag is in progress. Null while idle,
/// when it paints the committed range instead.
class CalendarShown extends Equatable {
  const CalendarShown({this.range, this.showHandles = false, this.active});

  final DayRange? range;

  /// Handles show on an adjusted range, not on one being freshly dragged.
  final bool showHandles;

  /// The handle being dragged: scaled up with a halo on its cap.
  final RangeSide? active;

  @override
  List<Object?> get props => [range, showHandles, active];
}
