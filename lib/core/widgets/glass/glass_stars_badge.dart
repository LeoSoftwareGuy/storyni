import 'package:flutter/material.dart';

import '../../l10n/context_l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_glass.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import 'glass_pressable.dart';
import 'glass_scope.dart';
import 'glass_surface.dart';

/// "✦ 47": the user's star total as a 44 pt glass capsule in a top bar
/// (#663). A button with [onTap], otherwise only a label.
class GlassStarsBadge extends StatelessWidget {
  const GlassStarsBadge({required this.stars, this.onTap, super.key});

  final int stars;
  final VoidCallback? onTap;

  static const double height = 44;

  @override
  Widget build(BuildContext context) {
    final semanticLabel = context.l10n.common_starCount(stars);
    final style = AppTypography.glassLabel(isPrimary: true);
    final content = Container(
      height: height,
      constraints: const BoxConstraints(minWidth: height),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('✦', style: style.copyWith(color: AppColors.primary)),
          const SizedBox(width: AppSpacing.xs),
          Text('$stars', style: style.copyWith(color: AppGlass.label)),
        ],
      ),
    );
    if (onTap case final onTap?) {
      return GlassPressable(
        semanticLabel: semanticLabel,
        onPressed: onTap,
        child: content,
      );
    }
    final blurred = GlassScope.blurOf(context);
    return Semantics(
      container: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: GlassSurface(
        look: AppGlass.look(
          surface: GlassSurfaceKind.glass,
          isPrimary: false,
          isPressed: false,
          isEnabled: true,
          blurred: blurred,
        ),
        blurred: blurred,
        child: content,
      ),
    );
  }
}
