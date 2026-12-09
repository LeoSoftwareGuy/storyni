import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../widgets/create/sky_stations.dart';
import 'journey_choreography.dart';
import 'journey_timeline.dart';

/// The one balloon that travels the whole journey, drawn in the root
/// overlay so it flies over Home, the journey screen and the nav bar:
/// button → station 0 on take-off; station 4 → out of view → back down into
/// the button on finish. Create-memory spec § 5.
class JourneyBalloonLayer extends StatelessWidget {
  const JourneyBalloonLayer({required this.choreography, super.key});

  final JourneyChoreography choreography;

  static const _size = Size(SkyMetrics.balloonWidth, SkyMetrics.balloonHeight);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: choreography.listenable,
      builder: (context, _) {
        final flight = switch (choreography.phase) {
          JourneyPhase.takeoff => _takeoff(),
          JourneyPhase.finish => _finish(),
          _ => null,
        };
        if (flight == null || flight.opacity <= 0) {
          return const SizedBox.shrink();
        }
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: flight.centre.dx - _size.width / 2,
              top: flight.centre.dy - _size.height / 2,
              width: _size.width,
              height: _size.height,
              child: Opacity(
                opacity: flight.opacity.clamp(0, 1),
                child: Transform.rotate(
                  angle: flight.sway,
                  alignment: Alignment.bottomCenter,
                  child: Transform.scale(
                    scale: flight.scale,
                    child: SvgPicture.asset(
                      'assets/images/create/balloon.svg',
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Offset _stationCentre(int station) =>
      SkyMetrics.balloonTopLeft(station, choreography.screenWidth) +
      Offset(_size.width / 2, _size.height / 2);

  _Flight _takeoff() {
    final t = choreography.takeoffValue;
    final from = choreography.buttonRect.center;
    final to = _stationCentre(0);
    final x = JourneyTimeline.takeoffFlightX.transform(t);
    final y = JourneyTimeline.takeoffFlightY.transform(t);
    // It starts as big as the button's balloon, comes towards you, then
    // settles into the band at its own size.
    final start = math.max(1.0, choreography.buttonRect.width / _size.width);
    final peak = math.max(start, 1.6);
    final scale = t < JourneyTimeline.takeoffScaleDown.begin
        ? _lerp(start, peak, JourneyTimeline.takeoffScaleUp.transform(t))
        : _lerp(peak, 1, JourneyTimeline.takeoffScaleDown.transform(t));
    return _Flight(
      centre: Offset(_lerp(from.dx, to.dx, x), _lerp(from.dy, to.dy, y)),
      scale: scale,
      opacity: JourneyTimeline.takeoffBalloonIn.transform(t),
    );
  }

  _Flight _finish() {
    final t = choreography.finishValue;
    final curves = choreography.curves;
    final station = _stationCentre(4);
    if (curves.reduced) {
      // Fades out where it hangs.
      return _Flight(centre: station, scale: 1, opacity: 1 - t);
    }
    final button = choreography.buttonRect.center;
    final returnWindow = JourneyTimeline.finishReturnWindow.transform(t);
    if (returnWindow > 0) {
      // Back down from above, swaying, into the button.
      final from = button + const Offset(70, -80);
      final x = JourneyTimeline.finishReturnX.transform(t);
      final y = JourneyTimeline.finishReturnY.transform(t);
      final caught = curves.finishCatch.transform(t);
      return _Flight(
        centre: Offset(
          _lerp(from.dx, button.dx, x),
          _lerp(from.dy, button.dy, y),
        ),
        scale: _lerp(_lerp(1.5, 1.05, y), .9, caught),
        opacity: 1 - caught,
        sway: _sway(t),
      );
    }
    if (t > JourneyTimeline.finishClimbX.end) {
      return const _Flight(centre: Offset.zero, scale: 1, opacity: 0);
    }
    // Swell, then climb slowly out of view.
    final out = station + const Offset(34, 0);
    final top = const Offset(0, -90) + Offset(0, _size.height / 2);
    final x = JourneyTimeline.finishClimbX.transform(t);
    final y = JourneyTimeline.finishClimbY.transform(t);
    final swell = JourneyTimeline.finishSwell.transform(t);
    return _Flight(
      centre: Offset(
        _lerp(station.dx, out.dx, x),
        _lerp(station.dy, top.dy, y),
      ),
      scale: _lerp(1, 1.25, swell) - .05 * y,
      opacity: 1,
      sway: _sway(t),
    );
  }

  /// ±1.5°, 1.6 s loop.
  double _sway(double t) =>
      math.sin(
        t * JourneyTimeline.finishDuration.inMilliseconds / 1600 * 2 * math.pi,
      ) *
      1.5 *
      math.pi /
      180;

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

class _Flight {
  const _Flight({
    required this.centre,
    required this.scale,
    required this.opacity,
    this.sway = 0,
  });

  final Offset centre;
  final double scale;
  final double opacity;
  final double sway;
}
