import 'dart:ui';

import 'package:flutter/material.dart';

import '../../l10n/context_l10n.dart';
import '../../theme/app_colors.dart';
import 'sky_time_picker_sheet.dart';

/// What the time is for: sets the sheet's mono label.
enum TimePickerUse { quest, note, photo }

/// The picked time. [time] is null for "No time" (quests only) — an
/// untimed quest is valid.
class TimePickResult {
  const TimePickResult({required this.time});

  final TimeOfDay? time;
}

/// The shared time picker, the "sky dial" sheet (#515). Completes with the
/// picked time on Done, or null on Cancel or a tap on the scrim, which
/// means "no change". [initial] null means untimed.
Future<TimePickResult?> showSkyTimePicker(
  BuildContext context, {
  required TimePickerUse use,
  TimeOfDay? initial,
  String? itemTitle,
  @visibleForTesting DateTime Function()? now,
}) {
  final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return Navigator.of(context, rootNavigator: true).push<TimePickResult>(
    _SkyTimePickerRoute(
      reduceMotion: reduceMotion,
      barrierLabel: context.l10n.common_cancel,
      child: SkyTimePickerSheet(
        use: use,
        initial: initial,
        itemTitle: itemTitle,
        use24h: use24h,
        now: now,
      ),
    ),
  );
}

/// A bottom sheet over a blurred scrim (spec § 2): the sheet rises 40 px
/// and fades in over 320 ms, out over 240 ms; reduce motion just fades.
class _SkyTimePickerRoute extends PopupRoute<TimePickResult> {
  _SkyTimePickerRoute({
    required this.child,
    required this.reduceMotion,
    required this.barrierLabel,
  });

  final Widget child;
  final bool reduceMotion;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration =>
      Duration(milliseconds: reduceMotion ? 200 : 320);

  @override
  Duration get reverseTransitionDuration =>
      Duration(milliseconds: reduceMotion ? 200 : 240);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: const Cubic(.2, .8, .2, 1),
      reverseCurve: Curves.easeIn,
    );
    final sheet = reduceMotion
        ? FadeTransition(opacity: animation, child: child)
        : AnimatedBuilder(
            animation: curved,
            child: child,
            builder: (context, child) => Opacity(
              opacity: (.4 + .6 * curved.value).clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, 40 * (1 - curved.value)),
                child: child,
              ),
            ),
          );
    return Stack(
      fit: StackFit.expand,
      children: [
        // Scrim: #07091A @ .72 with a 7 px blur, fading in over 200 ms.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).maybePop(),
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final t = animation.value.clamp(0.0, 1.0);
              return BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 7 * t, sigmaY: 7 * t),
                child: ColoredBox(
                  color: AppColors.tint(AppColors.scrim, t),
                ),
              );
            },
          ),
        ),
        Align(alignment: Alignment.bottomCenter, child: sheet),
      ],
    );
  }
}
