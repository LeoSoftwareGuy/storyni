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
import '../../domain/entities/expense_suggestion.dart';
import '../../domain/entities/expense_summary_entity.dart';
import '../controllers/expense_list_controller.dart';
import '../mutations/expense_mutations.dart';
import '../providers/expense_providers.dart';
import '../widgets/expense_labels.dart';
import '../widgets/expense_money_format.dart';
import 'amount_display.dart';
import 'category_grid.dart';
import 'coin_flight.dart';
import 'expense_actions.dart';
import 'expense_day_row.dart';
import 'expense_description_field.dart';
import 'expense_draft.dart';
import 'expense_draft_controller.dart';
import 'expense_keypad.dart';
import 'expense_memory_bar.dart';
import 'expense_sheet_header.dart';
import 'expense_sheet_result.dart';
import 'expense_suggestion_row.dart';
import 'memory_switcher.dart';
import 'saving_amount.dart';

/// The New / Edit expense sheet (#516, `ADD_EXPENSE_SPEC.md`): amount first
/// on the app's own keypad, seven category tiles, suggestions from this
/// memory, day chips and a rewarding save. EUR only.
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
      // Dragging down asks before throwing a typed amount away — the sheet
      // handles its own drag (on the header), so the route's is off.
      enableDrag: false,
      builder: (_) => ExpenseSheet(args: args),
    );
    if (result == null || !context.mounted) return;
    final l10n = context.l10n;
    switch (result) {
      case ExpenseSheetSaved(:final wasEdit, :final tripName):
        showAppSnackbar(
          context,
          wasEdit
              ? l10n.expense_changesSavedToast
              : l10n.expense_addedToast(tripName),
        );
      case ExpenseSheetDeleted(:final expense):
        showAppSnackbar(
          context,
          l10n.expense_deletedToast(_nameOf(l10n, expense)),
          actionLabel: l10n.expense_undo,
          onAction: () => unawaited(_undoDelete(context, container, expense)),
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
        .restoreExpense(expense.id);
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
    with TickerProviderStateMixin {
  final _stackKey = GlobalKey();
  final _amountKey = GlobalKey();
  final _totalKey = GlobalKey();
  final _descFocus = FocusNode();
  final _desc = TextEditingController();

  /// 740 ms: the coin's flight, and the amount's shrink in its first 220.
  late final AnimationController _coin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: expenseCoinFlightMs),
  );

  /// 380 ms: the total's count-up and pulse, started when the coin lands.
  late final AnimationController _count = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  late final Animation<double> _pulse =
      TweenSequence<double>([
        TweenSequenceItem(tween: Tween(begin: 1, end: 1.16), weight: 35),
        TweenSequenceItem(tween: Tween(begin: 1.16, end: 1), weight: 65),
      ]).animate(
        CurvedAnimation(parent: _count, curve: const Cubic(.2, .8, .2, 1)),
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
  var _popTrigger = 0;
  var _added = 0;

  /// While a save lands: the total moves [_landFrom] → [_landTo], counting
  /// up once the coin has dropped in ([_hasLanded]).
  int? _landFrom;
  int? _landTo;
  var _hasLanded = false;
  var _coinFrom = Offset.zero;
  var _coinTo = Offset.zero;
  var _showCoin = false;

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
    _descFocus.dispose();
    _desc.dispose();
    _coin.dispose();
    _count.dispose();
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
    setState(() => _popTrigger++);
  }

  void _useSuggestion(ExpenseSuggestion suggestion) {
    _notifier.useSuggestion(suggestion);
    AppHaptics.light();
    setState(() => _popTrigger++);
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

  Offset _centreOf(GlobalKey key) {
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (stack == null || box == null) return Offset.zero;
    return stack.globalToLocal(box.localToGlobal(box.size.center(Offset.zero)));
  }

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
    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _hasError = false;
      _isSwitching = false;
      _landFrom = shown;
      _landTo = to;
      _hasLanded = false;
    });

    // Optimistic: the animation plays while the write runs.
    final write = _write(draft);
    if (reduce) {
      setState(() {
        _hasLanded = true;
        _landFrom = to;
      });
      AppHaptics.release();
      await Future<void>.delayed(const Duration(milliseconds: 350));
    } else {
      // A soft clink, if the system lets apps play its sounds; never an
      // error when it can't.
      unawaited(SystemSound.play(SystemSoundType.click).catchError((_) {}));
      setState(() {
        _coinFrom = _centreOf(_amountKey);
        _coinTo = _centreOf(_totalKey);
        _showCoin = true;
      });
      unawaited(_coin.forward(from: 0));
      await Future<void>.delayed(const Duration(milliseconds: 560));
      if (!mounted) return;
      AppHaptics.release();
      setState(() => _hasLanded = true);
      unawaited(_count.forward(from: 0));
      await Future<void>.delayed(Duration(milliseconds: another ? 490 : 590));
    }
    final saved = await write;
    if (!mounted) return;

    if (saved == null) {
      // The write failed: the total goes back, the typed values stay.
      _coin.reset();
      _count.reset();
      setState(() {
        _isSaving = false;
        _showCoin = false;
        _landFrom = null;
        _landTo = null;
        _hasLanded = false;
      });
      return;
    }

    unawaited(const ExpenseCategoryPrefs().write(draft.category));
    // The expense left its old memory when an edit moved it.
    if (editing != null && editing.tripId != draft.tripId) {
      _totals[editing.tripId] =
          (_totals[editing.tripId] ?? 0) - editing.amountCents;
    }
    _totals[draft.tripId] = to;
    ref.invalidate(expenseSuggestionsProvider(draft.tripId));
    final tripName = _notifier.trip?.tripName ?? '';

    if (another) {
      _coin.reset();
      _count.reset();
      _notifier.resetForNext();
      _desc.clear();
      AppHaptics.light();
      setState(() {
        _isSaving = false;
        _showCoin = false;
        _landFrom = null;
        _landTo = null;
        _hasLanded = false;
        _added++;
      });
      announce(
        context,
        context.l10n.expense_savedAnnounce(
          formatEuroCents(draft.amountCents, context.l10n.localeName),
          tripName,
        ),
      );
    } else {
      Navigator.of(context).pop(
        ExpenseSheetSaved(
          expense: saved,
          tripName: tripName,
          wasEdit: editing != null,
        ),
      );
    }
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

  int _shownTotal(ExpenseDraft draft) {
    final base = _totals[draft.tripId] ?? _notifier.trip?.totalCents ?? 0;
    final from = _landFrom;
    final to = _landTo;
    if (from == null || to == null || !_hasLanded) return from ?? base;
    if (MediaQuery.disableAnimationsOf(context)) return to;
    final t = Curves.easeOutCubic.transform(_count.value);
    return from + ((to - from) * t).round();
  }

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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = ref.watch(expenseDraftControllerProvider(_args));
    ref.listen(expenseDraftControllerProvider(_args), (_, next) {
      if (_desc.text != next.description) _desc.text = next.description;
    });
    final trip = _notifier.trip;
    final suggestions = draft.tripId.isEmpty
        ? const <ExpenseSuggestion>[]
        : ref.watch(expenseSuggestionsProvider(draft.tripId)).value ??
              const <ExpenseSuggestion>[];
    final reduce = MediaQuery.disableAnimationsOf(context);
    final keyboardOpen = _descFocus.hasFocus;
    final locale = l10n.localeName;
    final editing = _args.editing;
    final today = DateTime(_args.now.year, _args.now.month, _args.now.day);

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
                key: _stackKey,
                clipBehavior: Clip.none,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Column(
                      children: [
                        ExpenseSheetHeader(
                          title: draft.isEditing
                              ? l10n.expense_editExpense
                              : (_added > 0
                                    ? l10n.expense_newExpenseAdded(_added)
                                    : l10n.expense_newExpense),
                          showDelete: draft.isEditing,
                          onCancel: () => Navigator.of(context).pop(),
                          onDelete: () {
                            AppHaptics.release();
                            setState(() => _isConfirmingDelete = true);
                          },
                          onDragDown: _requestClose,
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 6),
                                ExpenseMemoryBar(
                                  trip: trip,
                                  isSwitching: _isSwitching,
                                  onChipTap: () {
                                    AppHaptics.light();
                                    setState(
                                      () => _isSwitching = !_isSwitching,
                                    );
                                  },
                                  total: AnimatedBuilder(
                                    animation: _count,
                                    builder: (context, _) => KeyedSubtree(
                                      key: _totalKey,
                                      child: ExpenseTotalText(
                                        cents: _shownTotal(draft),
                                        isLanded: _hasLanded,
                                        scale: reduce ? 1 : _pulse.value,
                                        crossfade: reduce,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => FocusScope.of(context).unfocus(),
                                  child: ShakeOnChange(
                                    trigger: _errorTrigger,
                                    child: SavingAmount(
                                      coin: _coin,
                                      isSaving: _isSaving,
                                      reduce: reduce,
                                      child: KeyedSubtree(
                                        key: _amountKey,
                                        child: AmountDisplay(
                                          text: draft.amountText,
                                          hasError: _hasError,
                                          showCaret:
                                              !keyboardOpen && !_isSaving,
                                          semanticLabel:
                                              l10n.expense_amountLabel,
                                          semanticValue:
                                              draft.amountText.isEmpty
                                              ? l10n.expense_noAmount
                                              : formatEuroCents(
                                                  draft.amountCents,
                                                  locale,
                                                ),
                                          onSetText: _notifier.setAmountText,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Semantics(
                                  liveRegion: true,
                                  child: SizedBox(
                                    height: 16,
                                    child: Center(
                                      child: Text(
                                        _hasError
                                            ? l10n.expense_amountError
                                            : '',
                                        style: AppTypography.caption.copyWith(
                                          fontSize: 11.5,
                                          color: AppColors.accentCoral,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ExpenseDescriptionField(
                                  controller: _desc,
                                  focusNode: _descFocus,
                                  isHighlighted: draft.usedSuggestion != null,
                                  hint: l10n.expense_descriptionPlaceholder,
                                  semanticLabel:
                                      l10n.expense_descriptionSemantic,
                                  onChanged: _notifier.setDescription,
                                ),
                                if (suggestions.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: ExpenseSuggestionRow(
                                      suggestions: suggestions,
                                      used: draft.usedSuggestion,
                                      onUse: _useSuggestion,
                                    ),
                                  ),
                                const SizedBox(height: 10),
                                Text(
                                  l10n.expense_categoryHeader.toUpperCase(),
                                  style: AppTypography.mono,
                                ),
                                const SizedBox(height: 7),
                                CategoryGrid(
                                  selected: draft.category,
                                  onSelect: _pickCategory,
                                  popTrigger: _popTrigger,
                                ),
                                if (trip != null && trip.days.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  ExpenseDayRow(
                                    trip: trip,
                                    selected: draft.day,
                                    today: today,
                                    onSelect: (day) {
                                      _notifier.selectDay(day);
                                      AppHaptics.light();
                                    },
                                  ),
                                ],
                                const SizedBox(height: 10),
                              ],
                            ),
                          ),
                        ),
                        // The keypad gives way to the system keyboard while
                        // the description has focus.
                        AnimatedSize(
                          duration: reduce
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          curve: const Cubic(.2, .8, .2, 1),
                          alignment: Alignment.topCenter,
                          child: keyboardOpen
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: ExpenseKeypad(
                                    onKey: _pressKey,
                                    onClear: _clearAmount,
                                  ),
                                ),
                        ),
                        Padding(
                          padding: EdgeInsets.only(
                            bottom: keyboardOpen ? 10 : 28,
                          ),
                          child: ExpenseActions(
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
                      ],
                    ),
                  ),
                  if (_isSwitching && trip != null)
                    Positioned(
                      left: 14,
                      right: 14,
                      top: 98,
                      child: MemorySwitcher(
                        trips: _args.trips,
                        currentTripId: draft.tripId,
                        totalsCents: _totals,
                        now: _args.now,
                        onPick: _pickTrip,
                      ),
                    ),
                  if (_showCoin)
                    CoinFlight(progress: _coin, from: _coinFrom, to: _coinTo),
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
