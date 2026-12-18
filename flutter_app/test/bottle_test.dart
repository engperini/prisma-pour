import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prisma_pour/ui/bottle.dart';

void main() {
  test('glass silhouette matches the reference bottle proportions', () {
    final outline = bottleOutline(const Size(108, 188)).getBounds();
    expect(outline.width, closeTo(56, .1));
    expect(outline.top, lessThan(8));
    expect(outline.bottom, greaterThan(182));
  });

  test('bottle remains slim in a wide three-column mobile tile', () {
    expect(bottleBodyWidth(108), closeTo(56, .01));
    expect(bottleBodyWidth(50), closeTo(38, .01));
    expect(bottleRimY(188), closeTo(6.655, .01));
    expect(bottleLiquidSurface(4, 188), closeTo(33.27, .1));
  });

  test('same-color incoming fill repaints the whole combined volume', () {
    const fill = PourFillPainter(
      layers: [2, 2],
      color: 2,
      amount: 1,
      progress: .7,
    );
    expect(
      fill.runBottom(const Size(108, 188)),
      closeTo(bottleLiquidSurface(0, 188), .01),
    );
    const separate = PourFillPainter(
      layers: [0],
      color: 2,
      amount: 1,
      progress: .7,
    );
    expect(
      separate.runBottom(const Size(108, 188)),
      closeTo(bottleLiquidSurface(1, 188), .01),
    );
  });

  test('cork fits inside the opening and barely enters the neck', () {
    const size = Size(108, 188);
    final cap = corkRect(size);
    final mouth = bottleRimY(size.height);
    expect(cap.width, lessThan((bottleBodyWidth(size.width) * .48 + 2) * .8));
    expect(cap.width, greaterThan(18));
    expect(cap.top, lessThan(mouth));
    expect(cap.bottom, lessThan(mouth + 4));
    expect(cap.center.dx, closeTo(size.width / 2, .01));
  });

  test('front glass lip covers the lower part of a fitted cork', () {
    const size = Size(108, 188);
    final cap = corkRect(size);
    final lip = bottleFrontRimPath(size).getBounds();
    expect(lip.left, lessThan(cap.left));
    expect(lip.right, greaterThan(cap.right));
    expect(lip.top, greaterThan(cap.top));
    expect(lip.bottom, greaterThan(cap.top + cap.height * .6));
  });

  test('cork narrows into the neck instead of covering the rim', () {
    final body = corkBodyPath(const Size(20, 13));
    expect(body.contains(const Offset(3, 4)), isTrue);
    expect(body.contains(const Offset(3, 12)), isFalse);
    expect(body.contains(const Offset(10, 12)), isTrue);
  });

  testWidgets('front glass lip paints above the falling cork', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: CorkSeal(bottleSize: Size(108, 188))),
      ),
    );
    final painters = tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(CorkSeal),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((widget) => widget.painter.runtimeType)
        .toList();
    expect(painters, [CorkPainter, BottleRimFrontPainter]);
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('cork falls and rests exactly on the permanent cap', (
    tester,
  ) async {
    const key = ValueKey('cork-flight-paint');
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: Stack(
            children: [
              Positioned(
                left: 30,
                top: 70,
                child: CorkDrop(bottleSize: Size(108, 188)),
              ),
            ],
          ),
        ),
      ),
    );
    final start = tester.getTopLeft(find.byKey(key)).dy;
    await tester.pump(const Duration(milliseconds: 275));
    final mid = tester.getTopLeft(find.byKey(key)).dy;
    await tester.pump(const Duration(milliseconds: 275));
    final end = tester.getTopLeft(find.byKey(key)).dy;
    expect(start, lessThan(end - 60));
    expect(mid, greaterThan(start + 15));
    expect(
      mid,
      lessThan(end - 18),
      reason: 'a rolha deve cair visivelmente, não saltar para a boca',
    );
    expect(end, closeTo(70, .01));
    expect(
      tester.getSize(find.byKey(key)).width,
      closeTo(corkRect(const Size(108, 188)).width, .01),
    );
    expect(corkCapTop(188), closeTo(corkRect(const Size(108, 188)).top, .01));
  });

  test('equal adjacent layers form one liquid volume with one surface', () {
    expect(liquidRuns([0, 0, 1, 1, 1]), [
      (color: 0, start: 0, count: 2),
      (color: 1, start: 2, count: 3),
    ]);
    expect(liquidRuns(<int>[]), isEmpty);
  });
}
