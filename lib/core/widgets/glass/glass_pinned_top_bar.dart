import 'package:flutter/material.dart';

import '../../theme/app_glass.dart';
import '../../theme/app_motion.dart';
import 'glass_top_bar.dart';

/// Pins a [GlassTopBar] over a scrolling [child], with a dark fade (no
/// blur) growing behind the status bar and the bar as content scrolls
/// under them (#663). At the top of the page the fade isn't there.
///
/// [child] fills the screen; start its content below
/// [GlassTopBar.heightOf], or with a photo hero ([heroKey]).
class GlassPinnedTopBar extends StatefulWidget {
  const GlassPinnedTopBar({
    required this.bar,
    required this.child,
    this.bottomBar,
    this.heroKey,
    super.key,
  });

  final GlassTopBar bar;
  final Widget child;

  /// Floats over the bottom of [child], in one backdrop with [bar], so the
  /// page behind is read once for both.
  final Widget? bottomBar;

  /// The photo hero that starts [child]: over it there's no fade and no
  /// title, both come once it has scrolled up to the bar.
  final GlobalKey? heroKey;

  /// Scrolled this far, the fade is full.
  static const double fadeDistance = 24;

  /// The fade starts when this much of the hero is left under the status
  /// bar.
  static const double heroLeft = 80;

  /// The title follows the fade, [titleDelay] later, over [titleDistance].
  static const double titleDelay = 20;
  static const double titleDistance = 30;

  /// How far the fade reaches below the bar.
  static const double fadeOverhang = 28;

  @override
  State<GlassPinnedTopBar> createState() => _GlassPinnedTopBarState();
}

class _GlassPinnedTopBarState extends State<GlassPinnedTopBar> {
  final _fade = ValueNotifier<double>(0);
  final _title = ValueNotifier<double>(0);

  @override
  void dispose() {
    _fade.dispose();
    _title.dispose();
    super.dispose();
  }

  /// The page's own vertical scrolling only: not a strip or a list in it.
  bool _onMetrics(int depth, ScrollMetrics metrics) {
    if (depth == 0 && metrics.axis == Axis.vertical) {
      final past = metrics.pixels - _fadeStart;
      _fade.value = (past / GlassPinnedTopBar.fadeDistance).clamp(0.0, 1.0);
      _title.value =
          ((past - GlassPinnedTopBar.titleDelay) /
                  GlassPinnedTopBar.titleDistance)
              .clamp(0.0, 1.0);
    }
    return false;
  }

  double get _fadeStart {
    final hero = widget.heroKey?.currentContext?.size;
    if (hero == null) return 0;
    return hero.height -
        MediaQuery.paddingOf(context).top -
        GlassPinnedTopBar.heroLeft;
  }

  @override
  Widget build(BuildContext context) {
    final bar = widget.heroKey == null
        ? widget.bar
        : GlassTitleOpacity(opacity: _title, child: widget.bar);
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
              Positioned(left: 0, right: 0, top: 0, child: bar),
              if (widget.bottomBar case final bottomBar?)
                Positioned(left: 0, right: 0, bottom: 0, child: bottomBar),
            ],
          ),
        ),
      ],
    );
  }
}
