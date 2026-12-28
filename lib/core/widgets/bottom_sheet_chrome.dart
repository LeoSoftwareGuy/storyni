import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import 'glass/glass_scope.dart';
import 'rise_in.dart';

/// Sheet background gradient — `docs/design/README.md` § Shared: Add-expense
/// sheet / Manage memory sheet. Distinct from the three ground/photo/CTA
/// recipes in `AppGradients`; scoped here since it is chrome, not a screen
/// treatment.
const _sheetGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF1A1742), Color(0xFF0F1230)],
);

/// Shared bottom-sheet scaffold: grab handle, radius-26 top corners, the
/// sheet gradient, a primary-tinted top border, and a `riseIn` entrance.
/// Wrap sheet content with this instead of building chrome per-screen.
class BottomSheetChrome extends StatelessWidget {
  const BottomSheetChrome({
    required this.child,
    this.topRadius = 26,
    this.grabberWidth = 40,
    super.key,
  });

  final Widget child;

  /// The top corners' radius (26 by default).
  final double topRadius;

  /// The grab handle's width (40 by default, 4 tall).
  final double grabberWidth;

  @override
  Widget build(BuildContext context) {
    return RiseIn(
      // Material 3 hands a sheet loose width (up to 640), so a sheet of
      // short, centred lines shrank to their width (#610): the chrome
      // always takes the full width it's given.
      child: SizedBox(
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: _sheetGradient,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(topRadius),
            ),
            border: Border(
              top: BorderSide(color: AppColors.tint(AppColors.primary, .35)),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: grabberWidth,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceBorder,
                      borderRadius: AppRadius.pillRadius,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // The sheet is opaque: a blur would show nothing (#663).
                  Flexible(child: GlassScope(blur: false, child: child)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The gap between a full-height sheet's top and the safe area (status
/// bar, notch, Dynamic Island) (#499).
const appSheetTopGap = AppSpacing.xxl;

/// Convenience wrapper around [showModalBottomSheet] that applies
/// [BottomSheetChrome] around [builder]'s content. A tall sheet stops
/// [topGap] (default [appSheetTopGap]) below the safe area, so its grab handle and title never
/// sit under the status bar (#499); a short one is unchanged.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool enableDrag = true,
  double topGap = appSheetTopGap,
  double topRadius = 26,
  double grabberWidth = 40,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    enableDrag: enableDrag,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      final sheet = BottomSheetChrome(
        topRadius: topRadius,
        grabberWidth: grabberWidth,
        child: builder(context),
      );
      if (!isScrollControlled) return sheet;
      // The route's height is already below the safe area.
      return LayoutBuilder(
        builder: (context, constraints) => ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: constraints.maxHeight - topGap,
          ),
          child: sheet,
        ),
      );
    },
  );
}
