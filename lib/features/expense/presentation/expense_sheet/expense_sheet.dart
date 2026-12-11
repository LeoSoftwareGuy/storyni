import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/announce.dart';
import '../../../../core/utils/app_haptics.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/bottom_sheet_chrome.dart';
import '../../../../core/widgets/shake_on_change.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../data/expense_category_prefs.dart';
import '../../domain/entities/expense_amount_input.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/expense_summary_entity.dart';
import '../controllers/expense_list_controller.dart';
import '../mutations/expense_mutations.dart';
import '../providers/expense_providers.dart';
import '../widgets/expense_labels.dart';
import '../widgets/expense_money_format.dart';
import 'amount_display.dart';
import 'category_row.dart';
import 'expense_actions.dart';
import 'expense_day_row.dart';
import 'expense_description_field.dart';
import 'expense_draft.dart';
import 'expense_draft_controller.dart';
import 'expense_header.dart';
import 'expense_keypad.dart';
import 'expense_sheet_result.dart';
import 'memory_switcher.dart';

/// How long the "✓ Added to …" toast stays: on the Expenses screen and, for
/// "Save & add another", inside the sheet (a little shorter).
const expenseToastDuration = Duration(milliseconds: 2600);

/// The New / Edit expense sheet (#516, v2 — `ADD_EXPENSE_V2_CHANGES.md`): an
/// expense is a price, a name, a category and a day; the memory is a small
/// switcher in the header. Price first on the app's own keypad, seven icon
/// buttons in one row, day chips, and a light save. EUR only.
class ExpenseSheet extends ConsumerStatefulWidget {
  const ExpenseSheet({required this.args, super.key});

  final ExpenseSheetArgs args;

  /// Opens the sheet on [initialTripId] (else the memory happening now) —
  /// or, with [editing], on that row. When it closes it says what happened
  /// on the screen below: the "Added to…" toast, or "deleted · Undo".
  static Future<void> show(
    BuildContext context, {
    required List<ExpenseSummaryEntity> trips,
    String? initialTripId,
    ExpenseEntity? editing,
  }) async {
    final container = ProviderScope.containerOf(context);
    final lastCategory = await const ExpenseCategoryPrefs().read();
    if (!context.mounted) return;
    final args = ExpenseSheetArgs(
      trips: trips,
      initialTripId: initialTripId,
      editing: editing,
      lastCategory: lastCategory,
      now: DateTime.now(),
    );
    final result = await showAppBottomSheet<ExpenseSheetResult>(
      context: context,
      // Status bar + 8, r24 corners, a 36 × 4 grabber; it runs to the
      // bottom edge, over the nav bar.
      topGap: 8,
      topRadius: 24,
      grabberWidth: 36,
      // Dragging down asks before throwing a typed amount away — the sheet
      // handles its own drag (on the header), so the route's is off.
      enableDrag: false,
      builder: (_) => ExpenseSheet(args: args),
    );
    if (result == null || !context.mounted) return;
    final l10n = context.l10n;
    switch (result) {
      case ExpenseSheetSaved(
        :final wasEdit,
        :final tripName,
        :final totalCents,
      ):
        showAppSnackbar(
          context,
          wasEdit
              ? l10n.expense_changesSavedToast
              : l10n.expense_addedToast(
                  tripName,
                  formatEuroTotal(totalCents, l10n.localeName),
                ),
          duration: expenseToastDuration,
        );
      case ExpenseSheetDeleted(:final expense):
        showAppSnackbar(
          context,
          l10n.expense_deletedToast(_nameOf(l10n, expense)),
          actionLabel: l10n.expense_undo,
          onAction: () => unawaited(_undoDelete(context, container, expense)),
          duration: const Duration(seconds: 4),
        );
    }
  }

  static String _nameOf(AppLocalizations l10n, ExpenseEntity e) =>
      e.title.trim().isEmpty
      ? expenseCategoryLabel(l10n, e.category)
      : e.title.trim();

  static Future<void> _undoDelete(
    BuildContext context,
    ProviderContainer container,
    ExpenseEntity expense,
  ) async {
    final result = await container
        .read(expenseRepositoryProvider)
        .restoreExpense(expense);
    result.fold(
      (failure) {
        if (!context.mounted) return;
        showErrorSnackbar(
          context,
          message: presentationFailureMessage(failure, context.l10n),
        );
      },
      (restored) => container
          .read(expenseListControllerProvider.notifier)
          .applyExpenseRestored(restored),
    );
  }

