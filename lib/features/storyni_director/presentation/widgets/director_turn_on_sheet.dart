import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_wide_button.dart';
import 'director_icon.dart';
import 'director_sent_sheet.dart';
import 'director_sheet_frame.dart';
import 'director_stage.dart';

/// The Turn on sheet (#672, STORYNI-DIRECTOR.md §5), titled for a film that
/// needs the Director. Only asks: the caller saves the answer.
class DirectorTurnOnSheet extends StatelessWidget {
  const DirectorTurnOnSheet({super.key});

  /// True on Turn on; false on Cancel, ×, a drag or a tap outside.
  static Future<bool> show(BuildContext context) async =>
      await DirectorSheetFrame.show<bool>(
        context,
        (_) => const DirectorTurnOnSheet(),
      ) ??
      false;

  /// Below this the sheet tightens.
  static const double _shortScreen = 700;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isShort = MediaQuery.sizeOf(context).height < _shortScreen;
    return DirectorSheetFrame(
      title: l10n.director_titleFilm,
      bottomPadding: math.max(16, MediaQuery.viewPaddingOf(context).bottom - 6),
      actions: [
        GlassWideButton.filled(
          key: const Key('director-turn-on'),
          label: l10n.director_turnOn,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 10),
        GlassWideButton(
          key: const Key('director-cancel'),
          label: l10n.director_cancel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
      children: [
        const SizedBox(height: 14),
        SizedBox(height: isShort ? 110 : 150, child: const DirectorStage()),
        const SizedBox(height: 12),
        Text(
          l10n.director_sentence,
          textAlign: TextAlign.center,
          style: AppTypography.directorSentence,
        ),
        const SizedBox(height: 12),
        _Fact(DirectorIconShape.photos, l10n.director_factSent),
        const SizedBox(height: 9),
        _Fact(DirectorIconShape.clapperboard, l10n.director_factProvider),
        const SizedBox(height: 10),
        const Center(child: _SentLink()),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);

  final DirectorIconShape icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 1),
        child: DirectorIcon(icon, size: 18, color: AppColors.primaryLight),
      ),
      const SizedBox(width: 11),
      Expanded(child: Text(text, style: AppTypography.directorFact)),
    ],
  );
}

/// "What exactly is sent ›".
class _SentLink extends StatelessWidget {
  const _SentLink();

  @override
  Widget build(BuildContext context) {
    void open() => DirectorSentSheet.show(context);
    final label = context.l10n.director_sentLink;
    return Semantics(
      button: true,
      label: label,
      onTap: open,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('director-sent-link'),
        behavior: HitTestBehavior.opaque,
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(label, style: AppTypography.directorLink)),
                const SizedBox(width: 6),
                const DirectorIcon(
                  DirectorIconShape.chevron,
                  size: 14,
                  color: AppColors.primaryLight,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
