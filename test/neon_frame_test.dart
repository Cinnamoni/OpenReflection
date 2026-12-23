import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'motion_frames.dart';

void main() {
  testWidgets('Continuous independent laps, then one full frame glow', (tester) async {
    var complete = false, lightweight = false, finishes = 0;
    late StateSetter update;
    await tester.pumpWidget(MaterialApp(home: Center(child: SizedBox(
        width: 240, height: 320, child: StatefulBuilder(builder: (_, set) {
      update = set;
      return Stack(children: [app.NeonFrame(complete: complete, animate: true,
          lightweight: lightweight, onFinish: () => finishes++)]);
    })))));
    app.NeonFramePainter painter() => tester.widget<CustomPaint>(
        find.byWidgetPredicate((w) => w is CustomPaint &&
            w.painter is app.NeonFramePainter)).painter! as app.NeonFramePainter;
    await tester.pump();
    await pumpMotion(tester, 1600);
    expect(painter().phase, closeTo(.5, .00001));
    update(() => lightweight = true);
    await tester.pump();
    expect(painter().phase, closeTo(.5, .00001));
    await tester.pump(const Duration(milliseconds: 850));
    expect(painter().phase, closeTo(1650 / 3200, .00001));
    await pumpMotion(tester, 1550);
    expect(painter().phase, closeTo(0, .00001));
    expect(painter().glow, 0);
    expect(finishes, 0);
    update(() => complete = true);
    await tester.pump();
    await pumpMotion(tester, 400);
    expect(painter().glow, 1);
    await pumpMotion(tester, 900);
    expect(painter().glow, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(painter().glow, 0);
    expect(finishes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reduced motion settles immediately and cancellation never glows',
      (tester) async {
    var finishes = 0;
    Widget scene(bool active, bool animate, bool complete) => MaterialApp(
        home: Stack(children: [app.NeonFrame(active: active, animate: animate,
            complete: complete, lightweight: false, onFinish: () => finishes++)]));
    await tester.pumpWidget(scene(true, true, false));
    await pumpMotion(tester, 120);
    await tester.pumpWidget(scene(false, true, false));
    await tester.pumpAndSettle();
    expect(finishes, 0);
    await tester.pumpWidget(scene(true, false, false));
    await tester.pumpAndSettle();
    expect(finishes, 0);
    await tester.pumpWidget(scene(true, false, true));
    await tester.pumpAndSettle();
    expect(finishes, 1);
  });
}
