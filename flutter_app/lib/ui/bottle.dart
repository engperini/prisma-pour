import 'package:material_ui/material_ui.dart';

import '../game/logic.dart' as game;

const ink = Color(0xfff4f5ed);
const muted = Color(0xff9db3b4);
const accent = Color(0xffc5f186);
const surface = Color(0xff182b32);

Color colorHex(String hex) =>
    Color(int.parse(hex.substring(1), radix: 16) | 0xff000000);

/// A glass silhouette with four liquid layers, glints, neck and a cork seal.
class BottlePainter extends CustomPainter {
  BottlePainter(this.layers, {this.corkVisible = true});
  final List<int> layers;
  final bool corkVisible;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final width = size.width * .76;
    final left = x - width / 2;
    final neck = width * .62;
    final top = size.height * .15;
    final bottom = size.height * .92;
    final body = Path()
      ..moveTo(x - neck / 2, top + 10)
      ..lineTo(x - neck / 2, top + 24)
      ..lineTo(left + 3, top + 31)
      ..lineTo(left, bottom - 13)
      ..quadraticBezierTo(left, bottom, left + 13, bottom)
      ..lineTo(left + width - 13, bottom)
      ..quadraticBezierTo(left + width, bottom, left + width, bottom - 13)
      ..lineTo(left + width - 3, top + 31)
      ..lineTo(x + neck / 2, top + 24)
      ..lineTo(x + neck / 2, top + 10)
      ..close();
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
    canvas.clipPath(body);
    final layerHeight = (bottom - (top + 33)) / 4;
    for (var i = 0; i < layers.length; i++) {
      final c = game.palette[layers[i]];
      final y = bottom - layerHeight * (i + 1);
      final rect = Rect.fromLTWH(left + 4, y, width - 8, layerHeight + 1);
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
    final rim = RRect.fromRectAndRadius(
      Rect.fromLTWH(x - neck / 2 - 3, top + 4, neck + 6, 12),
      const Radius.circular(6),
    );
    canvas.drawRRect(rim, Paint()..color = const Color(0xff78a4a4));
    canvas.drawRRect(rim.deflate(2), Paint()..color = const Color(0xffd2e9de));
    if (corkVisible &&
        layers.length == game.capacity &&
        layers.every((c) => c == layers.first)) {
      final cork = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - neck * .46, top - 9, neck * .92, 23),
        const Radius.circular(5),
      );
      canvas.drawRRect(
        cork,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xff895b3d), Color(0xffdfae78), Color(0xff9e6644)],
          ).createShader(cork.outerRect),
      );
      canvas.drawRRect(
        cork,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xfff3c493),
      );
    }
  }

  @override
  bool shouldRepaint(covariant BottlePainter oldDelegate) =>
      corkVisible != oldDelegate.corkVisible ||
      !listEqualsLayers(layers, oldDelegate.layers);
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
  });
  final int index;
  final List<int> layers;
  final bool selected;
  final VoidCallback? onTap;
  final bool corkVisible;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label:
        'Frasco ${index + 1}: ${layers.isEmpty ? 'vazio' : layers.map((c) => game.palette[c].name).join(', ')}',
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
        child: Column(
          children: [
            Text(
              '${index + 1}',
              style: const TextStyle(color: muted, fontSize: 11),
            ),
            Expanded(
              child: CustomPaint(
                painter: BottlePainter(layers, corkVisible: corkVisible),
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
