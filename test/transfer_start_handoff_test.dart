// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'motion_frames.dart';
import 'transfer_motion_test.dart' show state;

void main(){
  for(final reduced in [false,true])
  testWidgets('Transfer instructions are readable from the first frame of each attempt (reduced=$reduced)',(tester)async{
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
      builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(disableAnimations:reduced),child:child!),
      home:app.Review(onePixelPng(),'Review photo',hardware:'skipper',summary:const Text('Image settings'))));
    await tester.pumpAndSettle();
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
    double opacity()=>tester.widgetList<Opacity>(find.ancestor(of:status,matching:find.byType(Opacity)))
      .fold(1.0,(a,b)=>a*b.opacity);
    void check(){
      expect(status,findsOneWidget);
      debugPrint('Transfer first-frame opacity=${opacity()} reduced=$reduced');
      expect(opacity(),closeTo(1,.01));
      expect(tester.getRect(art),rect);
    }
    await tester.tap(primary);await tester.pump();
    expect(attempts,1);
    expect(find.descendant(of:status,matching:find.text('Preparing…')),findsOneWidget);
    check();
    final firstBorder=borderInk();
    if(reduced){expect(firstBorder,isNot(idleBorder));}
    else{expect(firstBorder,idleBorder);}
    expect(tester.widget<OutlinedButton>(stop).onPressed,isNull);
    send.complete(state('Tap the NFC corner of your frame',-1));
    await tester.pump();
    expect(find.text('Tap your frame'),findsOneWidget);
    check();
    expect(tester.widget<OutlinedButton>(stop).onPressed,isNotNull);
    await pumpMotion(tester,80);
    final middleBorder=borderInk();
    await pumpMotion(tester,180);
    final activeBorder=borderInk();
    expect(activeBorder,isNot(idleBorder));
    if(reduced){expect(middleBorder,activeBorder);expect(firstBorder,activeBorder);}
    else{expect(middleBorder,isNot(idleBorder));expect(middleBorder,isNot(activeBorder));}
    await tester.tap(stop);await tester.pumpAndSettle();
    expect(borderInk(),idleBorder);
    expect(find.text('Transfer stopped'),findsOneWidget);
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
