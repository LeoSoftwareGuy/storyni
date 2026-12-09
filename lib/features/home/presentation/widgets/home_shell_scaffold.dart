import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/star_award_toast.dart';
import '../../../notifications/presentation/widgets/notification_permission_prompt.dart';
import '../../../trip/presentation/journey/journey_choreography.dart';
import '../controllers/home_controller.dart';

/// Persistent bottom nav for the Home/Expenses tabs, with a centered
/// balloon "+" (#424) that pushes create-memory rather than switching tabs
/// (guidelines doc 07). Chrome lives in [AppBottomNavBar].
///
/// It also hosts the create-memory journey's choreography (#514): it owns
/// the tickers, measures the balloon button, sinks Home back while the
/// journey is open and lets it rise again, and shows the "memory created"
/// toast.
class HomeShellScaffold extends ConsumerStatefulWidget {
  const HomeShellScaffold({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<HomeShellScaffold> createState() => _HomeShellScaffoldState();
}

class _HomeShellScaffoldState extends ConsumerState<HomeShellScaffold>
    with TickerProviderStateMixin {
  final _fabKey = GlobalKey();
  final _homeKey = GlobalKey();
  late final JourneyChoreography _choreography = ref.read(
    journeyChoreographyProvider,
  );

  @override
  void initState() {
    super.initState();
    _choreography.attach(
      vsync: this,
      context: () => mounted ? context : null,
      measureButton: _measureButton,
      existingTripIds: () => {
        for (final trip
            in ref.read(homeControllerProvider).value?.trips ?? const [])
          trip.id,
      },
      onToast: () {
        if (!mounted) return;
        showStarToast(context, context.l10n.createMemory_toastCreated);
      },
      // The first memory asks about reminders (#307) once the balloon is
      // home, not in the middle of it.
      onFinished: () async {
        if (mounted) await NotificationPermissionPrompt.maybeShow(context, ref);
      },
    );
  }

  @override
  void dispose() {
    _choreography.detach();
    super.dispose();
  }

  /// The balloon button's place on a resting Home: measured against the
  /// shell's own box, so Home's sink transform doesn't skew it.
  Rect _measureButton() {
    final button = _fabKey.currentContext?.findRenderObject() as RenderBox?;
    final home = _homeKey.currentContext?.findRenderObject() as RenderBox?;
    if (button == null || home == null || !button.attached || !home.attached) {
      final size = MediaQuery.sizeOf(context);
      return Rect.fromCenter(
        center: Offset(size.width / 2, size.height - 60),
        width: 54,
        height: 64,
      );
    }
    return button.localToGlobal(Offset.zero, ancestor: home) & button.size;
  }

  void _createMemory() {
    _choreography.startTakeoff(
      reduced: MediaQuery.disableAnimationsOf(context),
    );
    context.pushNamed(RouteNames.createMemory);
  }

  Widget _fab(BuildContext context, Widget balloon) {
    return AnimatedBuilder(
      animation: _choreography.listenable,
      child: balloon,
      builder: (context, child) => Opacity(
        opacity: _choreography.buttonOpacity,
        child: Transform.scale(scale: _choreography.buttonScale, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final navigationShell = widget.navigationShell;
    final scaffold = Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: AppBottomNavBar(
        onFabTap: _createMemory,
        fabSemanticLabel: context.l10n.nav_createMemory,
        fabBuilder: (context, balloon) =>
            KeyedSubtree(key: _fabKey, child: _fab(context, balloon)),
        items: [
          AppBottomNavBarItem(
            icon: Icons.home_rounded,
            label: context.l10n.nav_home,
            selected: navigationShell.currentIndex == 0,
            onTap: () => navigationShell.goBranch(0),
          ),
          AppBottomNavBarItem(
            icon: Icons.receipt_long_outlined,
            label: context.l10n.nav_expenses,
            selected: navigationShell.currentIndex == 1,
            onTap: () => navigationShell.goBranch(1),
          ),
        ],
      ),
    );

    // A tap anywhere jumps a running take-off or finish to its end and
    // still reaches whatever was tapped.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _choreography.skip(),
      child: AnimatedBuilder(
        animation: _choreography.listenable,
        child: KeyedSubtree(key: _homeKey, child: scaffold),
        builder: (context, home) {
          final sink = _choreography.homeSink;
          if (sink == 0) return home!;
          // Dims to 45 % brightness and sinks 14 px, to .965, about its
          // bottom centre.
          return Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.translationValues(0, 14 * sink, 0)
              ..scaleByDouble(1 - .035 * sink, 1 - .035 * sink, 1, 1),
            child: Stack(
              fit: StackFit.expand,
              children: [
                home!,
                IgnorePointer(
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: .55 * sink),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
