/// Where and how the Storyni balloon is drawn on one frame (#618,
/// `docs/design/balloon-loading/BALLOON-LOADING.md` §1). The balloon moves
/// as one rigid body: [dy], [rotation], [scale] and [squash] apply to every
/// layer; only the burner ([burner]) changes on its own.
class BalloonPose {
  const BalloonPose({
    this.dy = 0,
    this.rotation = 0,
    this.burner = 0,
    this.alpha = 1,
    this.scale = 1,
    this.squash = 0,
  });

  /// Vertical offset from the resting position, in points (down is +).
  final double dy;

  /// Sway and lean, in radians, about the envelope's centre.
  final double rotation;

  /// Burner light 0–1: the glow on the envelope and the flame's height.
  final double burner;

  /// 0–1.
  final double alpha;

  /// About the balloon's box centre.
  final double scale;

  /// Landing squash (0.04 = 4 %), anchored at the basket.
  final double squash;

  BalloonPose copyWith({
    double? dy,
    double? rotation,
    double? burner,
    double? alpha,
    double? scale,
    double? squash,
  }) => BalloonPose(
    dy: dy ?? this.dy,
    rotation: rotation ?? this.rotation,
    burner: burner ?? this.burner,
    alpha: alpha ?? this.alpha,
    scale: scale ?? this.scale,
    squash: squash ?? this.squash,
  );

  @override
  String toString() =>
      'BalloonPose(dy: $dy, rotation: $rotation, burner: $burner, '
      'alpha: $alpha, scale: $scale, squash: $squash)';
}
