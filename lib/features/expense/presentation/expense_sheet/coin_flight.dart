import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../widgets/expense_category_style.dart';

/// The whole flight of the coin, in ms: it arcs up and over for 540, rests
/// 20, then drops into the total for 180 (#516, spec § 4).
const expenseCoinFlightMs = 740;
const _arcMs = 540;
const _dropStartMs = 560;

const _xCurve = Cubic(.35, .1, .3, 1);
// Control point below 0 → it lifts first, then flies.
const _yCurve = Cubic(.3, -.55, .6, 1);
const _dropCurve = Cubic(.55, 0, 1, .45);

/// A coin that arcs from the amount to [to] (44 px above it) and drops into
/// the total. Positions are centres in the parent's coordinates; [progress]
/// is one controller over [expenseCoinFlightMs].
class CoinFlight extends StatelessWidget {
  const CoinFlight({
    required this.progress,
    required this.from,
    required this.to,
    super.key,
  });

  final Animation<double> progress;
  final Offset from;
  final Offset to;

  static const size = 36.0;

  @override
  Widget build(BuildContext context) {
    // Positioned stays the first render-object-free ancestor path up to the
    // sheet's Stack: only stateless/stateful wrappers sit above it.
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final ms = progress.value * expenseCoinFlightMs;
        final arc = (ms / _arcMs).clamp(0.0, 1.0);
        final drop =
            ((ms - _dropStartMs) / (expenseCoinFlightMs - _dropStartMs)).clamp(
              0.0,
              1.0,
            );
        final apex = Offset(to.dx, to.dy - 44);

        final x = Offset.lerp(from, apex, _xCurve.transform(arc))!.dx;
        final y = drop > 0
            ? Offset.lerp(apex, to, _dropCurve.transform(drop))!.dy
            : Offset.lerp(from, apex, _yCurve.transform(arc))!.dy;

        final scale = drop > 0
            ? .8 + (.35 - .8) * _dropCurve.transform(drop)
            : 1.1 + (.8 - 1.1) * Curves.easeOut.transform(arc);
        final opacity = drop > .33 ? 1 - (drop - .33) / .67 : 1.0;
        final turns = Curves.easeOut.transform(arc) * 2 * math.pi;

        return Positioned(
          left: x - size / 2,
          top: y - size / 2,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Transform.rotate(
                  angle: turns,
                  child: Transform.scale(
                    scale: scale,
                    child: SvgPicture.asset(
                      expenseCoinArt,
                      width: size,
                      height: size,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