  @override
  ConsumerState<ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends ConsumerState<ExpenseSheet>
    with SingleTickerProviderStateMixin {
  /// Short phones (iPhone SE, 667 pt) get the smaller price, keys and gaps.
  static const _compactBelow = 700.0;

  final _descFocus = FocusNode();
  final _desc = TextEditingController();

  /// The price dropping away on save: 260 ms (200 ms fade under reduce
  /// motion).
  late final AnimationController _drop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  late final ExpenseDraft _initial;
  late final Map<String, int> _totals = {
    for (final t in widget.args.trips) t.tripId: t.totalCents,
  };

  var _isSwitching = false;
  var _isSaving = false;
  var _isConfirmingDelete = false;
  var _hasError = false;
  var _errorTrigger = 0;

  /// The "✓ Added to …" toast of "Save & add another", at the sheet's top.
  String? _toast;
  Timer? _toastTimer;

  ExpenseSheetArgs get _args => widget.args;
  ExpenseDraftController get _notifier =>
      ref.read(expenseDraftControllerProvider(_args).notifier);

  @override
  void initState() {
    super.initState();
    _initial = ref.read(expenseDraftControllerProvider(_args));
    _desc.text = _initial.description;
    _descFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _descFocus.dispose();
    _desc.dispose();
    _drop.dispose();
    super.dispose();
  }

  bool _isDirty(ExpenseDraft draft) =>
      draft.isEditing ? draft != _initial : draft.amountText.isNotEmpty;

  // --- input -------------------------------------------------------------

  void _pressKey(String key) {
    if (_isSaving) return;
    if (_notifier.pressKey(key)) AppHaptics.tick();
    if (_hasError) setState(() => _hasError = false);
  }

  void _clearAmount() {
    if (_isSaving) return;
    _notifier.clearAmount();
    AppHaptics.release();
    if (_hasError) setState(() => _hasError = false);
  }

  /// Keyboard Done / Return, or a tap on the price: the phone keyboard goes
  /// and the keypad is back.
  void _dismissKeyboard() => _descFocus.unfocus();

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (_descFocus.hasFocus || _isSaving) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.backspace) {
      _pressKey(ExpenseAmountInput.delete);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      unawaited(_save(another: false));
      return KeyEventResult.handled;
    }
    final ch = event.character;
    if (ch == null) return KeyEventResult.ignored;
    if (RegExp(r'^[0-9]$').hasMatch(ch)) {
      _pressKey(ch);
      return KeyEventResult.handled;
    }
    if (ch == '.' || ch == ',') {
      _pressKey(ExpenseAmountInput.point);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _pickCategory(ExpenseCategory category) {
    _notifier.selectCategory(category);
    AppHaptics.light();
  }

  void _pickTrip(ExpenseSummaryEntity trip) {
    _notifier.selectTrip(trip);
    AppHaptics.release();
    setState(() => _isSwitching = false);
  }

  // --- closing -----------------------------------------------------------

  Future<void> _requestClose() async {
    final draft = ref.read(expenseDraftControllerProvider(_args));
    if (_isSaving) return;
    if (!_isDirty(draft)) {
      Navigator.of(context).pop();
      return;
    }
    final l10n = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.expense_discardTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.expense_discardKeep),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.expense_discardConfirm),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  // --- save --------------------------------------------------------------

  Future<ExpenseEntity?> _write(ExpenseDraft draft) async {
    final title = draft.description.trim();
    final editing = _args.editing;
    try {
      return editing != null
          ? await runUpdateExpense(
              ref: ref,
              before: editing,
              tripId: draft.tripId,
              title: title,
              amountCents: draft.amountCents,
              category: draft.category,
              spentOn: draft.day,
            )
          : await runAddExpense(
              ref: ref,
              tripId: draft.tripId,
              title: title,
              amountCents: draft.amountCents,
              category: draft.category,
              spentOn: draft.day,
            );
    } catch (error) {
      if (mounted) {
        showErrorSnackbar(
          context,
          message: presentationFailureMessage(error, context.l10n),
        );
      }
      return null;
    }
  }

