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
    this.coverImagePath,
    required this.totalAmount,
    required this.itemCount,
  });

  final String tripId;
  final String tripName;
  final String? place;

  /// Used to compute each expense's "Day N" label in the itemized list.
  final DateTime? startDate;
  final int? durationDays;

  /// `asset:<id>` or a storage path — the memory chip's thumbnail (#516).
  final String? coverImagePath;
  final double totalAmount;
  final int itemCount;

  /// The running total as integer cents (#516).
  int get totalCents => (totalAmount * 100).round();

  /// The memory's last day — null for an undated memory.
  DateTime? get endDate {
    final start = startDate;
    final days = durationDays;
    if (start == null || days == null) return null;
    return DateTime(start.year, start.month, start.day + days - 1);
  }

  /// Every day of the memory (calendar days, midnight) — the day chips.
  /// Empty for an undated memory.
  List<DateTime> get days {
    final start = startDate;
    final days = durationDays;
    if (start == null || days == null || days < 1) return const [];
    return [
      for (var i = 0; i < days; i++)
        DateTime(start.year, start.month, start.day + i),
    ];
  }

  /// Whether [now] (local) falls inside the memory's dates.
  bool isHappeningOn(DateTime now) {
    final start = startDate;
    final end = endDate;
    if (start == null || end == null) return false;
    final today = DateTime(now.year, now.month, now.day);
    return !today.isBefore(DateTime(start.year, start.month, start.day)) &&
        !today.isAfter(end);
  }

  /// 1-based day number of [date] in this memory; null when undated.
  int? dayNumberOf(DateTime date) {
    final start = startDate;
    if (start == null) return null;
    final first = DateTime.utc(start.year, start.month, start.day);
    final day = DateTime.utc(date.year, date.month, date.day);
    return day.difference(first).inDays + 1;
  }

  /// The day Add expense starts on (#516): today when it falls inside the
  /// memory's dates, the first day when the memory is in the future, the
  /// last day when it is in the past. An undated memory starts on today.
  DateTime defaultDay(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final start = startDate;
    final end = endDate;
    if (start == null || end == null) return today;
    if (isHappeningOn(now)) return today;
    return today.isBefore(DateTime(start.year, start.month, start.day))
        ? DateTime(start.year, start.month, start.day)
        : end;
  }

  /// The memory Add expense opens on when none is given (#516): the one
  /// happening now (the latest start if several), else the first of
  /// [trips] — the list is newest first. Null for an empty list.
  static ExpenseSummaryEntity? defaultTrip(
    List<ExpenseSummaryEntity> trips,
    DateTime now,
  ) {
    ExpenseSummaryEntity? best;
    for (final trip in trips) {
      if (!trip.isHappeningOn(now)) continue;
      if (best == null || trip.startDate!.isAfter(best.startDate!)) {
        best = trip;
      }
    }
    return best ?? (trips.isEmpty ? null : trips.first);
  }

  ExpenseSummaryEntity copyWith({
    String? tripName,
    String? place,
    DateTime? startDate,
    int? durationDays,
    String? coverImagePath,
    double? totalAmount,
    int? itemCount,
  }) => ExpenseSummaryEntity(
    tripId: tripId,
    tripName: tripName ?? this.tripName,
    place: place ?? this.place,
    startDate: startDate ?? this.startDate,
    durationDays: durationDays ?? this.durationDays,
    coverImagePath: coverImagePath ?? this.coverImagePath,
    totalAmount: totalAmount ?? this.totalAmount,
    itemCount: itemCount ?? this.itemCount,
  );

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
    coverImagePath,
    totalAmount,
    itemCount,
  ];
}
