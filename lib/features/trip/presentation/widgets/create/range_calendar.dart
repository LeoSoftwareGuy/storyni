import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/app_haptics.dart';
import '../../controllers/day_range.dart';
import '../../controllers/day_range_format.dart';
import 'calendar_metrics.dart';
import 'calendar_month.dart';
import 'calendar_month_header.dart';
import 'calendar_shown.dart';
import 'drag_range_label.dart';
import 'range_calendar_controller.dart';

/// A continuously scrolling calendar that picks one range of days: press and
/// drag from the first day to the last (a touch rests 220 ms first, a mouse
/// drags at once), tap then tap, or drag a handle on a committed range.
/// Create-memory spec § 3.
///
/// Pointers are read raw (a [Listener]) and the cell under one is found by
/// arithmetic on each month's grid, so a drag never fights the scroll view
/// for the gesture arena and never depends on widgets rebuilt mid-drag.
class RangeCalendar extends StatefulWidget {
  const RangeCalendar({
    required this.start,
    required this.end,
    required this.onChanged,
    this.onPreview,
    this.controller,
    this.today,
    this.headerColor = AppColors.background,
    super.key,
  });

  /// The committed range. A [start] without an [end] is a first tap that is
  /// waiting for its second.
  final DateTime? start;
  final DateTime? end;

  /// A tap or a released drag changed the range. [swapped]: the second tap
  /// came before the first and the two traded places.
  final void Function(DateTime? start, DateTime? end, {bool swapped}) onChanged;

  /// The live range while a drag is in progress; null when it ends.
  final ValueChanged<DayRange?>? onPreview;
  final RangeCalendarController? controller;

  /// Today, for the today mark. Defaults to the clock.
  final DateTime? today;

  /// The sticky month header's background (`background @ .96`).
  final Color headerColor;

  @override
  State<RangeCalendar> createState() => _RangeCalendarState();
}

enum _Mode { idle, pending, selecting, adjusting, scrolling }

class _LabelData {
  const _LabelData(this.pointer, this.range, this.isMouse);

  final Offset pointer;
  final DayRange range;
  final bool isMouse;
}

