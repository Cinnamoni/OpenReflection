// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'motion_frames.dart';
import 'transfer_motion_test.dart' show state;

void main(){
  for(final reduced in [false,true])
  testWidgets('NFC guide moves away without blinking at frame detection (reduced: $reduced)',(tester)async{
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final detected=Completer<Map<String,Object>>();
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int polls=0;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='send')return state('Tap the NFC corner of your frame',-1);
      if(call.method=='progress'){
        polls++;
        return polls==1?detected.future:state('Connecting to frame',-1);
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(
      builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(disableAnimations:reduced),child:child!),
      home:app.Review(onePixelPng(),'Review photo',hardware:'skipper')));
    await tester.pumpAndSettle();
    final artwork=find.byKey(const ValueKey('transfer-artwork'));
    final rect=tester.getRect(artwork);
    await tester.tap(find.byKey(const ValueKey('transfer-primary')));
    await tester.pump();
    await pumpMotion(tester,650);
    expect(polls,1);
    final status=find.byKey(const ValueKey('transfer-status'));
    final paint=find.descendant(of:status,matching:find.byWidgetPredicate((w)=>
      w is RepaintBoundary&&w.child is CustomPaint&&
      (w.child as CustomPaint).painter.runtimeType.toString()=='_ConnectionGuide'));
    expect(paint,findsOneWidget);
    Future<int> phoneLeft()async=>(await tester.runAsync(()async{
      final image=await tester.renderObject<RenderRepaintBoundary>(paint).toImage();
      try{
        final data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
        // In the lower half beyond the frame (x>67) there is only the
        // phone silhouette, not the NFC rings or middle-row signal dots.
        int left=image.width;
        for(int y=48;y<64;y++){
          for(int x=68;x<image.width;x++){
            if(data[(y*image.width+x)*4+3]>128&&x<left)left=x;
          }
        }
        return left;
      }finally{image.dispose();}
    }))!;
    double opacity(){
      final ancestors=find.ancestor(of:paint,matching:find.byType(Opacity));
      final values=tester.widgetList<Opacity>(ancestors).map((w)=>w.opacity);
      return values.fold(1.0,(a,b)=>a*b);
    }
    final before=await phoneLeft();
    expect(before,lessThan(108));
    expect(opacity(),closeTo(1,.01));
    detected.complete(state('Move your phone away from the NFC corner',-1));
    await tester.pump(); // exact same clock, new confirmed native phase
    debugPrint('Connection phone before=$before, handoff opacity=${opacity()}, reduced=$reduced');
    expect(find.text('Frame detected'),findsOneWidget);
    expect(tester.getRect(artwork),rect);
    expect(opacity(),closeTo(1,.01),reason:'guide must not flash away between connection steps');
    final first=await phoneLeft();
    debugPrint('Connection phone first=$first');
    if(reduced){
      expect(first,closeTo(108,2));
    }else{
      expect(first,closeTo(before,1),reason:'keep the last visible phone position at detection');
      await pumpMotion(tester,80);
      final middle=await phoneLeft();
      expect(middle,greaterThan(before));expect(middle,lessThan(108));
    }
    await pumpMotion(tester,300);
    expect(await phoneLeft(),closeTo(108,2));
    expect(find.text('Connecting'),findsOneWidget);
    expect(opacity(),closeTo(1,.01));
    await pumpMotion(tester,300);
    expect(await phoneLeft(),closeTo(108,2),reason:'do not move back towards the frame after detection');
    expect(tester.getRect(artwork),rect);
    expect(tester.widget<OutlinedButton>(find.byKey(const ValueKey('transfer-stop'))).onPressed,isNotNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
