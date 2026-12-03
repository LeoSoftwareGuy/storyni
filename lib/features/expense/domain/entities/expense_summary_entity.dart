import 'package:equatable/equatable.dart';

/// One row of the "Your spending" list — one trip's spend summary, merging
/// `trip_card_view` (name/place/duration/total) with `expense_summary_view`
/// (item count) for that trip.
class ExpenseSummaryEntity extends Equatable {
  const ExpenseSummaryEntity({
    required this.tripId,
    required this.tripName,
    this.place,
    this.startDate,
    this.durationDays,
    required this.totalAmount,
    required this.itemCount,
  });

  final String tripId;
  final String tripName;
  final String? place;

  /// Used to compute each expense's "Day N" label in the itemized list.
  final DateTime? startDate;
  final int? durationDays;
  final double totalAmount;
  final int itemCount;

  /// The memory's last day — null for an undated memory.
  DateTime? get endDate {
    final start = startDate;
    final days = durationDays;
    if (start == null || days == null) return null;
    return DateTime(start.year, start.month, start.day + days - 1);
  }

  /// The date Add expense starts on for this memory (#486): today while the
  /// memory is happening, else its first day (past or upcoming). An undated
  /// memory starts on today.
  DateTime defaultSpentOn(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final start = startDate;
    final end = endDate;
    if (start == null || end == null) return today;
    final first = DateTime(start.year, start.month, start.day);
    final isHappening = !today.isBefore(first) && !today.isAfter(end);
    return isHappening ? today : first;
  }

  /// Total spent per day of the trip — null when the trip has no duration
  /// (undated memory) or no expenses yet.
  double? get perDay =>
      (durationDays == null || durationDays == 0 || totalAmount == 0)
      ? null
      : totalAmount / durationDays!;

  @override
  List<Object?> get props => [
    tripId,
    tripName,
    place,
    startDate,
    durationDays,
    totalAmount,
    itemCount,
  ];
}
