import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game/logic.dart' as game;
import 'pour_pose.dart' show pourRise;

const ink = Color(0xfff4f5ed);
const muted = Color(0xff9db3b4);
const accent = Color(0xffc5f186);
const surface = Color(0xff182b32);

Color colorHex(String hex) =>
    Color(int.parse(hex.substring(1), radix: 16) | 0xff000000);

typedef BottleRun = ({int color, int start, int count});

/// Contiguous equal colors behave like one liquid volume, not separate strips.
List<BottleRun> liquidRuns(List<int> layers, {int hidden = 0}) {
  final runs = <BottleRun>[];
  for (var i = 0; i < layers.length; i++) {
    if ((hidden & (1 << i)) != 0) {
      runs.add((color: -1, start: i, count: 1));
    } else if (runs.isNotEmpty && runs.last.color == layers[i]) {
      final last = runs.removeLast();
      runs.add((color: last.color, start: last.start, count: last.count + 1));
    } else {
      runs.add((color: layers[i], start: i, count: 1));
    }
  }
  return runs;
}

double bottleBodyWidth(double tileWidth) => math.min(tileWidth * .76, 56);
double bottleRimY(double height) => height * 8 / 226;
double corkCapTop(double height) => -height * 5 / 226;
Rect corkRect(Size size) {
  final width = bottleBodyWidth(size.width) * 24 / 68;
  return Rect.fromLTWH(
    size.width / 2 - width / 2,
    corkCapTop(size.height),
    width,
    size.height * 15 / 226,
  );
}

Path corkBodyPath(Size size) {
  final w = size.width, h = size.height;
  return Path()
    ..moveTo(w * .08, h * .16)
    ..quadraticBezierTo(w * .5, -h * .05, w * .92, h * .16)
    ..lineTo(w * .83, h * .84)
    ..quadraticBezierTo(w * .5, h * 1.02, w * .17, h * .84)
    ..close();
}

Rect bottleRimRect(Size size) => Rect.fromCenter(
  center: Offset(size.width / 2, bottleRimY(size.height)),
  width: bottleBodyWidth(size.width) * .48 + 2,
  height: 9,
);

Path bottleFrontRimPath(Size size) {
  final rim = bottleRimRect(size);
  return Path()
    ..moveTo(rim.left, rim.center.dy)
    ..lineTo(rim.right, rim.center.dy)
    ..arcTo(rim, 0, math.pi, false)
    ..close();
}

double bottleLiquidSurface(int count, double height) =>
    height * (216 - 44 * count) / 226;

Path bottleOutline(Size size) {
  final sx = bottleBodyWidth(size.width) / 68;
  final sy = size.height / 226;
  double x(double unit) => size.width / 2 + (unit - 43) * sx;
  double y(double unit) => unit * sy;
  return Path()
    ..moveTo(x(29), y(8))
    ..quadraticBezierTo(x(43), y(5), x(57), y(8))
    ..lineTo(x(57), y(28))
    ..cubicTo(x(70), y(32), x(77), y(38), x(77), y(49))
    ..lineTo(x(77), y(203))
    ..quadraticBezierTo(x(77), y(221), x(63), y(221))
    ..lineTo(x(23), y(221))
    ..quadraticBezierTo(x(9), y(221), x(9), y(203))
    ..lineTo(x(9), y(49))
    ..cubicTo(x(9), y(38), x(16), y(32), x(29), y(28))
    ..close();
}

Path bottleInterior(Size size) {
  final sx = bottleBodyWidth(size.width) / 68;
  final sy = size.height / 226;
  double x(double unit) => size.width / 2 + (unit - 43) * sx;
  double y(double unit) => unit * sy;
  return Path()
    ..moveTo(x(30), y(12))
    ..lineTo(x(56), y(12))
    ..lineTo(x(56), y(29))
    ..cubicTo(x(69), y(34), x(73), y(40), x(73), y(49))
    ..lineTo(x(73), y(202))
    ..quadraticBezierTo(x(73), y(216), x(62), y(216))
    ..lineTo(x(24), y(216))
    ..quadraticBezierTo(x(13), y(216), x(13), y(202))
    ..lineTo(x(13), y(49))
    ..cubicTo(x(13), y(40), x(17), y(34), x(30), y(29))
    ..close();
}