class _RangeCalendarState extends State<RangeCalendar>
    with SingleTickerProviderStateMixin {
  static const _each = CalendarMetrics.monthsEachSide;

  late final DateTime _today = dayOnly(widget.today ?? DateTime.now());

  /// The first of the month the window of months is centred on.
  late final DateTime _origin = () {
    final anchor = widget.start ?? _today;
    return DateTime.utc(anchor.year, anchor.month);
  }();

  ScrollController? _scroll;
  int _firstDayOfWeek = 0;
  List<double> _tops = const [];

  final _scrollerKey = GlobalKey();
  final _monthKeys = <int, GlobalKey>{};

  /// What the months paint during a drag; null otherwise.
  final _drag = ValueNotifier<CalendarShown?>(null);
  final _scrollLocked = ValueNotifier<bool>(false);
  final _edgeCue = ValueNotifier<int>(0);
  final _label = ValueNotifier<_LabelData?>(null);
  OverlayEntry? _labelEntry;

  late final Ticker _ticker = createTicker(_onTick);
  Duration _lastElapsed = Duration.zero;

  // --- Pointer state ---------------------------------------------------
  final _pointers = <int>{};
  var _mode = _Mode.idle;
  int? _active;
  var _kind = PointerDeviceKind.touch;
  var _down = Offset.zero;
  var _last = Offset.zero;
  DateTime? _downDay;
  DateTime? _lastDay;
  DateTime? _anchor;
  RangeSide? _side;
  RangeSide? _downEnd;
  Timer? _holdTimer;

  bool get _isTouch => _kind == PointerDeviceKind.touch;

  @override
  void initState() {
    super.initState();
    widget.controller?.attach(_scrollToDay);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final firstDay = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    if (_scroll == null || firstDay != _firstDayOfWeek) {
      _firstDayOfWeek = firstDay;
      _tops = _computeTops();
      final offset = _scroll?.hasClients ?? false
          ? _scroll!.offset
          : _tops[_each];
      _scroll?.dispose();
      _scroll = ScrollController(initialScrollOffset: offset);
    }
  }

  @override
  void didUpdateWidget(RangeCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.detach();
      widget.controller?.attach(_scrollToDay);
    }
  }

  @override
  void dispose() {
    widget.controller?.detach();
    _holdTimer?.cancel();
    _ticker.dispose();
    _labelEntry?.remove();
    _labelEntry?.dispose();
    _scroll?.dispose();
    _drag.dispose();
    _scrollLocked.dispose();
    _edgeCue.dispose();
    _label.dispose();
    super.dispose();
  }

  // --- Geometry --------------------------------------------------------

  DateTime _monthAt(int index) =>
      DateTime.utc(_origin.year, _origin.month + (index - _each));

  double _monthHeight(int index) {
    final month = _monthAt(index);
    final rows = monthRowCount(month, monthLead(month, _firstDayOfWeek));
    return CalendarMetrics.headerHeight + rows * CalendarMetrics.rowHeight;
  }

  /// `_tops[i]` is the scroll offset where month `i` starts.
  List<double> _computeTops() {
    final tops = <double>[0];
    for (var i = 0; i <= _each * 2; i++) {
      tops.add(tops.last + _monthHeight(i));
    }
    return tops;
  }

  int _monthIndexAtOffset(double offset) {
    var lo = 0;
    var hi = _each * 2;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if (_tops[mid] <= offset) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  int _indexOfDay(DateTime day) =>
      ((day.year - _origin.year) * 12 + day.month - _origin.month + _each)
          .clamp(0, _each * 2);

  void _scrollToDay(DateTime day) {
    final controller = _scroll;
    if (controller == null || !controller.hasClients) return;
    final index = _indexOfDay(day);
    final month = _monthAt(index);
    final row = (monthLead(month, _firstDayOfWeek) + day.day - 1) ~/ 7;
    final rowTop =
        _tops[index] +
        CalendarMetrics.headerHeight +
        row * CalendarMetrics.rowHeight;
    final position = controller.position;
    final visibleTop = position.pixels + CalendarMetrics.headerClamp;
    final visibleBottom = position.pixels + position.viewportDimension;
    if (rowTop >= visibleTop &&
        rowTop + CalendarMetrics.rowHeight <= visibleBottom) {
      return;
    }
    unawaited(
      controller.animateTo(
        _tops[index].clamp(0, position.maxScrollExtent),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  RenderBox? get _scrollerBox =>
      _scrollerKey.currentContext?.findRenderObject() as RenderBox?;

  /// The day under [global], or null in a gap or off the grids.
  DateTime? _dayAt(Offset global) {
    final scroller = _scrollerBox;
    if (scroller == null || !scroller.attached) return null;
    // The sticky header covers the top of the grid beneath it.
    final top = scroller.localToGlobal(Offset.zero).dy;
    final point = Offset(
      global.dx,
      math.max(global.dy, top + CalendarMetrics.headerClamp),
    );
    for (final entry in _monthKeys.entries) {
      final box = entry.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) continue;
      final local = box.globalToLocal(point);
      if (local.dx < 0 ||
          local.dy < 0 ||
          local.dx >= box.size.width ||
          local.dy >= box.size.height) {
        continue;
      }
      final month = _monthAt(entry.key);
      final lead = monthLead(month, _firstDayOfWeek);
      final col = local.dx ~/ (box.size.width / 7);
      final row = local.dy ~/ CalendarMetrics.rowHeight;
      final dayOfMonth = row * 7 + col - lead + 1;
      final daysInMonth = DateTime.utc(month.year, month.month + 1, 0).day;
      if (dayOfMonth < 1 || dayOfMonth > daysInMonth) return null;
      return DateTime.utc(month.year, month.month, dayOfMonth);
    }
    return null;
  }

  // --- Committed range helpers ----------------------------------------

  DayRange? get _committed => widget.start != null && widget.end != null
      ? DayRange(widget.start!, widget.end!)
      : null;

  /// Which end of the committed range [day] is, if any. A one-day range
  /// adjusts its end.
  RangeSide? _endSideOf(DateTime? day) {
    final range = _committed;
    if (day == null || range == null) return null;
    final n = dayNumber(day);
    if (n == dayNumber(range.end)) return RangeSide.end;
    if (n == dayNumber(range.start)) return RangeSide.start;
    return null;
  }

  // --- Pointer handling ------------------------------------------------

  void _onDown(PointerDownEvent event) {
    _pointers.add(event.pointer);
    if (_pointers.length > 1) {
      // A second finger cancels the gesture; nothing is committed.
      _finish(commit: false);
      _mode = _Mode.idle;
      return;
    }
    _active = event.pointer;
    _kind = event.kind;
    _down = _last = event.position;
    _downDay = _lastDay = _dayAt(event.position);
    _downEnd = _endSideOf(_downDay);
    _mode = _downDay == null ? _Mode.idle : _Mode.pending;
    if (_mode == _Mode.pending && _isTouch) {
      _holdTimer = Timer(CalendarMetrics.holdDuration, _onHold);
    }
  }

  void _onHold() {
    if (_mode != _Mode.pending || _downDay == null) return;
    // A held range end is adjusted, not a new range.
    final side = _downEnd;
    if (side != null) {
      _beginAdjusting(side);
    } else {
      _beginSelecting(_downDay!);
    }
  }

  void _onMove(PointerMoveEvent event) {
    if (event.pointer != _active) return;
    _last = event.position;
    final moved = (event.position - _down).distance;
    switch (_mode) {
      case _Mode.pending:
        final side = _downEnd;
        if (side != null && moved > CalendarMetrics.pointerSlop) {
          _beginAdjusting(side);
        } else if (_isTouch) {
          if (moved > CalendarMetrics.touchSlop) {
            _holdTimer?.cancel();
            _mode = _Mode.scrolling;
          }
        } else if (moved > CalendarMetrics.pointerSlop) {
          _beginSelecting(_downDay!);
        }
      case _Mode.selecting || _Mode.adjusting:
        _update(event.position);
      case _Mode.idle || _Mode.scrolling:
        break;
    }
  }

  void _onUp(PointerUpEvent event) {
    _pointers.remove(event.pointer);
    if (event.pointer != _active) return;
    _active = null;
    _holdTimer?.cancel();
    switch (_mode) {
      case _Mode.selecting || _Mode.adjusting:
        _finish(commit: true);
      case _Mode.pending:
        final day = _downDay;
        if (day != null &&
            (event.position - _down).distance <= CalendarMetrics.touchSlop) {
          _tap(day);
        }
      case _Mode.idle || _Mode.scrolling:
        break;
    }
    _mode = _Mode.idle;
  }

  void _onCancel(PointerCancelEvent event) {
    _pointers.remove(event.pointer);
    if (event.pointer != _active) return;
    _active = null;
    _finish(commit: false);
    _mode = _Mode.idle;
  }

  void _tap(DateTime day) {
    final result = applyDayTap(start: widget.start, end: widget.end, day: day);
    if (result.end == null) {
      AppHaptics.pickUp();
    } else {
      AppHaptics.light();
    }
    widget.onChanged(result.start, result.end, swapped: result.swapped);
  }

  void _nudge(RangeSide side, int days) {
    final range = _committed;
    if (range == null) return;
    final moved = addDays(
      side == RangeSide.start ? range.start : range.end,
      days,
    );
    final next = side == RangeSide.start
        ? DayRange(moved, range.end)
        : DayRange(range.start, moved);
    AppHaptics.light();
    widget.onChanged(next.start, next.end);
  }

  // --- Dragging --------------------------------------------------------

  void _beginSelecting(DateTime day) {
    _mode = _Mode.selecting;
    _anchor = day;
    _side = null;
    _startDrag();
    _lastDay = null;
    _update(_last);
  }

  void _beginAdjusting(RangeSide side) {
    final range = _committed!;
    _mode = _Mode.adjusting;
    _side = side;
    // The dragged end may cross over the other one; the range re-sorts.
    _anchor = side == RangeSide.start ? range.end : range.start;
    _startDrag();
    _lastDay = null;
    _update(_last);
  }

  void _startDrag() {
    _holdTimer?.cancel();
    _scrollLocked.value = true;
    AppHaptics.pickUp();
    _lastElapsed = Duration.zero;
    unawaited(_ticker.start());
    _labelEntry = OverlayEntry(builder: _buildLabel);
    Overlay.of(context, rootOverlay: true).insert(_labelEntry!);
  }

  void _update(Offset position) {
    final anchor = _anchor;
    if (anchor == null) return;
    final day = _dayAt(position) ?? _lastDay ?? anchor;
    final changed = _lastDay == null || dayNumber(day) != dayNumber(_lastDay!);
    if (changed && _lastDay != null) AppHaptics.dayTick();
    _lastDay = day;
    final range = DayRange(anchor, day);
    _drag.value = CalendarShown(
      range: range,
      showHandles: _mode == _Mode.adjusting,
      active: _side,
    );
    _label.value = _LabelData(position, range, !_isTouch);
    if (changed) widget.onPreview?.call(range);
  }

  void _finish({required bool commit}) {
    _holdTimer?.cancel();
    final wasDragging = _mode == _Mode.selecting || _mode == _Mode.adjusting;
    final range = _drag.value?.range;
    if (_ticker.isActive) _ticker.stop();
    _scrollLocked.value = false;
    _edgeCue.value = 0;
    _labelEntry?.remove();
    _labelEntry?.dispose();
    _labelEntry = null;
    _label.value = null;
    _drag.value = null;
    _anchor = null;
    if (wasDragging) widget.onPreview?.call(null);
    if (commit && range != null) {
      AppHaptics.release();
      widget.onChanged(range.start, range.end);
    }
  }

  // --- Auto-scroll -----------------------------------------------------

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    final scroller = _scrollerBox;
    final controller = _scroll;
    if (scroller == null || controller == null || !controller.hasClients) {
      return;
    }
    final top = scroller.localToGlobal(Offset.zero).dy;
    final bottom = top + scroller.size.height;
    const zone = CalendarMetrics.edgeZone;
    var direction = 0;
    var depth = 0.0;
    if (_last.dy < top + zone) {
      direction = -1;
      depth = top + zone - _last.dy;
    } else if (_last.dy > bottom - zone) {
      direction = 1;
      depth = _last.dy - (bottom - zone);
    }
    if (_edgeCue.value != direction) _edgeCue.value = direction;
    if (direction == 0 || dt <= 0) return;
    final p = (depth / CalendarMetrics.edgeFullDepth).clamp(0.0, 1.0);
    final speed =
        CalendarMetrics.scrollMinSpeed +
        (CalendarMetrics.scrollMaxSpeed - CalendarMetrics.scrollMinSpeed) *
            p *
            p;
    final position = controller.position;
    final target = (position.pixels + direction * speed * dt).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == position.pixels) return;
    controller.jumpTo(target);
    // The days moved under a still finger: look again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_mode == _Mode.selecting || _mode == _Mode.adjusting) {
        _update(_last);
      }
    });
  }

  // --- Build -----------------------------------------------------------

  Widget _buildLabel(BuildContext context) {
    final l10n = this.context.l10n;
    return IgnorePointer(
      child: ValueListenableBuilder<_LabelData?>(
        valueListenable: _label,
        builder: (context, data, _) {
          if (data == null) return const SizedBox.shrink();
          return CustomSingleChildLayout(
            delegate: DragLabelLayout(
              pointer: data.pointer,
              isMouse: data.isMouse,
            ),
            child: DragRangeLabel(
              range: formatRangeShort(l10n.localeName, data.range),
              days: l10n.createMemory_daysCount(data.range.lengthInDays),
            ),
          );
        },
      ),
    );
  }

  Widget _month(int index) {
    final key = _monthKeys.putIfAbsent(index, GlobalKey.new);
    return CalendarMonth(
      month: _monthAt(index),
      firstDayOfWeek: _firstDayOfWeek,
      bodyKey: key,
      start: widget.start,
      end: widget.end,
      drag: _drag,
      today: _today,
      onTapDay: _tap,
      onNudge: _nudge,
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.l10n.localeName;
    final scroll = _scroll!;
    return Listener(
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: _onCancel,
      child: Stack(
        key: _scrollerKey,
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: _scrollLocked,
            builder: (context, locked, _) => CustomScrollView(
              controller: scroll,
              physics: locked ? const NeverScrollableScrollPhysics() : null,
              slivers: [
                SliverVariedExtentList.builder(
                  itemCount: _each * 2 + 1,
                  itemExtentBuilder: (index, _) => _monthHeight(index),
                  itemBuilder: (context, index) => _month(index),
                ),
              ],
            ),
          ),
          _StickyHeader(
            controller: scroll,
            tops: _tops,
            indexAt: _monthIndexAtOffset,
            monthAt: _monthAt,
            localeName: locale,
            background: widget.headerColor.withValues(alpha: .96),
          ),
          ValueListenableBuilder<int>(
            valueListenable: _edgeCue,
            builder: (context, cue, _) => cue == 0
                ? const SizedBox.shrink()
                : Positioned(
                    top: cue < 0 ? 0 : null,
                    bottom: cue > 0 ? 0 : null,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(child: _EdgeCue(isTop: cue < 0)),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The month name that sticks to the top of the scroller; the next month's
/// pushes it up as it arrives.
class _StickyHeader extends StatelessWidget {
  const _StickyHeader({
    required this.controller,
    required this.tops,
    required this.indexAt,
    required this.monthAt,
    required this.localeName,
    required this.background,
  });

  final ScrollController controller;
  final List<double> tops;
  final int Function(double offset) indexAt;
  final DateTime Function(int index) monthAt;
  final String localeName;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final offset = controller.hasClients
                ? controller.offset
                : controller.initialScrollOffset;
            final index = indexAt(offset);
            final nextTop = index + 1 < tops.length ? tops[index + 1] : null;
            // How far the next month's header has climbed into this one's.
            final push = nextTop == null
                ? 0.0
                : math.min(
                    0.0,
                    nextTop - offset - CalendarMetrics.headerHeight,
                  );
            return ClipRect(
              child: Transform.translate(
                offset: Offset(0, push),
                child: CalendarMonthHeader(
                  month: monthAt(index),
                  localeName: localeName,
                  background: background,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The glow and arrow at the edge that is auto-scrolling. The arrow pulses
/// (spec § 2.7); under reduce motion it holds still.
class _EdgeCue extends StatefulWidget {
  const _EdgeCue({required this.isTop});

  final bool isTop;

  @override
  State<_EdgeCue> createState() => _EdgeCueState();
}

class _EdgeCueState extends State<_EdgeCue>
    with SingleTickerProviderStateMixin {
  static const _pulse = Duration(milliseconds: 700);
  static const _travel = 3.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _pulse,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTop = widget.isTop;
    return Container(
      height: CalendarMetrics.edgeZone,
      alignment: isTop ? Alignment.topCenter : Alignment.bottomCenter,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: isTop ? Alignment.topCenter : Alignment.bottomCenter,
          end: isTop ? Alignment.bottomCenter : Alignment.topCenter,
          colors: [
            AppColors.tint(AppColors.primary, .28),
            AppColors.tint(AppColors.primary, 0),
          ],
        ),
      ),
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = Curves.easeInOut.transform(_controller.value);
            return Opacity(
              opacity: .45 + .55 * t,
              // Drifts toward the edge it is scrolling to.
              child: Transform.translate(
                offset: Offset(0, (isTop ? -1 : 1) * _travel * t),
                child: child,
              ),
            );
          },
          child: Icon(
            isTop ? Icons.arrow_drop_up : Icons.arrow_drop_down,
            color: AppColors.primaryLight,
          ),
        ),
      ),
    );
  }
}
