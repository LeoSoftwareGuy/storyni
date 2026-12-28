import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../theme/app_motion.dart';
import '../../theme/app_typography.dart';

/// The one top bar (#663): [left] and [right] controls 16 from the screen's
/// edges and 6 under the safe area, and a spaced-caps [title] centred on
/// the screen, not between the buttons. A title that doesn't fit is cut
/// with "…"; with no room left it goes.
///
/// Give it the full screen width, from the screen's top edge.
class GlassTopBar extends StatelessWidget {
  const GlassTopBar({
    this.left,
    this.title,
    this.center,
    this.right,
    super.key,
  }) : assert(title == null || center == null, 'One or the other');

  final Widget? left;
  final String? title;

  /// In the title's place: a photo's position and its chevrons.
  final Widget? center;

  /// One control, or a [Row] of them.
  final Widget? right;

  static const double rowHeight = 44;
  static const double topGap = 6;
  static const double sideInset = 16;

  /// Between the title and the wider side.
  static const double titleGap = 8;
  static const double minTitleWidth = 40;

  /// The bar's bottom edge from the screen's top: where content may start.
  static double heightOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top + topGap + rowHeight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        sideInset,
        MediaQuery.paddingOf(context).top + topGap,
        sideInset,
        0,
      ),
      child: GlassBarRow(
        left: left,
        center: title == null ? center : _Title(title!),
        right: right,
      ),
    );
  }
}

/// The bar's row alone, for a sheet's header: [center] in the middle of the
/// row whatever the widths of [left] and [right].
class GlassBarRow extends StatelessWidget {
  const GlassBarRow({this.left, this.center, this.right, super.key});

  final Widget? left;
  final Widget? center;
  final Widget? right;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: GlassTopBar.rowHeight,
      child: CustomMultiChildLayout(
        delegate: _BarLayout(),
        children: [
          if (left case final left?) LayoutId(id: _Slot.left, child: left),
          if (right case final right?) LayoutId(id: _Slot.right, child: right),
          if (center case final center?)
            LayoutId(id: _Slot.title, child: center),
        ],
      ),
    );
  }
}

/// Tells the [GlassTopBar] below it how visible its title is: over a photo
/// hero there's none until the hero has scrolled away.
class GlassTitleOpacity extends InheritedWidget {
  const GlassTitleOpacity({
    required this.opacity,
    required super.child,
    super.key,
  });

  final ValueListenable<double> opacity;

  @override
  bool updateShouldNotify(GlassTitleOpacity oldWidget) =>
      oldWidget.opacity != opacity;
}

class _Title extends StatelessWidget {
  const _Title(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final text = Semantics(
      header: true,
      child: Text(
        title.toUpperCase(),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: AppTypography.glassBarTitle,
      ),
    );
    final opacity = context
        .dependOnInheritedWidgetOfExactType<GlassTitleOpacity>()
        ?.opacity;
    if (opacity == null) return text;
    // At 0 it's hidden from screen readers too.
    return ValueListenableBuilder<double>(
      valueListenable: opacity,
      builder: (context, value, child) => AnimatedOpacity(
        key: const Key('glass-bar-title'),
        opacity: value,
        duration: AppMotion.glassFadeDuration,
        child: child,
      ),
      child: text,
    );
  }
}

enum _Slot { left, title, right }

class _BarLayout extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    final loose = BoxConstraints.loose(size);
    var side = 0.0;
    if (hasChild(_Slot.left)) {
      final left = layoutChild(_Slot.left, loose);
      positionChild(_Slot.left, Offset(0, (size.height - left.height) / 2));
      side = left.width;
    }
    if (hasChild(_Slot.right)) {
      final right = layoutChild(_Slot.right, loose);
      positionChild(
        _Slot.right,
        Offset(size.width - right.width, (size.height - right.height) / 2),
      );
      side = math.max(side, right.width);
    }
    if (hasChild(_Slot.title)) {
      final room = size.width - 2 * (side + GlassTopBar.titleGap);
      final title = layoutChild(
        _Slot.title,
        room < GlassTopBar.minTitleWidth
            ? BoxConstraints.tight(Size.zero)
            : BoxConstraints(maxWidth: room, maxHeight: size.height),
      );
      positionChild(
        _Slot.title,
        Offset(
          (size.width - title.width) / 2,
          (size.height - title.height) / 2,
        ),
      );
    }
  }

  @override
  bool shouldRelayout(_BarLayout oldDelegate) => false;
}
