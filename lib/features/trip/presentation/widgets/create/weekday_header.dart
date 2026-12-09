import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';

/// `M T W T F S S` above the calendar, in the locale's week order, with a
/// hairline below. Stays put while the months scroll (spec § 2).
class WeekdayHeader extends StatelessWidget {
  const WeekdayHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final firstDay = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final letters = DateFormat(
      null,
      context.l10n.localeName,
    ).dateSymbols.NARROWWEEKDAYS;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.only(bottom: 6),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.surfaceBorder)),
        ),
        child: Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Text(
                    letters[(firstDay + i) % 7].toUpperCase(),
                    style: AppTypography.mono.copyWith(
                      fontSize: 10,
                      // Sunday and Saturday, wherever the week starts.
                      color: (firstDay + i) % 7 == 0 || (firstDay + i) % 7 == 6
                          ? AppColors.textTertiary
                          : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
