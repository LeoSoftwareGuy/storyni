import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_wide_button.dart';
import 'director_icon.dart';
import 'director_sheet_frame.dart';

/// "What exactly is sent" (#672, STORYNI-DIRECTOR.md §4). The list must
/// match what `generate_wrap_up` sends to Anthropic: change one, change the
/// other, and raise the wording version.
class DirectorSentSheet extends StatelessWidget {
  const DirectorSentSheet({super.key});

  static Future<void> show(BuildContext context) =>
      DirectorSheetFrame.show<void>(context, (_) => const DirectorSentSheet());

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DirectorSheetFrame(
      title: l10n.director_sentLink,
      bottomPadding: math.max(16, MediaQuery.viewPaddingOf(context).bottom),
      actions: [
        GlassWideButton(
          key: const Key('director-sent-got-it'),
          label: l10n.director_gotIt,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      children: [
        const SizedBox(height: 6),
        Text(l10n.director_sentLead, style: AppTypography.directorLead),
        _Group(
          label: l10n.director_sentLabel,
          icon: DirectorIconShape.sent,
          iconColor: AppColors.primaryLight,
          rows: [
            l10n.director_sentPhotos,
            l10n.director_sentNotes,
            l10n.director_sentMemory,
            l10n.director_sentDayTitles,
          ],
        ),
        _Group(
          label: l10n.director_notSentLabel,
          icon: DirectorIconShape.notSent,
          iconColor: AppColors.label,
          rows: [
            l10n.director_notSentName,
            l10n.director_notSentContacts,
            l10n.director_notSentMemories,
          ],
        ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.rows,
  });

  final String label;
  final DirectorIconShape icon;
  final Color iconColor;
  final List<String> rows;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label.toUpperCase(),
          semanticsLabel: label,
          style: AppTypography.directorGroupLabel,
        ),
        const SizedBox(height: 8),
        for (final (i, row) in rows.indexed)
          Container(
            constraints: const BoxConstraints(minHeight: 41),
            decoration: i == rows.length - 1
                ? null
                : const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.hairline),
                    ),
                  ),
            child: Row(
              children: [
                DirectorIcon(icon, size: 20, color: iconColor),
                const SizedBox(width: 12),
                Expanded(child: Text(row, style: AppTypography.directorRow)),
              ],
            ),
          ),
      ],
    ),
  );
}
