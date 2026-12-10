import 'package:flutter/material.dart';

import 'coin_flight.dart';

/// The amount as the coin leaves it (#516): it shrinks to .82 and lifts 6 px
/// while fading, in the first 220 ms of the flight. Under reduce motion it
/// only fades out over 200 ms.
class SavingAmount extends StatelessWidget {
  const SavingAmount({
    required this.coin,
    required this.isSaving,
    required this.reduce,
    required this.child,
    super.key,
  });

  final Animation<double> coin;
  final bool isSaving;
  final bool reduce;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduce) {
      return AnimatedOpacity(
        opacity: isSaving ? 0 : 1,
        duration: const Duration(milliseconds: 200),
        child: child,
      );
    }
    return AnimatedBuilder(
      animation: coin,
      child: child,
      builder: (context, child) {
        final t = Curves.easeIn.transform(
          (coin.value * expenseCoinFlightMs / 220).clamp(0.0, 1.0),
        );
        return Opacity(
          opacity: 1 - t,
          child: Transform.translate(
            offset: Offset(0, -6 * t),
            child: Transform.scale(scale: 1 - .18 * t, child: child),
          ),
        );
      },
    );
  }
}