  Future<void> _save({required bool another}) async {
    if (_isSaving) return;
    final draft = ref.read(expenseDraftControllerProvider(_args));
    if (!draft.isValid) {
      setState(() {
        _hasError = true;
        _errorTrigger++;
      });
      AppHaptics.validation();
      announce(context, context.l10n.expense_amountError);
      return;
    }
    final editing = _args.editing;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final shown = _totals[draft.tripId] ?? 0;
    // An edit within the same memory moves the total by the difference.
    final from = editing != null && editing.tripId == draft.tripId
        ? shown - editing.amountCents
        : shown;
    final to = from + draft.amountCents;
    _dismissKeyboard();
    setState(() {
      _isSaving = true;
      _hasError = false;
      _isSwitching = false;
    });

    // The medium haptic at once; the price drops away while the write runs.
    AppHaptics.release();
    _drop.duration = Duration(milliseconds: reduce ? 200 : 260);
    final dropped = _drop.forward(from: 0).orCancel.catchError((_) {});
    final saved =
        (await Future.wait<Object?>([_write(draft), dropped])).first
            as ExpenseEntity?;
    if (!mounted) return;

    if (saved == null) {
      // The write failed: the price comes back, the typed values stay.
      _drop.value = 0;
      setState(() => _isSaving = false);
      return;
    }

    unawaited(const ExpenseCategoryPrefs().write(draft.category));
    // The expense left its old memory when an edit moved it.
    if (editing != null && editing.tripId != draft.tripId) {
      _totals[editing.tripId] =
          (_totals[editing.tripId] ?? 0) - editing.amountCents;
    }
    _totals[draft.tripId] = to;
    final tripName = _notifier.trip?.tripName ?? '';
    final locale = context.l10n.localeName;
    final toast = context.l10n.expense_addedToast(
      tripName,
      formatEuroTotal(to, locale),
    );

    if (another) {
      // Price and name clear; category, day and memory stay.
      _notifier.resetForNext();
      _desc.clear();
      _drop.value = 0;
      setState(() => _isSaving = false);
      _showToast(toast);
    } else {
      Navigator.of(context).pop(
        ExpenseSheetSaved(
          expense: saved,
          tripName: tripName,
          wasEdit: editing != null,
          totalCents: to,
        ),
      );
    }
  }

