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

  test('equal adjacent layers form one liquid volume with one surface', () {
    expect(liquidRuns([0, 0, 1, 1, 1]), [
      (color: 0, start: 0, count: 2),
      (color: 1, start: 2, count: 3),
    ]);
    expect(liquidRuns(<int>[]), isEmpty);
  });
}
