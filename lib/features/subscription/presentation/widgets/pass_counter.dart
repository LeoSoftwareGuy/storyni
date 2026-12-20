import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Ticket glyphs for the plan card (#600, FILM_PASSES.md §7): `max(3,
/// passes)` of them, amber for each pass left, faint for the rest. Hidden
/// from screen readers: the title already says the count. Not shown above
/// [maxShown] passes.
class PassCounter extends StatelessWidget {
  const PassCounter({required this.left, this.size = 20, super.key});

  final int left;
  final double size;

  static const maxShown = 6;

  @override
  Widget build(BuildContext context) {
    final count = left < 3 ? 3 : left;
    return ExcludeSemantics(
      child: Wrap(
        spacing: 2,
        runSpacing: 2,
        children: [
          for (var i = 0; i < count; i++)
            Icon(
              Icons.confirmation_number_outlined,
              key: Key(i < left ? 'pass-left-$i' : 'pass-used-$i'),
              size: size,
              color: i < left ? AppColors.primary : AppColors.passUsed,
            ),
        ],
      ),
    );
  }
}
