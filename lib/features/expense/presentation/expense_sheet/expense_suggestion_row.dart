import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/expense_suggestion.dart';
import '../widgets/expense_category_style.dart';
import '../widgets/expense_labels.dart';

/// Chips from this memory's earlier expenses (#516): a tap fills the
/// description and its category. Toggle buttons for screen readers.
class ExpenseSuggestionRow extends StatelessWidget {
  const ExpenseSuggestionRow({
    required this.suggestions,
    required this.used,
    required this.onUse,
    super.key,
  });

  final List<ExpenseSuggestion> suggestions;

  /// The description a chip filled in, while the field still says it.
  final String? used;
  final ValueChanged<ExpenseSuggestion> onUse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      container: true,
      label: l10n.expense_suggestionsGroup,
      child: SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: suggestions.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (context, i) {
            final s = suggestions[i];
            final isOn = used == s.description;
            return Center(
              child: Semantics(
                button: true,
                toggled: isOn,
                label: l10n.expense_useSuggestion(
                  s.description,
                  expenseCategoryLabel(l10n, s.category),
                ),
                excludeSemantics: true,
                onTap: () => onUse(s),
                child: Material(
                  color: isOn
                      ? AppColors.tint(AppColors.primary, .18)
                      : AppColors.tint(AppColors.background, .6),
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: isOn
                          ? AppColors.tint(AppColors.primary, .55)
                          : AppColors.hairline,
                    ),
                  ),
                  child: InkWell(
                    key: Key('expense-suggestion-$i'),
                    customBorder: const StadiumBorder(),
                    onTap: () => onUse(s),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 11, 0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SvgPicture.asset(
                              expenseCategoryArt(s.category),
                              width: 15,
                              height: 15,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              s.description,
                              maxLines: 1,
                              style: AppTypography.chipLabel.copyWith(
                                fontSize: 12,
                                color: isOn
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
