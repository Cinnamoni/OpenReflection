// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final paused in [false,true])
  testWidgets('History action menu cannot appear after the version sheet loses focus (paused=$paused)',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    final png=onePixelPng();
    int renders=0,drafts=0,proofs=0,branches=0;
    Map last={};
    final saves=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'optionShelf':'{}','Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],
          'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'animationMode':'Full'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':case 'optionPreview':return png;
        case 'inkProof':proofs++;return png;
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':drafts++;return {'texture':300};
        case 'saveProject':saves.add(Map.of(call.arguments as Map));return true;
        case 'copyProject':branches++;return 'branch';
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    Future<void> openHistory()async{
      await tap(find.byTooltip('Tools'));
      await tap(find.text('History'));
      expect(find.text('1 · Start'),findsOneWidget);
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Fill'));await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    expect(last['fill'],1);
    final before=Map.of(last),beforeRenders=renders,beforeDrafts=drafts;
    final source=saves.last['id'];
    final sheet=find.byType(BottomSheet,skipOffstage:false);
    final restore=find.text('Restore',skipOffstage:false);
    final branch=find.text('Branch into new project',skipOffstage:false);
    await openHistory();
    final exit=tester.widget<BottomSheet>(sheet).animationController!.reverseDuration;
    expect(exit,const Duration(milliseconds:140));
    await tester.tap(find.text('1 · Start'));await tester.pump();
    expect(sheet,findsOneWidget,reason:'Actual version sheet is still closing');
    expect(restore,findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    if(paused){
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    }
    await tester.pump();
    // Native work isn't involved. Finish the actual outgoing route before
    // returning to foreground, while preserving the pending user intent.
    await tester.pump(const Duration(milliseconds:180));
    await tester.pump();
    if(paused){
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    }
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    print('HISTORY ACTION paused=$paused action=${restore.evaluate().length} branch=${branch.evaluate().length}');
    expect(restore,findsNothing,reason:'Do not open a stale version action sheet after losing focus');
    expect(branch,findsNothing);
    expect(sheet,findsNothing);
    expect(last,before);expect(renders,beforeRenders);expect(drafts,beforeDrafts);
    expect(proofs,0);expect(branches,0);
    expect(saves.every((s)=>s['id']==source),isTrue);
    final persisted=jsonDecode(saves.last['state'] as String) as Map;
    expect(persisted['edit']['fill'],1);
    // A deliberate new request after resume still exposes all actions.
    await openHistory();await tap(find.text('1 · Start'));
    expect(restore.hitTestable(),findsOneWidget);
    expect(branch.hitTestable(),findsOneWidget);
    await tap(restore);expect(last['fill'],0);
    expect(sheet,findsNothing);expect(proofs,0);expect(branches,0);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
