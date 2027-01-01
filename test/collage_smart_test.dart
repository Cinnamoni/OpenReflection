import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main() {
  test('Smart layout finds a lossless pair and keeps order on ties', () {
    final pair = app.smartCollage(
        [const Size(1200, 800), const Size(1200, 800)],
        margin: 0, gap: 0);
    expect(pair.visible, closeTo(1, 1e-8));
    expect(pair.order, [0, 1]);
    final photos = List.generate(12, (i) => Size(100 + i * 50, 600 - i * 30));
    final plan = app.smartCollage(photos);
    expect(plan.order.toSet(), Set.of(List.generate(12, (i) => i)));
    expect(plan.visible, inInclusiveRange(0, 1));
  });
  test('dragging the seam preserves gutter, snaps and clamps', () {
    const canvas = Size(1200, 1600);
    final cells = app.collagePlan(2, 0, 42, 20, 0).map((e) => e.frame).toList();
    final seam = app.collageDividers(cells, 20).single;
    expect(seam.move(805, canvas), cells);
    final result = seam.move(-500, canvas);
    expect(result.first.height, 96);
    expect(result.last.top - result.first.bottom, 20);
    expect(result.last.bottom, cells.last.bottom);
  });
}
