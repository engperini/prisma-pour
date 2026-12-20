import 'dart:convert';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prisma_pour/main.dart';
import 'package:prisma_pour/game/logic.dart' as game;
import 'package:prisma_pour/ui/bottle.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> enterCasual(WidgetTester tester) async {
  await tester.tap(find.text('Jogar Casual'));
  await tester.pumpAndSettle();
}

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.text('Configurações'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Especialista esconde as camadas e revela a nova superfície', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PrismaPourApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desafio Especialista'));
    await tester.pumpAndSettle();
    expect(find.text('01 / 06'), findsOneWidget);
    final first = find.byKey(const ValueKey('bottle-0'));
    expect(
      find.descendant(
        of: first,
        matching: find.bySemanticsLabel(RegExp('oculta')),
      ),
      findsOneWidget,
    );
    final target = find.byKey(const ValueKey('bottle-4'));
    await tester.tap(first);
    await tester.tap(target);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    expect(tester.widget<BottleTile>(target).layers, [1]);
    Future<void> pour(int from, int to) async {
      await tester.tap(find.byKey(ValueKey('bottle-$from')));
      await tester.tap(find.byKey(ValueKey('bottle-$to')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));
      await tester.pumpAndSettle();
    }

    await pour(1, 5);
    await pour(1, 0);
    expect(tester.widget<BottleTile>(first).layers, [1, 3, 0, 0]);
    expect(
      find.bySemanticsLabel(RegExp('Frasco 1: .*Coral, Coral')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const PrismaPourApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desafio Especialista'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('Frasco 1: .*Coral, Coral')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Especialista oferece a sexta fase com dois coletores altos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'prisma-pour-flutter-mode': 'especialista',
      'prisma-pour-save-especialista': jsonEncode({
        'level': 5,
        'board': [
          ...game.expertLevels[2],
          [0, 0, 0, 0],
          [1, 1, 1, 1],
        ],
        'moves': 0,
      }),
    });
    await tester.pumpWidget(const PrismaPourApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desafio Especialista'));
    await tester.pumpAndSettle();
    expect(find.text('06 / 06'), findsOneWidget);
    final tall = find.bySemanticsLabel(RegExp('Coletor 9: 4 de 8'));
    final regular = find.byKey(const ValueKey('bottle-1'));
    expect(tall, findsOneWidget);
    expect(
      tester.getSize(tall).height,
      greaterThan(tester.getSize(regular).height),
    );
    await tester.tap(regular);
    await tester.tap(tall);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    expect(find.bySemanticsLabel(RegExp('Coletor 9: 5 de 8')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'na última fase do Desafio o despejo não repinta a grade estática',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final levels = game.modeLevels('desafio');
      final board = levels.last;
      SharedPreferences.setMockInitialValues({
        'prisma-pour-mode': 'desafio',
        'prisma-pour-sound': 'off',
        'prisma-pour-save-desafio': jsonEncode({
          'level': levels.length - 1,
          'board': board,
          'moves': 0,
        }),
      });
      await tester.pumpWidget(const PrismaPourApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Desafio crescente'));
      await tester.pumpAndSettle();
      expect(find.text('08 / 08'), findsOneWidget);
      expect(find.byType(BottleTile), findsNWidgets(board.length));
      await tester.tap(find.byKey(const ValueKey('bottle-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('bottle-7')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final rack = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('static-bottle-rack')),
      );
      final layer = rack.debugLayer! as OffsetLayer;
      final staticPaint = layer.firstChild;
      expect(staticPaint, isNotNull);
      final symmetricPaints = rack.debugSymmetricPaintCount;
      final asymmetricPaints = rack.debugAsymmetricPaintCount;
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(layer.firstChild, same(staticPaint));
        expect(rack.debugSymmetricPaintCount, symmetricPaints);
      }
      expect(rack.debugAsymmetricPaintCount, greaterThan(asymmetricPaints));
      await tester.pump(const Duration(milliseconds: 950));
      final target = tester.widget<BottleTile>(
        find.byKey(const ValueKey('bottle-7')),
      );
      expect(target.layers, game.move(board, 0, 7)!.board[7]);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'menu e partida são telas distintas e o Voltar do sistema preserva o jogo',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const PrismaPourApp());
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('bottle-0')), findsNothing);
      expect(find.text('Ranking'), findsOneWidget);
      expect(find.text('Configurações'), findsOneWidget);
      expect(find.text('Estatísticas'), findsOneWidget);

      await tester.tap(find.text('Jogar Casual'));
      await tester.pumpAndSettle();
      expect(find.text('Ranking'), findsNothing);
      expect(find.byTooltip('Voltar ao menu'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('bottle-0')));
      await tester.tap(find.byKey(const ValueKey('bottle-3')));
      await tester.pump();
      // Saída também funciona durante a animação, sem perder o movimento.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.text('Ranking'), findsOneWidget);
      expect(find.byKey(const ValueKey('bottle-0')), findsNothing);

      await tester.tap(find.text('Jogar Casual'));
      await tester.pumpAndSettle();
      final target = tester.widget<BottleTile>(
        find.byKey(const ValueKey('bottle-3')),
      );
      expect(target.layers, [0]);
      await tester.tap(find.byTooltip('Voltar ao menu'));
      await tester.pumpAndSettle();
      expect(find.text('Ranking'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('botão de som alterna e mantém preferência', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PrismaPourApp());
    await tester.pump(const Duration(milliseconds: 150));
    await openSettings(tester);
    expect(find.byTooltip('Desativar som'), findsOneWidget);
    await tester.tap(find.byTooltip('Desativar som'));
    await tester.pump();
    expect(find.byTooltip('Ativar som'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('prisma-pour-sound'), 'off');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const PrismaPourApp());
    await tester.pump(const Duration(milliseconds: 150));
    await openSettings(tester);
    expect(find.byTooltip('Ativar som'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('no celular os cinco frascos ocupam duas linhas largas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PrismaPourApp());
    await tester.pump(const Duration(milliseconds: 150));
    await enterCasual(tester);
    final first = find.byKey(const ValueKey('bottle-0'));
    final third = find.byKey(const ValueKey('bottle-2'));
    final fourth = find.byKey(const ValueKey('bottle-3'));
    expect(tester.getTopLeft(third).dy, tester.getTopLeft(first).dy);
    expect(
      tester.getTopLeft(fourth).dy,
      greaterThan(tester.getTopLeft(first).dy),
    );
    expect(tester.getSize(first).width, greaterThan(90));
    final backdrop = tester.widget<Container>(
      find.byKey(const ValueKey('game-backdrop')),
    );
    expect((backdrop.decoration as BoxDecoration).gradient, isNotNull);
    expect(
      tester.getTopLeft(first).dy,
      lessThan(445),
      reason: 'tabuleiro aparece sem rolar, na altura do HTML original',
    );
    expect(
      tester.getTopLeft(find.text('1').first).dy,
      lessThan(tester.getTopLeft(first).dy),
      reason: 'o número fica acima da garrafa, como no HTML',
    );
    expect(tester.getBottomRight(fourth).dy, lessThan(844));
    expect(tester.getBottomRight(find.text('↶ Desfazer')).dy, lessThan(844));
    expect(find.text('Ranking'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('durante união da mesma cor, a superfície antiga fica oculta', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PrismaPourApp());
    await tester.pump(const Duration(milliseconds: 150));
    await enterCasual(tester);
    await tester.tap(find.byKey(const ValueKey('bottle-0')));
    await tester.tap(find.byKey(const ValueKey('bottle-3')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.tap(find.byKey(const ValueKey('bottle-1')));
    await tester.tap(find.byKey(const ValueKey('bottle-0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    final painters = tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byKey(const ValueKey('bottle-0')),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((widget) => widget.painter)
        .whereType<BottlePainter>();
    expect(painters.single.hideTopRun, isTrue);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('vitória abre diálogo central e avança de fase sem rolar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PrismaPourApp());
    await tester.pump(const Duration(milliseconds: 150));
    await enterCasual(tester);
    const route = <(int, int)>[
      (0, 3),
      (1, 0),
      (2, 1),
      (2, 3),
      (0, 2),
      (1, 0),
      (1, 3),
      (2, 1),
      (0, 2),
      (0, 3),
    ];
    for (final (from, to) in route) {
      await tester.tap(find.byKey(ValueKey('bottle-$from')));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('bottle-$to')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1350));
      await tester.pump(const Duration(milliseconds: 750));
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('win-overlay')), findsOneWidget);
    expect(find.text('NÍVEL CONCLUÍDO'), findsOneWidget);
    final next = find.text('Próximo desafio →');
    expect(tester.getCenter(next).dy, lessThan(844));
    await tester.tap(next);
    await tester.pump();
    expect(find.byKey(const ValueKey('win-overlay')), findsNothing);
    expect(find.text('02 / 05'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('abre o jogo, despeja e alterna os modos', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PrismaPourApp());
    await tester.pump(const Duration(milliseconds: 150));
    await enterCasual(tester);
    expect(find.text('Casual'), findsOneWidget);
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
    final stream = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((widget) => widget.painter)
        .whereType<PourStreamPainter>()
        .first;
    expect(
      (stream.start.dx - stream.end.dx).abs(),
      lessThan(1),
      reason: 'líquido cai da boca sobre a boca do frasco de destino',
    );
    await tester.pump(const Duration(milliseconds: 450));
    expect(
      tester
          .widget<BottleTile>(find.byKey(const ValueKey('bottle-0')))
          .layers
          .length,
      4,
      reason: 'o despejo dura tempo suficiente para mostrar o líquido fluindo',
    );
    expect(
      tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((widget) => widget.painter)
          .whereType<PourFillPainter>()
          .any(
            (painter) =>
                painter.progress > 0 &&
                painter.progress < 1 &&
                painter.amount == 1,
          ),
      isTrue,
      reason: 'o frasco de destino enche gradualmente',
    );
    expect(
      tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((widget) => widget.painter)
          .whereType<BottlePainter>()
          .any(
            (painter) =>
                painter.drainAmount == 1 &&
                painter.drainProgress > 0 &&
                painter.drainProgress < 1,
          ),
      isTrue,
      reason: 'o frasco inclinado perde líquido durante o despejo',
    );
    await tester.pump(const Duration(milliseconds: 550));
    final source = tester.widget<BottleTile>(
      find.byKey(const ValueKey('bottle-0')),
    );
    final target = tester.widget<BottleTile>(
      find.byKey(const ValueKey('bottle-3')),
    );
    expect(source.layers.length, 3);
    expect(target.layers, [0]);

    await tester.tap(find.byTooltip('Voltar ao menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desafio crescente'));
    await tester.pumpAndSettle();
    expect(find.text('Desafio crescente'), findsOneWidget);
    final desafio = tester.widget<BottleTile>(
      find.byKey(const ValueKey('bottle-0')),
    );
    expect(desafio.layers, [0, 1, 0, 2]);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
