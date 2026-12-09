import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'sky_stations.dart';

/// One cloud in a layer: its asset, size and place in the 402 × 168 band.
class SkyCloud {
  const SkyCloud(this.asset, this.size, this.offset, this.opacity);

  final String asset;
  final Size size;
  final Offset offset;
  final double opacity;
}

/// A row of clouds that drifts left, looping, one band-width per [period].
/// Two copies sit side by side so the loop has no seam. Still under reduce
/// motion.
class SkyCloudLayer extends StatefulWidget {
  const SkyCloudLayer({required this.clouds, required this.period, super.key});

  final List<SkyCloud> clouds;
  final Duration period;

  @override
  State<SkyCloudLayer> createState() => _SkyCloudLayerState();
}

class _SkyCloudLayerState extends State<SkyCloudLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );
  var _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final scale = width / SkyMetrics.designWidth;
        Widget strip(double dx) => Stack(
          clipBehavior: Clip.none,
          children: [
            for (final cloud in widget.clouds)
              Positioned(
                left: dx + cloud.offset.dx * scale,
                top: cloud.offset.dy * SkyMetrics.yScale,
                child: Opacity(
                  opacity: cloud.opacity,
                  child: SvgPicture.asset(
                    cloud.asset,
                    width: cloud.size.width,
                    height: cloud.size.height,
                  ),
                ),
              ),
          ],
        );
        return ClipRect(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final shift = -_controller.value * width;
              return Stack(
                clipBehavior: Clip.none,
                children: [strip(shift), strip(shift + width)],
              );
            },
          ),
        );
      },
    );
  }
}
