import 'package:equatable/equatable.dart';

import '../../domain/entities/expense_amount_input.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/expense_summary_entity.dart';

/// What the Add expense sheet is opened with (#516). Equatable: it keys the
/// draft notifier's family, so a sheet reopened with the same arguments
/// starts from a fresh draft (the provider is auto-disposed).
class ExpenseSheetArgs extends Equatable {
  const ExpenseSheetArgs({
    required this.trips,
    required this.lastCategory,
    required this.now,
    this.initialTripId,
    this.editing,
  });

  final List<ExpenseSummaryEntity> trips;

  /// The memory the sheet was opened from; null picks the one happening now
  /// (see [ExpenseSummaryEntity.defaultTrip]).
  final String? initialTripId;

  /// Set when editing an existing row (opened from an Expenses row).
  final ExpenseEntity? editing;

  /// The category last saved (Food on first use).
  final ExpenseCategory lastCategory;

  /// The local time the sheet opened — "today" for the day default.
  final DateTime now;

  @override
  List<Object?> get props => [
    trips,
    initialTripId,
    editing,
    lastCategory,
    now,
  ];
}

/// The sheet's form state. The amount is the typed string (so `24.5` can
/// show a faint trailing zero) and integer cents once parsed — never a
/// `double`.
class ExpenseDraft extends Equatable {
  const ExpenseDraft({
    required this.amountText,
    required this.category,
    required this.description,
    required this.tripId,
    required this.day,
    this.editingId,
    this.usedSuggestion,
  });

  final String amountText;
  final ExpenseCategory category;
  final String description;
  final String tripId;

  /// Calendar day, midnight.
  final DateTime day;

  /// The row being edited; null for a new expense.
  final String? editingId;

  /// The suggestion chip that filled the description, while the text still
  /// matches it — highlights the chip and the field.
  final String? usedSuggestion;

  bool get isEditing => editingId != null;

  int get amountCents => ExpenseAmountInput.cents(amountText);

  /// Save needs an amount above 0.
  bool get isValid => amountCents > 0;

  ExpenseDraft copyWith({
    String? amountText,
    ExpenseCategory? category,
    String? description,
    String? tripId,
    DateTime? day,
    String? usedSuggestion,
    bool clearUsedSuggestion = false,
  }) => ExpenseDraft(
    amountText: amountText ?? this.amountText,
    category: category ?? this.category,
    description: description ?? this.description,
    tripId: tripId ?? this.tripId,
    day: day ?? this.day,
    editingId: editingId,
    usedSuggestion: clearUsedSuggestion
        ? null
        : (usedSuggestion ?? this.usedSuggestion),
  );

  @override
  List<Object?> get props => [
    amountText,
    category,
    description,
    tripId,
    day,
    editingId,
    usedSuggestion,
  ];
}
