import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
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
    await pumpMotion(tester, 280);
    expect(painter().glow, 1);
    await pumpMotion(tester, 400);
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
  testWidgets('Auto reuses Transfer frame motion with clear artwork and a violet accent',
      (tester) async {
    var active = false, complete = false, finishes = 0;
    var style = app.NeonFrameStyle.transfer;
    late StateSetter update;
    const shot = ValueKey('shared-frame-artwork');
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(
      child: StatefulBuilder(builder: (_, set) {
        update = set;
        return RepaintBoundary(key: shot, child: SizedBox(width: 240, height: 320,
          child: Stack(fit: StackFit.expand, clipBehavior: Clip.none, children: [
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
                colors: [Colors.teal, Colors.amber],
                begin: Alignment.topLeft, end: Alignment.bottomRight))),
            app.NeonFrame(active: active, complete: complete, style: style,
                animate: true, lightweight: false, onFinish: () => finishes++),
          ]),
        ));
      }),
    ))));
    Future<Uint8List> capture() async => (await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(shot));
      final image = await boundary.toImage();
      try {
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        return Uint8List.fromList(bytes.buffer.asUint8List());
      } finally {image.dispose();}
    }))!;
    app.NeonFramePainter painter() => tester.widget<CustomPaint>(
      find.byWidgetPredicate((w)=>w is CustomPaint&&w.painter is app.NeonFramePainter)
    ).painter! as app.NeonFramePainter;
    await tester.pump();
    final original = await capture();
    void expectArtworkClear(Uint8List rendered) {
      // Keep the actual image visible during analysis, not under a mosaic.
      for (var y = 40; y < 280; y += 3) {
        for (var x = 40; x < 200; x += 3) {
          final k = (y * 240 + x) * 4;
          expect(rendered.sublist(k, k + 4), original.sublist(k, k + 4));
        }
      }
    }
    update(()=>active=true);await tester.pump();await pumpMotion(tester,800);
    final transfer=await capture();
    expect(painter().style,app.NeonFrameStyle.transfer);
    expect(painter().glow,0);
    expect(painter().phase,closeTo(.25,.0001));
    expect(listEquals(original,transfer),isFalse);
    expectArtworkClear(transfer);
    final clock=tester.state(find.byType(app.NeonFrame));
    update(()=>style=app.NeonFrameStyle.analysis);await tester.pump();
    final auto=await capture();
    expect(tester.state(find.byType(app.NeonFrame)),same(clock));
    expect(painter().phase,closeTo(.25,.0001));
    expect(painter().style,app.NeonFrameStyle.analysis);
    expect(painter().waitingForTap,isFalse);
    expect(listEquals(transfer,auto),isFalse,reason:'Auto has its own light accent');
    expectArtworkClear(auto);
    update(()=>complete=true);await tester.pump();await pumpMotion(tester,280);
    expect(painter().glow,1);
    expectArtworkClear(await capture());
    await tester.pumpAndSettle();
    expect(finishes,1);
    expect(listEquals(await capture(),original),isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
