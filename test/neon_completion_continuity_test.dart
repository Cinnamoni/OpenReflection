// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'motion_frames.dart';

void main(){
  for(final (label,style,moving,tap) in [
    ('Transfer trail',app.NeonFrameStyle.transfer,true,false),
    ('Auto trail',app.NeonFrameStyle.analysis,true,false),
    ('static connection rim',app.NeonFrameStyle.transfer,false,false),
    ('NFC tap cue',app.NeonFrameStyle.transfer,false,true),
  ]){
    testWidgets('Completion keeps the '+label+' on the acceptance frame',(tester)async{
      bool complete=false,active=true;
      int finishes=0;
      late StateSetter update;
      const shot=ValueKey('completion-continuity');
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:Center(
        child:StatefulBuilder(builder:(_,set){
          update=set;
          return RepaintBoundary(key:shot,child:SizedBox(width:240,height:320,
            child:Stack(fit:StackFit.expand,clipBehavior:Clip.none,children:[
              const ColoredBox(color:Color(0xff171923)),
              app.NeonFrame(style:style,active:active,complete:complete,
                // The real Transfer drops showTrail when the state becomes
                // accepted. Auto keeps it until its animation finishes.
                showTrail:moving&&(style==app.NeonFrameStyle.analysis||!complete),
                waitingForTap:tap&&!complete,
                animate:true,lightweight:false,onFinish:(){finishes++;update(()=>active=false);}),
            ])));
        }),
      ))));
      Future<Uint8List> capture()async=>(await tester.runAsync(()async{
        final boundary=tester.renderObject<RenderRepaintBoundary>(find.byKey(shot));
        final image=await boundary.toImage();
        try{
          final bytes=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
          return Uint8List.fromList(bytes.buffer.asUint8List());
        }finally{image.dispose();}
      }))!;
      await tester.pump();await pumpMotion(tester,800);
      final before=await capture();
      update(()=>complete=true);
      await tester.pump(); // same visual clock: acceptance changes only the state
      final onset=await capture();
      int changed=0;for(int i=0;i<before.length;i+=4){
        if(!listEquals(before.sublist(i,i+4),onset.sublist(i,i+4)))changed++;
      }
      expect(changed,0,reason:'Completion must start from the currently visible light, never blink off.');
      expect(finishes,0);
      await pumpMotion(tester,220);
      final glow=await capture();
      expect(listEquals(before,glow),isFalse);
      // Central artwork remains unchanged even at the strongest glow.
      for(int y=60;y<260;y+=5)for(int x=60;x<180;x+=5){
        final i=(y*240+x)*4;
        expect(glow.sublist(i,i+4),before.sublist(i,i+4));
      }
      await pumpMotion(tester,830);await tester.pumpAndSettle();
      expect(finishes,1);
      expect(tester.takeException(),isNull);
    });
  }
}
