// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'motion_frames.dart';
import 'transfer_motion_test.dart' show state;

void main(){
  for(final appearance in ['Dark','Light'])
  for(final reduced in [false,true])
  testWidgets('Transfer instructions are readable from the first frame of each attempt ($appearance, reduced=$reduced)',(tester)async{
    app.appearance.value=appearance;
    addTearDown(()=>app.appearance.value='Dark');
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final send=Completer<Map<String,Object>>();
    int attempts=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='send'){
        attempts++;
        return attempts==1?send.future:state('Tap the NFC corner of your frame',-1);
      }
      if(call.method=='stop')return state('Transfer stopped',-1,busy:false);
      if(call.method=='progress')return state('Tap the NFC corner of your frame',-1);
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(
      theme:ThemeData(platform:TargetPlatform.android,brightness:appearance=='Light'?Brightness.light:Brightness.dark),
      builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(disableAnimations:reduced),child:child!),
      home:Builder(builder:(ctx)=>Scaffold(body:TextButton(
        onPressed:()=>Navigator.of(ctx).push(MaterialPageRoute(builder:(_)=>
          app.Review(onePixelPng(),'Review photo',hardware:'skipper',summary:const Text('Image settings')))),
        child:const Text('Open review'))))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open review'));await tester.pumpAndSettle();
    final title=find.widgetWithText(AppBar,'Send photo');
    expect(title,findsOneWidget);
    final heading=find.descendant(of:title,matching:find.text('Send photo'));
    final titleLeft=tester.getRect(heading).left;
    expect(find.byType(BackButton),findsOneWidget);
    final art=find.byKey(const ValueKey('transfer-artwork'));
    final rect=tester.getRect(art);
    final status=find.byKey(const ValueKey('transfer-status'));
    final primary=find.byKey(const ValueKey('transfer-primary'));
    final stop=find.byKey(const ValueKey('transfer-stop'));
    final dock=find.byKey(const ValueKey('gallery-transfer-dock'));
    Color borderInk(){
      final box=tester.widget<DecoratedBox>(find.descendant(of:dock,matching:find.byType(DecoratedBox)).first);
      return ((box.decoration as BoxDecoration).border as Border).top.color;
    }
    final idleBorder=borderInk();
    BoxDecoration bezel(){
      final frame=find.byWidgetPredicate((w)=>w is DecoratedBox&&w.decoration is BoxDecoration&&
        (w.decoration as BoxDecoration).borderRadius==BorderRadius.circular(app.NeonFramePainter.cornerRadius)&&
        (w.decoration as BoxDecoration).border is Border);
      expect(frame,findsOneWidget);
      return tester.widget<DecoratedBox>(frame).decoration as BoxDecoration;
    }
    final idleBezel=bezel();
    double opacity()=>tester.widgetList<Opacity>(find.ancestor(of:status,matching:find.byType(Opacity)))
      .fold(1.0,(a,b)=>a*b.opacity);
    void check(){
      expect(status,findsOneWidget);
      debugPrint('Transfer first-frame opacity=${opacity()} reduced=$reduced');
      expect(opacity(),closeTo(1,.01));
      expect(tester.getRect(art),rect);
      expect(tester.getRect(heading).left,closeTo(titleLeft,.01),
        reason:'The title should stay anchored when transfer hides or restores Back');
    }
    await tester.tap(primary);await tester.pump();
    expect(attempts,1);
    expect(find.byType(BackButton),findsNothing);
    expect(find.descendant(of:status,matching:find.text('Preparing…')),findsOneWidget);
    check();
    final firstBorder=borderInk();
    final firstBezel=bezel();
    if(reduced){expect(firstBezel,isNot(idleBezel));}
    else{expect(firstBezel,idleBezel,reason:'The bezel should not jump ahead of the room and dock');}
    if(reduced){expect(firstBorder,isNot(idleBorder));}
    else{expect(firstBorder,idleBorder);}
    expect(tester.widget<OutlinedButton>(stop).onPressed,isNull);
    send.complete(state('Tap the NFC corner of your frame',-1));
    await tester.pump();
    expect(find.text('Tap your frame'),findsOneWidget);
    check();
    expect(tester.widget<OutlinedButton>(stop).onPressed,isNotNull);
    await pumpMotion(tester,32);
    final middleBezel=bezel();
    await pumpMotion(tester,48);
    final middleBorder=borderInk();
    await pumpMotion(tester,180);
    final activeBorder=borderInk();
    final activeBezel=bezel();
    expect(activeBezel,isNot(idleBezel));
    if(reduced){expect(middleBezel,activeBezel);expect(firstBezel,activeBezel);}
    else{expect(middleBezel,isNot(idleBezel));expect(middleBezel,isNot(activeBezel));}
    expect(activeBorder,isNot(idleBorder));
    if(reduced){expect(middleBorder,activeBorder);expect(firstBorder,activeBorder);}
    else{expect(middleBorder,isNot(idleBorder));expect(middleBorder,isNot(activeBorder));}
    await tester.tap(stop);await tester.pump();
    if(reduced){expect(bezel(),idleBezel);}
    else{expect(bezel(),activeBezel);}
    await pumpMotion(tester,32);
    if(reduced){expect(bezel(),idleBezel);}
    else{expect(bezel(),isNot(activeBezel));expect(bezel(),isNot(idleBezel));}
    await tester.pumpAndSettle();
    expect(borderInk(),idleBorder);
    expect(bezel(),idleBezel);
    expect(find.text('Transfer stopped'),findsOneWidget);
    expect(find.byType(BackButton),findsOneWidget);
    check();
    await tester.tap(primary);await tester.pump();await tester.pump();
    expect(attempts,2);
    expect(find.text('Tap your frame'),findsOneWidget);
    check();
    expect(tester.widget<OutlinedButton>(stop).onPressed,isNotNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
