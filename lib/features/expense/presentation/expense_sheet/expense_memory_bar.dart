import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../trip/presentation/widgets/trip_cover_image.dart';
import '../../domain/entities/expense_summary_entity.dart';
import '../widgets/expense_money_format.dart';

/// The memory chip (cover, name, ▼) and, on the right, the memory's running
/// SPENT total (#516). The chip opens and closes the memory switcher.
class ExpenseMemoryBar extends StatelessWidget {
  const ExpenseMemoryBar({
    required this.trip,
    required this.isSwitching,
    required this.onChipTap,
    required this.total,
    super.key,
  });

  final ExpenseSummaryEntity? trip;
  final bool isSwitching;
  final VoidCallback onChipTap;

  /// The animated running total (an [ExpenseTotalText]).
  final Widget total;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = trip?.tripName ?? '';
    return Row(
      children: [
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: Semantics(
              button: true,
              expanded: isSwitching,
              label: l10n.expense_memoryChipLabel(name),
              excludeSemantics: true,
              onTap: onChipTap,
              child: Material(
                color: AppColors.tint(AppColors.background, .6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: isSwitching
                        ? AppColors.tint(AppColors.primary, .55)
                        : AppColors.hairline,
                  ),
                ),
                child: InkWell(
                  key: const Key('expense-memory-chip'),
                  onTap: onChipTap,
                  borderRadius: BorderRadius.circular(14),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: SizedBox(
                              width: 32,
                              height: 32,
                              child: TripCoverImage(
                                imagePath: trip?.coverImagePath,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.chipLabel.copyWith(
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          AnimatedRotation(
                            turns: isSwitching ? .5 : 0,
                            duration: const Duration(milliseconds: 160),
                            child: const Icon(
                              Icons.arrow_drop_down,
                              size: 18,
                              color: AppColors.primaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  l10n.expense_spentLabel.toUpperCase(),
                  style: AppTypography.mono,
                ),
                const SizedBox(height: 2),
                total,
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The running total: `€ 124.50` in Fraunces 19. While a save lands it turns
/// primary, pulses (1 → 1.16 → 1) and counts up; under reduce motion it only
/// crossfades to the new value.
class ExpenseTotalText extends StatelessWidget {
  const ExpenseTotalText({
    required this.cents,
    required this.isLanded,
    required this.scale,
    required this.crossfade,
    super.key,
  });

  final int cents;

  /// The coin has dropped in: the number is primary.
  final bool isLanded;
  final double scale;
  final bool crossfade;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      formatEuroCents(cents, context.l10n.localeName),
      key: ValueKey(cents),
      maxLines: 1,
      style: AppTypography.serif(
        fontSize: 19,
        color: isLanded ? AppColors.primary : AppColors.textPrimary,
      ),
    );
    return Transform.scale(
      scale: scale,
      alignment: Alignment.centerRight,
      child: crossfade
          ? AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: text,
            )
          : text,
    );
  }
}