/// A glass silhouette with four liquid layers, glints, neck and a cork seal.
class BottlePainter extends CustomPainter {
  BottlePainter(
    this.layers, {
    this.corkVisible = true,
    this.drainAmount = 0,
    this.drainProgress = 0,
    this.hideTopRun = false,
    this.hidden = 0,
    this.capacity = game.capacity,
  });
  final List<int> layers;
  final bool corkVisible;
  final int drainAmount;
  final double drainProgress;
  final bool hideTopRun;
  final int hidden;
  final int capacity;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final width = bottleBodyWidth(size.width);
    final left = x - width / 2;
    final top = bottleRimY(size.height);
    final bottom = bottleLiquidSurface(0, size.height);
    final body = bottleOutline(size);
    canvas.drawShadow(body, const Color(0xff06141d), 7, false);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xffa8efdf).withValues(alpha: .21),
            const Color(0xffd5f5f0).withValues(alpha: .04),
            const Color(0xffa4dbd4).withValues(alpha: .13),
          ],
        ).createShader(Rect.fromLTWH(left, top, width, bottom - top)),
    );
    canvas.save();
    canvas.clipPath(bottleInterior(size));
    final layerHeight = size.height * 44 / 226 * game.capacity / capacity;
    for (final run in liquidRuns(layers, hidden: hidden)) {
      if (hideTopRun && run.start + run.count == layers.length) continue;
      final spent =
          layerHeight *
          (run.start +
                  run.count -
                  layers.length +
                  drainAmount * pourRise(drainProgress))
              .clamp(0, run.count);
      if (spent >= layerHeight * run.count) continue;
      final y = bottom - layerHeight * (run.start + run.count) + spent;
      final rect = Rect.fromLTWH(
        left + 4,
        y,
        width - 8,
        layerHeight * run.count - spent + 1,
      );
      if (run.color == -1) {
        canvas.drawRect(rect, Paint()..color = const Color(0xff253247));
        final mark = TextPainter(
          text: const TextSpan(
            text: '?',
            style: TextStyle(
              color: muted,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        mark.paint(
          canvas,
          rect.center - Offset(mark.width / 2, mark.height / 2),
        );
        mark.dispose();
        canvas.drawLine(
          rect.bottomLeft,
          rect.bottomRight,
          Paint()..color = const Color(0xff3d4d65),
        );
        continue;
      }
      final c = game.palette[run.color];
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              colorHex(c.hex).withValues(alpha: .78),
              colorHex(c.hex),
              colorHex(c.light).withValues(alpha: .9),
            ],
          ).createShader(rect),
      );
      canvas.drawOval(
        Rect.fromLTWH(left + 4, y - 3, width - 8, 6),
        Paint()..color = colorHex(c.light).withValues(alpha: .65),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(left + 5, top + 27, width * .08, bottom - top),
      Paint()..color = Colors.white.withValues(alpha: .13),
    );
    canvas.restore();
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xffacd6d1).withValues(alpha: .8),
    );
    final rim = bottleRimRect(size);
    canvas.drawOval(rim, Paint()..color = const Color(0xff233c43));
    canvas.drawOval(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xffd5efe7).withValues(alpha: .8),
    );
    canvas.drawOval(
      rim.deflate(2),
      Paint()..color = const Color(0xff102931).withValues(alpha: .78),
    );
    if (corkVisible &&
        layers.length == capacity &&
        layers.every((c) => c == layers.first)) {
      final cap = corkRect(size);
      canvas.save();
      canvas.translate(cap.left, cap.top);
      const CorkPainter().paint(canvas, cap.size);
      canvas.restore();
      const BottleRimFrontPainter().paint(canvas, size);
    }
  }

  @override
  bool shouldRepaint(covariant BottlePainter oldDelegate) =>
      hidden != oldDelegate.hidden ||
      capacity != oldDelegate.capacity ||
      corkVisible != oldDelegate.corkVisible ||
      drainAmount != oldDelegate.drainAmount ||
      drainProgress != oldDelegate.drainProgress ||
      hideTopRun != oldDelegate.hideTopRun ||
      !listEqualsLayers(layers, oldDelegate.layers);
}

