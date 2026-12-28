import 'package:flutter/material.dart';

import '../../theme/app_glass.dart';
import '../../theme/app_motion.dart';
import 'glass_top_bar.dart';

/// Pins a [GlassTopBar] over a scrolling [child], with a dark fade (no
/// blur) growing behind the status bar and the bar as content scrolls
/// under them (#663). At the top of the page the fade isn't there.
///
/// [child] fills the screen; start its content below
/// [GlassTopBar.heightOf].
class GlassPinnedTopBar extends StatefulWidget {
  const GlassPinnedTopBar({
    required this.bar,
    required this.child,
    this.bottomBar,
    super.key,
  });

  final GlassTopBar bar;
  final Widget child;

  /// Floats over the bottom of [child], in one backdrop with [bar], so the
  /// page behind is read once for both.
  final Widget? bottomBar;

  /// Scrolled this far, the fade is full.
  static const double fadeDistance = 24;

  /// How far the fade reaches below the bar.
  static const double fadeOverhang = 28;

  @override
  State<GlassPinnedTopBar> createState() => _GlassPinnedTopBarState();
}

class _GlassPinnedTopBarState extends State<GlassPinnedTopBar> {
  final _fade = ValueNotifier<double>(0);

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  /// The page's own vertical scrolling only: not a strip or a list in it.
  bool _onMetrics(int depth, ScrollMetrics metrics) {
    if (depth == 0 && metrics.axis == Axis.vertical) {
      _fade.value = (metrics.pixels / GlassPinnedTopBar.fadeDistance).clamp(
        0.0,
        1.0,
      );
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Sent when a list first appears or its content changes, without a
        // scroll: a reloaded page starts with the right fade.
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (n) => _onMetrics(n.depth, n.metrics),
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (n) => _onMetrics(n.depth, n.metrics),
            child: widget.child,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height:
              GlassTopBar.heightOf(context) + GlassPinnedTopBar.fadeOverhang,
          child: IgnorePointer(
            child: ValueListenableBuilder<double>(
              valueListenable: _fade,
              builder: (context, opacity, child) => AnimatedOpacity(
                key: const Key('glass-scroll-fade'),
                opacity: opacity,
                duration: AppMotion.glassFadeDuration,
                child: child,
              ),
              child: const DecoratedBox(
                decoration: BoxDecoration(gradient: AppGlass.scrollFade),
              ),
            ),
          ),
        ),
        BackdropGroup(
          child: Stack(
            children: [
              Positioned(left: 0, right: 0, top: 0, child: widget.bar),
              if (widget.bottomBar case final bottomBar?)
                Positioned(left: 0, right: 0, bottom: 0, child: bottomBar),
            ],
          ),
        ),
      ],
    );
  }
}
