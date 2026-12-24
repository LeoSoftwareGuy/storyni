import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../photo/domain/entities/photo_entity.dart';
import 'day_range_hero.dart';
import 'day_tabs.dart';
import 'journal_images.dart';

/// The Journal's days as ONE horizontal row (#576): each day is a column of
/// its balloon cover over its date pill, so the two can never scroll apart
/// (they used to be two lists of different item widths, which can't be kept
/// aligned). The selected day is centred; a future day is locked (#118).
class DayStrip extends StatefulWidget {
  const DayStrip({
    required this.days,
    required this.selectedDay,
    required this.thumbnailForDay,
    required this.onSelect,
    required this.isDayLocked,
    this.isDayEmpty,
    super.key,
  });

  final List<DateTime> days;
  final DateTime selectedDay;
  final PhotoEntity? Function(DateTime day) thumbnailForDay;
  final ValueChanged<DateTime> onSelect;
  final bool Function(DateTime day) isDayLocked;

  /// Drives the empty-day dot (#140); optional.
  final bool Function(DateTime day)? isDayEmpty;

  @override
  State<DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<DayStrip> {
  static const _heroHeight = 110.0;
  final _selectedKey = GlobalKey();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _centre(animate: false),
    );
  }

  @override
  void didUpdateWidget(DayStrip old) {
    super.didUpdateWidget(old);
    if (!_sameDate(old.selectedDay, widget.selectedDay)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _centre());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Centres the selected day in this row only. Never
  /// `Scrollable.ensureVisible`: it scrolls every scrollable above too, so
  /// the strip, rebuilt as it scrolled back into the Journal's list, pulled
  /// the whole page back up to it (#613).
  void _centre({bool animate = true}) {
    final box = _selectedKey.currentContext?.findRenderObject();
    if (!mounted || box == null || !_scroll.hasClients) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;
    final position = _scroll.position;
    final target = viewport
        .getOffsetToReveal(box, 0.5)
        .offset
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (!animate || MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
    } else {
      unawaited(
        _scroll.animateTo(
          target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < widget.days.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            _dayColumn(context, i),
          ],
        ],
      ),
    );
  }

  Widget _dayColumn(BuildContext context, int index) {
    final day = widget.days[index];
    final isSelected = _sameDate(day, widget.selectedDay);
    final isLocked = widget.isDayLocked(day);
    void onTap() => isLocked
        ? showAppSnackbar(context, context.l10n.journal_dayNotYet)
        : widget.onSelect(day);
    return Column(
      key: isSelected ? _selectedKey : null,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _heroHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              DayHeroTile(
                key: Key('journal-day-hero-${day.toIso8601String()}'),
                imagePath: JournalImages.forDayIndex(index),
                isSelected: isSelected,
                isLocked: isLocked,
                onTap: onTap,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.base),
        DayTabChip(
          key: Key('journal-day-tab-${day.toIso8601String()}'),
          day: day,
          isSelected: isSelected,
          isLocked: isLocked,
          isEmpty: !isLocked && (widget.isDayEmpty?.call(day) ?? false),
          thumbnail: widget.thumbnailForDay(day),
          onTap: onTap,
        ),
      ],
    );
  }
}

bool _sameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
