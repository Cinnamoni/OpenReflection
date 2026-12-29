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
  for(final (failed,paused) in [(false,false),(true,false),(false,true),(true,true)])
  testWidgets('Ready Settings preparation cannot open behind an inactive app (failed=$failed, paused=$paused)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    final png=onePixelPng(),pending=Completer<dynamic>();
    var hold=false,held=0,settingsReads=0,renders=0,drafts=0;
    String? id,state;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':settingsReads++;return {'presets':'{}','hardware':'skipper','animationMode':'Full'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'draft':drafts++;return {'texture':22};
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'snapshot':
          if(hold&&held==0){held++;return pending.future;}
          return png;
        case 'saveProject':
          final record=Map.of(call.arguments as Map);id=record['id'];state=record['state'];
          return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder item)async{
      await tester.ensureVisible(item.last);await tester.pumpAndSettle();
      expect(item.last.hitTestable(),findsOneWidget);
      await tester.tap(item.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Fill'));
    await tap(find.widgetWithText(TextButton,'Done'));
    expect(find.text('Send photo'),findsOneWidget);
    final before=Map.of(last),savedId=id,beforeRenders=renders,beforeDrafts=drafts,reads=settingsReads;
    expect(before['fill'],1);expect(savedId,isNotNull);
    hold=true;final settings=find.text('Settings');
    await tap(settings);expect(held,1);
    expect(find.byType(app.Workspace,skipOffstage:false),findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    if(paused){
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    }
    await tester.pump();
    if(failed)pending.completeError(PlatformException(code:'held_snapshot'));
    else pending.complete(png);
    await tester.pump();
    if(paused){
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    }else await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    final workspaces=find.byType(app.Workspace,skipOffstage:false);
    print('SETTINGS FOREGROUND failed=$failed paused=$paused workspaces=${workspaces.evaluate().length}');
    expect(workspaces,findsNothing,reason:'A preparation completing outside the foreground must not navigate');
    expect(settings.hitTestable(),findsOneWidget);
    expect(last,before);expect(renders,beforeRenders);expect(drafts,beforeDrafts);
    expect(id,savedId);expect(jsonDecode(state!)['edit']['fill'],1);
    // A fresh foreground request must still work with the same saved photo.
    hold=false;await tap(settings);
    expect(workspaces,findsOneWidget);
    expect(find.widgetWithText(AppBar,'Settings'),findsOneWidget);
    expect(settingsReads,greaterThan(reads));
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(workspaces,findsNothing);expect(find.text('Send photo'),findsOneWidget);
    expect(id,savedId);expect(last,before);expect(jsonDecode(state!)['edit']['fill'],1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
