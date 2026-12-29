import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_icon_button.dart';
import '../../../../core/widgets/glass/glass_scope.dart';

/// The Director sheets' frame (#672, STORYNI-DIRECTOR.md §4–5): night-sky
/// gradient, grab handle, title, Close ×, and [actions] pinned under
/// [children], which scroll behind a short fade when they don't fit.
class DirectorSheetFrame extends StatelessWidget {
  const DirectorSheetFrame({
    required this.title,
    required this.children,
    required this.actions,
    required this.bottomPadding,
    super.key,
  });

  /// Closed by ×, a drag or a tap outside, it returns null.
  static Future<T?> show<T>(BuildContext context, WidgetBuilder builder) =>
      showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: AppColors.saveSheetScrim,
        builder: builder,
      );

  /// The sheet's top stays this far below the screen's.
  static const double topGap = 50;
  static const double sidePadding = 24;
  static const double _radius = 28;
  static const double _fade = 14;

  /// The title's room for ×.
  static const double _closeRoom = 52;

  final String title;
  final List<Widget> children;
  final List<Widget> actions;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // The sheet is opaque: a blur would show nothing (#663).
    return GlassScope(
      blur: false,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxHeight:
              media.size.height - math.max(topGap, media.viewPadding.top),
        ),
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(_radius)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.buildSkyBottom,
              AppColors.buildSkyMid,
              AppColors.buildSkyTop,
            ],
          ),
          border: Border(top: BorderSide(color: AppColors.directorSheetEdge)),
        ),
        child: Stack(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 38,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.directorGrabber,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(child: _content()),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    sidePadding,
                    2,
                    sidePadding,
                    bottomPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: actions,
                  ),
                ),
              ],
            ),
            Positioned(
              top: 12,
              right: 14,
              child: GlassIconButton.close(
                key: const Key('director-sheet-close'),
                semanticLabel: context.l10n.director_close,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content() => Stack(
    children: [
      SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(sidePadding, 0, sidePadding, _fade),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: _closeRoom),
              child: Semantics(
                header: true,
                child: Text(title, style: AppTypography.directorSheetTitle),
              ),
            ),
            ...children,
          ],
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: _fade,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.tint(AppColors.buildSkyTop, 0),
                  AppColors.buildSkyTop,
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
