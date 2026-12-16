import 'dart:math' as math;

import 'package:prisma_pour/ui/pour_pose.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void main() {
  check(
    selectPourTurn(
          receiverX: 180,
          viewportWidth: 390,
          bottleHeight: 188,
          sourceX: 55,
        ) ==
        -1,
    'a garrafa usa o lado com espaço quando a boca está perto do centro',
  );
  check(
    selectPourTurn(
          receiverX: 335,
          viewportWidth: 390,
          bottleHeight: 188,
          sourceX: 55,
        ) ==
        1,
    'a garrafa perto da borda direita aponta para o centro',
  );
  final start = pourPose(0, dx: 180, dy: 0, width: 100, height: 170);
  final pouring = pourPose(.5, dx: 180, dy: 0, width: 100, height: 170);
  final left = pourPose(.5, dx: -180, dy: 0, width: 100, height: 170);
  final inward = pourPose(
    .5,
    dx: 180,
    dy: 0,
    width: 100,
    height: 170,
    turn: -1,
  );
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
    (pouring.x - 170 * .04 - 180).abs() < 1e-9,
    'tilted mouth aligns exactly with receiving mouth',
  );
  check(
    (inward.angle + math.pi / 2).abs() < 1e-9 &&
        (inward.x + 170 * .04 - 180).abs() < 1e-9,
    'tilt can face into available screen space',
  );
  check(
    (pouring.y + 170 * .25).abs() < 1e-9,
    'source lip sits above receiver for a short vertical stream',
  );
  check(
    pourPose(.25, dx: 180, dy: 0, width: 100, height: 170).stream &&
        pourPose(.7, dx: 180, dy: 0, width: 100, height: 170).stream,
    'bottle remains horizontal while liquid flows',
  );
  check(
    pouring.stream && !start.stream && !end.stream,
    'stream exists only during pour',
  );
  check(end.angle == 0 && end.x == 0 && end.y == 0, 'source returns upright');
  check(
    pourFillProgress(.1) == 0 && pourFillProgress(.74) == 1,
    'liquid only fills during the horizontal hold',
  );
  final midFill = pourFillProgress(.5);
  check(midFill > 0 && midFill < 1, 'liquid moves gradually');
  check(
    pourRise(midFill) > 0 && pourRise(midFill) < 1,
    'surface rises gradually after the stream reaches the liquid',
  );
}
