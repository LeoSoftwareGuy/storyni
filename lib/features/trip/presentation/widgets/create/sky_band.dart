import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/twinkle_dot.dart';
import 'sky_cloud_layer.dart';
import 'sky_stations.dart';
import 'sky_trail_painter.dart';

/// The sky band at the top of the create-memory journey: a dusk sky, a
/// balloon that rises one station per finished step along a dotted trail
/// (and sinks on Back), two drifting cloud layers — the front one passes
/// over the balloon — and a few twinkling stars. Create-memory spec § 2, § 5.
///
/// Purely decorative, so it is hidden from screen readers.
class SkyBand extends StatefulWidget {
  const SkyBand({required this.station, this.showBalloon = true, super.key});

  /// The station the balloon is heading for: the step's index (0–4).
  final int station;

  /// Off while the journey's own balloon is flying over the band.
  final bool showBalloon;

  @override
  State<SkyBand> createState() => _SkyBandState();
}

class _SkyBandState extends State<SkyBand> with SingleTickerProviderStateMixin {
  static const _assets = 'assets/images/create/';
  static const _up = Cubic(.34, 1.32, .5, 1);
  static const _down = Cubic(.45, 0, .25, 1);

  static const _backClouds = [
    SkyCloud('${_assets}cloud-small.svg', Size(60, 24), Offset(24, 30), .2),
    SkyCloud('${_assets}cloud-small.svg', Size(60, 24), Offset(160, 56), .18),
    SkyCloud('${_assets}cloud-small.svg', Size(60, 24), Offset(290, 22), .22),
  ];
  static const _frontClouds = [
    SkyCloud('${_assets}cloud-wide.svg', Size(120, 40), Offset(30, 96), .4),
    SkyCloud('${_assets}cloud-wide.svg', Size(120, 40), Offset(200, 112), .35),
    SkyCloud('${_assets}cloud-wide.svg', Size(120, 40), Offset(320, 90), .5),
  ];

  // Star specks: left, top, size, delay.
  static const _stars = [
    (18.0, 14.0, 2.0, 0),
    (96.0, 30.0, 2.0, 7),
    (170.0, 12.0, 2.0, 3),
    (250.0, 36.0, 2.0, 10),
    (318.0, 16.0, 2.0, 5),
    (372.0, 40.0, 2.0, 12),
  ];

  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4800),
  );
  late final Animation<double> _driftCurve = CurvedAnimation(
    parent: _drift,
    curve: Curves.easeInOut,
  );
  var _goingUp = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _drift.stop();
    } else if (!_drift.isAnimating) {
      _drift.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(SkyBand oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.station != widget.station) {
      _goingUp = widget.station > oldWidget.station;
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          height: SkyMetrics.height,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final at = SkyMetrics.balloonTopLeft(widget.station, width);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: SvgPicture.asset(
                      '${_assets}sky-band.svg',
                      fit: BoxFit.fill,
                    ),
                  ),
                  for (final star in _stars)
                    Positioned(
                      left: star.$1 * width / SkyMetrics.designWidth,
                      top: star.$2 * SkyMetrics.yScale,
                      child: TwinkleDot(
                        size: star.$3,
                        color: AppColors.textPrimary,
                        delayMs: star.$4,
                      ),
                    ),
                  const Positioned.fill(
                    child: SkyCloudLayer(
                      clouds: _backClouds,
                      period: Duration(seconds: 90),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: SkyTrailPainter(station: widget.station),
                    ),
                  ),
                  AnimatedPositioned(
                    key: const Key('sky-balloon'),
                    left: at.dx,
                    top: at.dy,
                    width: SkyMetrics.balloonWidth,
                    height: SkyMetrics.balloonHeight,
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 380),
                    curve: _goingUp ? _up : _down,
                    child: Opacity(
                      opacity: widget.showBalloon ? 1 : 0,
                      child: _DriftingBalloon(drift: _driftCurve),
                    ),
                  ),
                  const Positioned.fill(
                    child: SkyCloudLayer(
                      clouds: _frontClouds,
                      period: Duration(seconds: 60),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The balloon, swaying ±1.5° and bobbing 3 px about its basket. A child of
/// the position transform, so the two never fight.
class _DriftingBalloon extends StatelessWidget {
  const _DriftingBalloon({required this.drift});

  final Animation<double> drift;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: drift,
      child: SvgPicture.asset('assets/images/create/balloon.svg'),
      builder: (context, child) {
        final t = drift.value; // 0 → 1 → 0
        return Transform.translate(
          offset: Offset(0, -3 * t),
          child: Transform.rotate(
            angle: (t * 2 - 1) * 1.5 * math.pi / 180,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        );
      },
    );
  }
}
