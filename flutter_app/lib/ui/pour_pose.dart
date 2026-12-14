import 'dart:math' as math;

/// Coordinates and rotation of the pouring bottle relative to its home tile.
class PourPose {
  const PourPose(this.x, this.y, this.angle, this.stream);
  final double x;
  final double y;
  final double angle;
  final bool stream;
}

PourPose pourPose(
  double progress, {
  required double dx,
  required double dy,
  required double width,
  required double height,
}) {
  final t = progress.clamp(0.0, 1.0);
  final phase = t < .28
      ? t / .28
      : t <= .72
      ? 1.0
      : (1 - t) / .28;
  final direction = dx < 0 ? -1 : 1;
  return PourPose(
    (dx - direction * width * .22) * phase,
    (dy - height * .07) * phase,
    direction * math.pi / 2 * phase,
    t > .28 && t < .72,
  );
}
