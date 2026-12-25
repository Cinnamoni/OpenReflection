// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final control in ['slider','divider'])
  for(final failed in [false,true])
  testWidgets('Home settles an active $control and prevents later pointer updates during the save (failed=$failed)',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final saveGate=Completer<bool>();
    String? savedId,savedState,heldState;
    bool holdSave=false;
    Map last={};
    int drafts=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':return savedId==null?[]:[[savedId,1700000000000,png]];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'draft':drafts++;return {'texture':22};
        case 'snapshot':case 'inkProof':return png;
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'saveProject':
          final record=Map.of(call.arguments as Map);
          if(holdSave){heldState=record['state'];if(!await saveGate.future)return false;}
          savedId=record['id'];savedState=record['state'];return true;
        case 'openProject':return savedState;
        case 'releaseSource':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    addTearDown((){if(!saveGate.isCompleted)saveGate.complete(false);});
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    final slider=find.byKey(const ValueKey('value-Brightness'));
    final divider=find.byIcon(Icons.swap_horiz);
    if(control=='slider')await tap(find.text('Adjust'));
    else await tap(find.text('Pin A'));
    final finger=await tester.startGesture(tester.getCenter(control=='slider'?slider:divider),pointer:5);
    await finger.moveBy(const Offset(35,0));await tester.pump(const Duration(milliseconds:16));
    await finger.moveBy(const Offset(10,0));await tester.pump(const Duration(milliseconds:16));
    final settled=control=='slider'?tester.widget<Slider>(slider).value:tester.getCenter(divider).dx;
    expect(settled,greaterThan(0));
    holdSave=true;
    await tester.tap(find.byTooltip('Home'),pointer:6);await tester.pump();
    expect(heldState,isNotNull);
    final snap=jsonDecode(heldState!) as Map;
    if(control=='slider')expect(snap['edit']['Brightness'],settled);
    else expect(snap['split'],greaterThan(.5));
    expect(tester.widget<IconButton>(find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Home')).onPressed,isNull);
    final before=drafts;
    await finger.moveBy(const Offset(24,0));await tester.pump(const Duration(milliseconds:16));
    final visible=control=='slider'?tester.widget<Slider>(slider).value:tester.getCenter(divider).dx;
    expect(visible,closeTo(settled,.01),reason:'A held pointer must not edit the photo after navigation starts saving it');
    expect(drafts,before,reason:'No new draft may be requested during the navigation save');
    await finger.up();await tester.pump();
    saveGate.complete(!failed);await tester.pumpAndSettle();
    holdSave=false;
    if(failed){
      expect(find.text('Could not save project. Please try again.'),findsOneWidget);
      expect(find.byKey(const ValueKey('home-dashboard')),findsNothing);
      final current=control=='slider'?tester.widget<Slider>(slider).value:tester.getCenter(divider).dx;
      expect(current,closeTo(settled,.01));
      await tap(find.byTooltip('Home'));
    }
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    expect(jsonDecode(savedState!),snap);
    holdSave=false;
    await tap(find.byKey(const ValueKey('home-continue-project')));
    if(control=='slider')expect(last['Brightness'],settled);
    else expect(tester.getCenter(divider).dx,closeTo(settled,.01));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
