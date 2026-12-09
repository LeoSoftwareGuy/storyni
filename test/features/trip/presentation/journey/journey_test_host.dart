import 'package:flutter/material.dart';
import 'package:traviato/features/trip/presentation/journey/journey_choreography.dart';
import 'package:traviato/features/trip/presentation/journey/whoosh_player.dart';

class FakeWhoosh implements WhooshPlayer {
  var plays = 0;

  @override
  Future<void> play() async => plays++;

  @override
  Future<void> dispose() async {}
}

/// Stands in for Home's shell: gives the choreography tickers and a context.
class JourneyTestHost extends StatefulWidget {
  const JourneyTestHost(this.choreography, {required this.log, super.key});

  final JourneyChoreography choreography;
  final List<String> log;

  @override
  State<JourneyTestHost> createState() => _JourneyTestHostState();
}

class _JourneyTestHostState extends State<JourneyTestHost>
    with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    widget.choreography.attach(
      vsync: this,
      context: () => mounted ? context : null,
      measureButton: () => const Rect.fromLTWH(168, 700, 54, 64),
      existingTripIds: () => {'old'},
      onToast: () => widget.log.add('toast'),
      onFinished: () async => widget.log.add('finished'),
    );
  }

  @override
  void dispose() {
    widget.choreography.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
