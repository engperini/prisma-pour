import 'dart:math' as math;

import 'package:prisma_pour/ui/pour_pose.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void main() {
  final start = pourPose(0, dx: 180, dy: 0, width: 100, height: 170);
  final pouring = pourPose(.5, dx: 180, dy: 0, width: 100, height: 170);
  final left = pourPose(.5, dx: -180, dy: 0, width: 100, height: 170);
  final end = pourPose(1, dx: 180, dy: 0, width: 100, height: 170);
  check(
    start.angle == 0 && start.x == 0 && start.y == 0,
    'source starts upright',
  );
  check(
    (pouring.angle - math.pi / 2).abs() < 1e-9,
    'source rotates exactly 90 degrees toward target',
  );
  check(
    (left.angle + math.pi / 2).abs() < 1e-9,
    'source rotates left toward target',
  );
  check(
    pouring.x > 0 && pouring.x < 180 && pouring.y < 0,
    'source approaches target from above',
  );
  check(pouring.y > -170 * .1, 'tilted bottle clears the text above the board');
  check(
    pouring.stream && !start.stream && !end.stream,
    'stream exists only during pour',
  );
  check(end.angle == 0 && end.x == 0 && end.y == 0, 'source returns upright');
}
