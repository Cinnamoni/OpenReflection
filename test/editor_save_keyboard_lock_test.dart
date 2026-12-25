// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final action in ['Home','Done'])
  for(final failed in [false,true])testWidgets(
      '$action save excludes keyboard editing, including after a failed save ($failed)',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),saveGate=Completer<bool>();
    bool hold=false;
    String? savedId,savedState,heldState;
    Map last={};int renders=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':return savedId==null?[]:[[savedId,1700000000000,png]];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'draft':return {'texture':22};
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'saveProject':
          final record=Map.of(call.arguments as Map);
          if(hold){heldState=record['state'];if(!await saveGate.future)return false;}
          savedId=record['id'];savedState=record['state'];return true;
        case 'openProject':return savedState;
        case 'releaseSource':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    addTearDown((){if(!saveGate.isCompleted)saveGate.complete(false);});
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    // Leave Fill as an unsaved edit; hold the subsequent navigation flush.
    await tester.tap(find.text('Fill'));await tester.pump();
    await tester.pump(const Duration(milliseconds:150));await tester.pump();
    expect(last['fill'],1);
    expect(jsonDecode(savedState!)['edit']['fill'],0);
    final fit=find.text('Fit'),focus=Focus.of(tester.element(fit));
    focus.requestFocus();await tester.pump();
    expect(focus.hasFocus,isTrue);
    final navigate=action=='Home'?find.byTooltip('Home'):find.widgetWithText(TextButton,'Done');
    hold=true;
    await tester.tap(navigate);await tester.pump();
    expect(jsonDecode(heldState!)['edit']['fill'],1);
    final before=renders;
    // The keyboard still has a route to Fit if only pointers are absorbed.
    focus.requestFocus();await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds:150));await tester.pump();
    expect(last['fill'],1,reason:'Keyboard must not change the already captured crop during navigation save');
    expect(renders,before);
    expect(focus.canRequestFocus,isFalse);
    saveGate.complete(!failed);await tester.pumpAndSettle();hold=false;
    if(failed){
      expect(find.text('Could not save project. Please try again.'),findsOneWidget);
      expect(focus.canRequestFocus,isTrue);
      focus.requestFocus();await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
      expect(last['fill'],0,reason:'Keyboard editing resumes after failed save');
      await tester.tap(find.text('Fill'));await tester.pumpAndSettle();
      await tester.tap(navigate);await tester.pumpAndSettle();
    }
    if(action=='Done'){
      expect(find.text('Send photo'),findsOneWidget);
      await tester.tap(find.byTooltip('Home'));await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    expect(jsonDecode(savedState!)['edit']['fill'],1);
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    expect(last['fill'],1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
