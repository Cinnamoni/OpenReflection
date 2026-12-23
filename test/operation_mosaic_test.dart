import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'motion_frames.dart';

void main() {
  test('One unique, aligned tile per percent, with diagonal back faces', () {
    const frame = Rect.fromLTWH(25, 30, 300, 400);
    expect(app.MosaicPlan.cells.toSet(), equals(Set.of(List.generate(100, (i) => i))));
    for (var i = 0; i < 100; i++) {
      final rect = app.MosaicPlan.tile(frame, i);
      expect(rect.size, const Size(30, 40));
      expect(frame.contains(rect.center), isTrue);
      expect(app.MosaicPlan.flip(i, 0), 0);
      expect(app.MosaicPlan.flip(i, 924), 1);
      expect(app.MosaicPlan.count(i + .99, complete: false), i);
    }
    expect(app.MosaicPlan.count(100, complete: false), 99);
    expect(app.MosaicPlan.count(100, complete: true), 100);
    expect(app.MosaicPlan.flip(0, 210), .5);
    expect(app.MosaicPlan.flip(99, 210), 0);
  });

  for (final animate in [true, false]) {
    testWidgets('Mosaic lands once per percent and finishes once (motion $animate)',
        (tester) async {
      final progress = AnimationController(vsync: tester);
      addTearDown(progress.dispose);
      var complete = false, percent = 0, finished = 0;
      late StateSetter update;
      await tester.pumpWidget(MaterialApp(home: Center(child: SizedBox(
          width: 240, height: 320, child: StatefulBuilder(builder: (_, set) {
        update = set;
        return app.OperationMosaic(progress: progress, percent: percent,
            complete: complete, animate: animate, lightweight: false,
            onFinish: () => finished++);
      })))));
      app.MosaicTilePainter painter() => tester.widget<CustomPaint>(
          find.byWidgetPredicate((w) => w is CustomPaint &&
              w.painter is app.MosaicTilePainter)).painter! as app.MosaicTilePainter;
      expect(painter().tiles, 0);
      for (final n in [1, 10, 10, 38, 99, 100]) {
        update(() => percent = n);
        await tester.pump();
        progress.value = n / 100;
        await tester.pump(const Duration(milliseconds: 16));
        expect(painter().tiles, n.clamp(0, 99));
        expect(painter().revealMillis, lessThan(0));
        expect(finished, 0);
      }
      update(() => complete = true);
      await tester.pump();
      if (animate) {
        await pumpMotion(tester, 480);
        expect(painter().tiles, 100);
        expect(painter().revealMillis, lessThan(0));
        await pumpMotion(tester, 550);
        expect(painter().revealMillis, inExclusiveRange(0, 924));
        expect(finished, 0);
      } else {
        expect(finished, 1);
      }
      await tester.pumpAndSettle();
      expect(finished, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  }
}
