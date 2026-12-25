// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Unknown Auto progress has rounded, directional sweep with continuous wrap',(tester)async{
    double phase=.25;
    bool sweep=true,animate=true;
    late StateSetter update;
    const shot=ValueKey('sweep-paint');
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Center(
      child:StatefulBuilder(builder:(_,set){
        update=set;
        return RepaintBoundary(key:shot,child:SizedBox(width:200,height:5,
          child:app.OperationProgressBar(progress:const AlwaysStoppedAnimation(.40),
            flow:AlwaysStoppedAnimation(phase),color:Colors.white,track:Colors.black,
            sweep:sweep,animate:animate)));
      }),
    ))));
    Future<Uint8List> capture()async=>(await tester.runAsync(()async{
      final boundary=tester.renderObject<RenderRepaintBoundary>(find.byKey(shot));
      final image=await boundary.toImage();
      try{return Uint8List.fromList((await image.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List());}
      finally{image.dispose();}
    }))!;
    int px(Uint8List bytes,int x,int y)=>bytes[(y*200+x)*4];
    final before=await capture();
    // The previous hard rectangle painted all five rows fully opaque at
    // both ends. Match the rounded determinate pill and soften its tail.
    debugPrint('Sweep start corner ${px(before,50,0)}, tail ${px(before,54,2)}, leading core ${px(before,88,2)}, end corner ${px(before,93,0)}');
    expect(px(before,50,0),lessThan(100));
    expect(px(before,54,2),inExclusiveRange(130,245));
    expect(px(before,88,2),greaterThan(245));
    expect(px(before,93,0),lessThan(100));
    expect(px(before,48,2),0);
    expect(px(before,95,2),0);
    // Shift exactly 140 pixels to a segment straddling the wrap. Compare
    // both caps and the moving core away from the track's rounded corners.
    update(()=>phase=.95);await tester.pump();
    final wrapped=await capture();
    for(int i=3;i<41;i++){
      final x=(190+i)%200;
      if(x<3||x>196)continue;
      expect(px(wrapped,x,2),closeTo(px(before,50+i,2),2));
    }
    expect(px(wrapped,199,2),closeTo(px(wrapped,0,2),35));
    // High-contrast mode retains the fully opaque pill while it moves.
    addTearDown(()=>app.contrastMode.value=false);
    update((){app.contrastMode.value=true;phase=.25;});await tester.pump();
    final strong=await capture();
    expect(px(strong,54,2),255);
    update((){app.contrastMode.value=false;animate=false;});await tester.pump();
    final still=await capture();
    expect(px(still,5,2),255,reason:'Reduced motion retains a solid, stationary cue');
    expect(px(still,42,2),greaterThan(200));
    expect(px(still,45,2),0);
    update((){sweep=false;animate=true;});await tester.pump();
    final known=await capture();
    expect(px(known,25,2),255);
    expect(px(known,78,2),greaterThan(200));
    expect(px(known,81,2),0,reason:'Confirmed fill never exceeds the reported 40%');
    expect(tester.takeException(),isNull);
  });
}