/// Liquid falling through the neck and rising on top of the receiver's layers.
class PourFillPainter extends CustomPainter {
  const PourFillPainter({
    required this.layers,
    required this.color,
    required this.amount,
    required this.progress,
    this.hidden = 0,
    this.capacity = game.capacity,
  });
  final int hidden;
  final int capacity;
  final List<int> layers;
  final int color, amount;
  final double progress;

  /// Bottom of the whole color volume, including matching liquid already there.
  double runBottom(Size size) {
    var start = layers.length;
    while (start > 0 &&
        (hidden & (1 << (start - 1))) == 0 &&
        layers[start - 1] == color) {
      start--;
    }
    return bottleLiquidSurface(0, size.height) -
        start * size.height * 44 / 226 * game.capacity / capacity;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final matching = layers.isNotEmpty && layers.last == color;
    if (progress <= 0 && !matching) return;
    final x = size.width / 2;
    final width = bottleBodyWidth(size.width);
    final left = x - width / 2;
    final top = bottleRimY(size.height);
    final bottom = bottleLiquidSurface(0, size.height);
    final layerHeight = size.height * 44 / 226 * game.capacity / capacity;
    final base = bottom - layerHeight * layers.length;
    final surface = base - layerHeight * amount * pourRise(progress);
    final inkColor = game.palette[color];
    canvas.save();
    canvas.clipPath(bottleInterior(size));
    if (matching || progress >= .22) {
      final fill = Rect.fromLTRB(
        left + 4,
        surface,
        left + width - 4,
        runBottom(size),
      );
      canvas.drawRect(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              colorHex(inkColor.hex).withValues(alpha: .78),
              colorHex(inkColor.hex),
              colorHex(inkColor.light).withValues(alpha: .9),
            ],
          ).createShader(fill),
      );
      canvas.drawOval(
        Rect.fromLTWH(left + 4, surface - 3, width - 8, 6),
        Paint()..color = colorHex(inkColor.light).withValues(alpha: .65),
      );
    }
    final streamEnd = progress < .22
        ? top + (base - top) * progress / .22
        : surface;
    if (progress > 0) {
      canvas.drawLine(
        Offset(x, top + 7),
        Offset(x, streamEnd),
        Paint()
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = colorHex(inkColor.light).withValues(alpha: .85),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PourFillPainter oldDelegate) =>
      hidden != oldDelegate.hidden ||
      capacity != oldDelegate.capacity ||
      color != oldDelegate.color ||
      amount != oldDelegate.amount ||
      progress != oldDelegate.progress ||
      !listEqualsLayers(layers, oldDelegate.layers);
}

/// During the fall, the front lip stays still and hides the cork's lower edge.
class CorkSeal extends StatelessWidget {
  const CorkSeal({super.key, required this.bottleSize});
  final Size bottleSize;

  @override
  Widget build(BuildContext context) {
    final cap = corkRect(bottleSize);
    return SizedBox.fromSize(
      size: bottleSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: cap.left,
            top: cap.top,
            child: CorkDrop(bottleSize: bottleSize),
          ),
          Positioned.fill(
            child: CustomPaint(painter: const BottleRimFrontPainter()),
          ),
        ],
      ),
    );
  }
}

