import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prisma_pour/main.dart';
import 'package:prisma_pour/ui/bottle.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('abre o jogo, despeja e alterna os modos', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PrismaPourApp());
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Prisma Pour'), findsOneWidget);
    expect(find.byKey(const ValueKey('bottle-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('bottle-3')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('bottle-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('bottle-3')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final tilted = tester
        .widgetList<Transform>(find.byType(Transform))
        .any((widget) => (widget.transform.storage[1] - 1).abs() < .02);
    expect(tilted, isTrue, reason: 'a garrafa inclina 90 graus ao despejar');
    expect(
      tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .any((widget) => widget.painter is PourStreamPainter),
      isTrue,
      reason: 'o líquido deve aparecer entre as duas garrafas',
    );
    await tester.pump(const Duration(milliseconds: 450));
    final source = tester.widget<BottleTile>(
      find.byKey(const ValueKey('bottle-0')),
    );
    final target = tester.widget<BottleTile>(
      find.byKey(const ValueKey('bottle-3')),
    );
    expect(source.layers.length, 3);
    expect(target.layers, [0]);

    await tester.tap(find.text('Desafio crescente'));
    await tester.pump();
    expect(find.text('Fases cada vez mais difíceis.'), findsOneWidget);
    final desafio = tester.widget<BottleTile>(
      find.byKey(const ValueKey('bottle-0')),
    );
    expect(desafio.layers, [0, 1, 0, 2]);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
