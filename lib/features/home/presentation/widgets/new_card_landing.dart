import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../trip/presentation/journey/journey_choreography.dart';

/// Wraps a memory card so the one just created waits, hidden, while the
/// journey flies off, then lands: fades in and rises 24 px (create-memory
/// spec § 5, `cmLand`). Any other card, and every card outside a journey,
/// is shown as it is.
class NewCardLanding extends ConsumerWidget {
  const NewCardLanding({required this.tripId, required this.child, super.key});

  final String tripId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choreography = ref.watch(journeyChoreographyProvider);
    return AnimatedBuilder(
      animation: choreography.listenable,
      child: child,
      builder: (context, child) {
        final progress = choreography.landingProgress(tripId);
        if (progress == null) return child!;
        return IgnorePointer(
          ignoring: progress < 1,
          child: Opacity(
            opacity: progress,
            child: Transform.translate(
              offset: choreography.curves.reduced
                  ? Offset.zero
                  : Offset(0, (1 - progress) * 24),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
