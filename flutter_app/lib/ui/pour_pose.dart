import 'dart:math' as math;

double pourFillProgress(double progress) =>
    ((progress - .238) / .5).clamp(0.0, 1.0);

double pourRise(double fillProgress) {
  final rise = ((fillProgress - .22) / .78).clamp(0.0, 1.0);
  return 1 - math.pow(1 - rise, 2.4).toDouble();
}

int selectPourTurn({
  required double receiverX,
  required double viewportWidth,
  required double bottleHeight,
  required double sourceX,
}) {
  final leftRoom = receiverX;
  final rightRoom = viewportWidth - receiverX;
  final needed = bottleHeight + 12;
  if (leftRoom < needed || rightRoom < needed) {
    return rightRoom >= leftRoom ? -1 : 1;
  }
  return sourceX <= receiverX ? 1 : -1;
}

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
  int? turn,
}) {
  final t = progress.clamp(0.0, 1.0);
  final phase = t < .23
      ? t / .23
      : t <= .74
      ? 1.0
      : (1 - t) / .26;
  final direction = turn ?? (dx < 0 ? -1 : 1);
  return PourPose(
    (dx + direction * height * .04) * phase,
    (dy - height * .25) * phase,
    direction * math.pi / 2 * phase,
    t > .23 && t < .74,
  );
}
