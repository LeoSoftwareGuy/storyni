import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_wide_button.dart';
import 'director_fact.dart';
import 'director_icon.dart';
import 'director_sent_link.dart';
import 'director_sheet_frame.dart';
import 'director_stage.dart';

/// The Turn on sheet (#672, STORYNI-DIRECTOR.md §5), titled for a film that
/// needs the Director or, [fromProfile], for its switch. Only asks: the
/// caller saves the answer.
class DirectorTurnOnSheet extends StatelessWidget {
  const DirectorTurnOnSheet({this.fromProfile = false, super.key});

  final bool fromProfile;

  /// True on Turn on; false on Cancel, ×, a drag or a tap outside.
  static Future<bool> show(
    BuildContext context, {
    bool fromProfile = false,
  }) async =>
      await DirectorSheetFrame.show<bool>(
        context,
        (_) => DirectorTurnOnSheet(fromProfile: fromProfile),
      ) ??
      false;

  /// Below this the sheet tightens.
  static const double _shortScreen = 700;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isShort = MediaQuery.sizeOf(context).height < _shortScreen;
    return DirectorSheetFrame(
      title: fromProfile ? l10n.director_titleProfile : l10n.director_titleFilm,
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
        DirectorFact(DirectorIconShape.photos, l10n.director_factSent),
        const SizedBox(height: 9),
        DirectorFact(
          DirectorIconShape.clapperboard,
          l10n.director_factProvider,
        ),
        const SizedBox(height: 10),
        const Center(child: DirectorSentLink()),
      ],
    );
  }
}