/// Falling cork with a soft landing; the final frame matches the painted cap.
class CorkDrop extends StatelessWidget {
  const CorkDrop({super.key, required this.bottleSize});
  final Size bottleSize;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 550),
    curve: Curves.easeInOutCubic,
    builder: (context, progress, child) => Transform.translate(
      offset: Offset(0, -75 * (1 - progress)),
      child: Transform.rotate(
        angle: -.28 * (1 - progress),
        child: Opacity(opacity: (progress / .6).clamp(0.0, 1.0), child: child),
      ),
    ),
    child: CustomPaint(
      key: const ValueKey('cork-flight-paint'),
      size: corkRect(bottleSize).size,
      painter: CorkPainter(),
    ),
  );
}

class CorkPainter extends CustomPainter {
  const CorkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cork = corkBodyPath(size);
    canvas.drawPath(
      cork,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xff895b3d), Color(0xffdfae78), Color(0xff9e6644)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      cork,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xfff3c493),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * .14),
        width: size.width * .8,
        height: size.height * .24,
      ),
      Paint()..color = const Color(0xffe5b987),
    );
  }

  @override
  bool shouldRepaint(covariant CorkPainter oldDelegate) => false;
}

class BottleRimFrontPainter extends CustomPainter {
  const BottleRimFrontPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      bottleFrontRimPath(size),
      Paint()..color = const Color(0xff233c43),
    );
    canvas.drawArc(
      bottleRimRect(size),
      0,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xffd5efe7).withValues(alpha: .8),
    );
  }

  @override
  bool shouldRepaint(covariant BottleRimFrontPainter oldDelegate) => false;
}

/// A short colored stream between the horizontal bottle and the receiving rim.
class PourStreamPainter extends CustomPainter {
  const PourStreamPainter({
    required this.start,
    required this.end,
    required this.color,
    required this.visible,
  });
  final Offset start, end;
  final Color color;
  final bool visible;

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;
    final stroke = Paint()
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: .9);
    canvas.drawLine(start, end, stroke);
    canvas.drawCircle(end, 5, Paint()..color = color.withValues(alpha: .65));
  }

  @override
  bool shouldRepaint(covariant PourStreamPainter oldDelegate) =>
      start != oldDelegate.start ||
      end != oldDelegate.end ||
      color != oldDelegate.color ||
      visible != oldDelegate.visible;
}

bool listEqualsLayers(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

class BottleTile extends StatelessWidget {
  const BottleTile({
    super.key,
    required this.index,
    required this.layers,
    required this.selected,
    required this.onTap,
    this.corkVisible = true,
    this.hideTopRun = false,
    this.hidden = 0,
    this.capacity = game.capacity,
  });
  final int index;
  final List<int> layers;
  final bool selected;
  final VoidCallback? onTap;
  final bool corkVisible;
  final bool hideTopRun;
  final int hidden;
  final int capacity;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label:
        '${capacity == game.capacity ? 'Frasco ${index + 1}' : 'Coletor ${index + 1}: ${layers.length} de $capacity'}: ${layers.isEmpty ? 'vazio' : [for (var i = 0; i < layers.length; i++) (hidden & (1 << i)) != 0 ? 'camada oculta' : game.palette[layers[i]].name].join(', ')}',
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        transform: Matrix4.translationValues(0, selected ? -14 : 0, 0),
        decoration: BoxDecoration(
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: .25),
                    blurRadius: 24,
                  ),
                ]
              : [],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: BottlePainter(
                  layers,
                  corkVisible: corkVisible,
                  hideTopRun: hideTopRun,
                  hidden: hidden,
                  capacity: capacity,
                ),
              ),
            ),
            Positioned(
              top: -15,
              left: 0,
              right: 0,
              child: Text(
                capacity == game.capacity
                    ? '${index + 1}'
                    : '${layers.length}/$capacity',
                textAlign: TextAlign.center,
                style: const TextStyle(color: muted, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