  void _showToast(String text) {
    _toastTimer?.cancel();
    setState(() => _toast = text);
    announce(context, text);
    _toastTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  Future<void> _delete() async {
    final editing = _args.editing;
    if (editing == null || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await runDeleteExpense(ref: ref, expense: editing);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      showErrorSnackbar(
        context,
        message: presentationFailureMessage(error, context.l10n),
      );
      return;
    }
    AppHaptics.strong();
    if (mounted) {
      Navigator.of(context).pop(ExpenseSheetDeleted(expense: editing));
    }
  }

  // --- build -------------------------------------------------------------

  String _liveSentence(AppLocalizations l10n, ExpenseDraft draft) {
    final trip = _notifier.trip;
    return [
      draft.amountText.isEmpty
          ? l10n.expense_noAmount
          : formatEuroCents(draft.amountCents, l10n.localeName),
      expenseCategoryLabel(l10n, draft.category),
      if (draft.description.trim().isNotEmpty) draft.description.trim(),
      if (trip != null && trip.days.isNotEmpty)
        ExpenseDayRow.semanticLabel(l10n, trip, draft.day, _args.now),
    ].join(', ');
  }

  /// The price as it drops away: translateY 28, scale .92, fade, on
  /// `Cubic(.5, 0, .75, 0)`; under reduce motion only the fade.
  Widget _dropping({required bool reduce, required Widget child}) {
    return AnimatedBuilder(
      animation: _drop,
      child: child,
      builder: (context, child) {
        final t = reduce
            ? _drop.value
            : const Cubic(.5, 0, .75, 0).transform(_drop.value);
        return Opacity(
          opacity: 1 - t,
          child: reduce
              ? child
              : Transform.translate(
                  offset: Offset(0, 28 * t),
                  child: Transform.scale(scale: 1 - .08 * t, child: child),
                ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = ref.watch(expenseDraftControllerProvider(_args));
    ref.listen(expenseDraftControllerProvider(_args), (_, next) {
      if (_desc.text != next.description) _desc.text = next.description;
    });
    final trip = _notifier.trip;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final keyboardOpen = _descFocus.hasFocus;
    final locale = l10n.localeName;
    final editing = _args.editing;
    final today = DateTime(_args.now.year, _args.now.month, _args.now.day);
    final isCompact = MediaQuery.sizeOf(context).height < _compactBelow;
    final side = isCompact ? 18.0 : 22.0;
    // Vertical slack goes into two flexible spacers; these are their floors.
    final topFloor = isCompact ? 8.0 : 16.0;
    final keypadFloor = isCompact ? 6.0 : 14.0;
    Widget padded(Widget child) => Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: child,
    );

    return PopScope(
      canPop: !_isDirty(draft) || _isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestClose());
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: _onKey,
        child: LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            height: constraints.maxHeight,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Column(
                    children: [
                      padded(
                        ExpenseHeader(
                          trip: trip,
                          isEditing: draft.isEditing,
                          isSwitching: _isSwitching,
                          onCancel: () => Navigator.of(context).pop(),
                          onSwitcherTap: () {
                            AppHaptics.light();
                            setState(() => _isSwitching = !_isSwitching);
                          },
                          onDragDown: _requestClose,
                        ),
                      ),
                      SizedBox(height: topFloor),
                      const Expanded(child: SizedBox.shrink()),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _dismissKeyboard,
                        child: _dropping(
                          reduce: reduce,
                          child: ShakeOnChange(
                            trigger: _errorTrigger,
                            child: AmountDisplay(
                              text: draft.amountText,
                              hasError: _hasError,
                              showCaret: !keyboardOpen && !_isSaving,
                              isCompact: isCompact,
                              semanticLabel: l10n.expense_amountLabel,
                              semanticValue: draft.amountText.isEmpty
                                  ? l10n.expense_noAmount
                                  : formatEuroCents(draft.amountCents, locale),
                              onSetText: _notifier.setAmountText,
                            ),
                          ),
                        ),
                      ),
                      // A fixed line, so the error never shifts anything.
                      Semantics(
                        liveRegion: true,
                        child: SizedBox(
                          height: 16,
                          child: Center(
                            child: Text(
                              _hasError ? l10n.expense_amountError : '',
                              style: AppTypography.caption.copyWith(
                                fontSize: 11.5,
                                color: AppColors.accentCoral,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: isCompact ? 4 : 8),
                      padded(
                        _dropping(
                          reduce: reduce,
                          child: ExpenseDescriptionField(
                            controller: _desc,
                            focusNode: _descFocus,
                            hint: l10n.expense_descriptionPlaceholder,
                            semanticLabel: l10n.expense_descriptionSemantic,
                            onChanged: _notifier.setDescription,
                            onDone: _dismissKeyboard,
                          ),
                        ),
                      ),
                      SizedBox(height: isCompact ? 10 : 16),
                      padded(
                        CategoryRow(
                          selected: draft.category,
                          onSelect: _pickCategory,
                        ),
                      ),
                      if (trip != null && trip.days.isNotEmpty) ...[
                        SizedBox(height: isCompact ? 4 : 8),
                        ExpenseDayRow(
                          trip: trip,
                          selected: draft.day,
                          today: today,
                          edgeInset: side,
                          onSelect: (day) {
                            _notifier.selectDay(day);
                            AppHaptics.light();
                          },
                        ),
                      ],
                      const Expanded(child: SizedBox.shrink()),
                      // The phone keyboard replaces the keypad and the save
                      // area while the name has focus.
                      if (!keyboardOpen) ...[
                        SizedBox(height: keypadFloor),
                        padded(
                          ExpenseKeypad(
                            isCompact: isCompact,
                            onKey: _pressKey,
                            onClear: _clearAmount,
                          ),
                        ),
                        SizedBox(height: isCompact ? 6 : 10),
                        padded(
                          ExpenseActions(
                            isEditing: draft.isEditing,
                            isSaving: _isSaving,
                            isConfirmingDelete: _isConfirmingDelete,
                            deleteName: editing == null
                                ? ''
                                : ExpenseSheet._nameOf(l10n, editing),
                            deleteAmount: editing == null
                                ? ''
                                : formatEuroCents(editing.amountCents, locale),
                            onSave: () => unawaited(_save(another: false)),
                            onSaveAndAdd: () => unawaited(_save(another: true)),
                            onAskDelete: () {
                              AppHaptics.release();
                              setState(() => _isConfirmingDelete = true);
                            },
                            onKeep: () =>
                                setState(() => _isConfirmingDelete = false),
                            onDelete: () => unawaited(_delete()),
                          ),
                        ),
                        SizedBox(height: isCompact ? 8 : 12),
                      ],
                    ],
                  ),
                  if (_isSwitching && trip != null)
                    Positioned(
                      left: 14,
                      right: 14,
                      top: 48,
                      child: MemorySwitcher(
                        trips: _args.trips,
                        currentTripId: draft.tripId,
                        now: _args.now,
                        onPick: _pickTrip,
                      ),
                    ),
                  Positioned(
                    left: side,
                    right: side,
                    top: 48,
                    child: IgnorePointer(
                      child: _SheetToast(text: _toast, reduce: reduce),
                    ),
                  ),
                  Semantics(
                    liveRegion: true,
                    label: _liveSentence(l10n, draft),
                    child: const SizedBox(width: 1, height: 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "✓ Added to Thailand escape · total €126.88", at the top of the sheet
/// after "Save & add another" — a fade (and a small rise unless motion is
/// reduced).
class _SheetToast extends StatelessWidget {
  const _SheetToast({required this.text, required this.reduce});

  final String? text;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    final shown = text != null;
    return AnimatedOpacity(
      opacity: shown ? 1 : 0,
      duration: Duration(milliseconds: reduce ? 200 : 160),
      child: AnimatedSlide(
        offset: shown || reduce ? Offset.zero : const Offset(0, -.4),
        duration: Duration(milliseconds: reduce ? 0 : 160),
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.sheetRaised,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.tint(AppColors.success, .5)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Text(
                text ?? '',
                key: const Key('expense-sheet-toast'),
                textAlign: TextAlign.center,
                style: AppTypography.chipLabel.copyWith(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
