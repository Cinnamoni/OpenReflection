// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (result,paused) in [('success',false),('missing',false),('error',false),('success',true)])
  testWidgets('Rendering diagnostics completing outside the foreground cannot surprise the editor ($result, paused=$paused)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    final png=onePixelPng(),pending=Completer<Map?>();
    final report={'image':png,'accuracy':png,'crop':png,'bands':[60000,30000,18000,12000],
      'counts':[320000,320000,320000,320000,320000,320000],'outside':10000,
      'black':100,'white':100,'changes':20000,'error':.123};
    int reports=0,renders=0,drafts=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'optionShelf':'{}','advanced':true,'Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'animationMode':'Full'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':case 'optionPreview':return png;
        case 'renderReport':reports++;return reports==1?pending.future:report;
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':drafts++;return {'texture':300};
        case 'saveProject':return true;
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
    Future<void> tool()async{
      await tap(find.byTooltip('Tools'));
      final entry=find.text('Report');
      if(entry.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(entry,150,scrollable:find.byType(Scrollable).last);
      await tap(entry);
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    final before=Map.of(last),beforeRenders=renders,beforeDrafts=drafts;
    await tool();expect(reports,1);
    final bottom=find.byType(BottomSheet,skipOffstage:false);
    final content=find.textContaining('Mean weighted OKLab error',skipOffstage:false);
    final unavailable=find.text('Preview unavailable',skipOffstage:false);
    final failed=find.textContaining('held diagnostics failure',skipOffstage:false);
    expect(bottom,findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    if(paused){
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    }
    await tester.pump();
    if(result=='error'){
      pending.completeError(PlatformException(code:'report_failed',message:'held diagnostics failure'));
    }else pending.complete(result=='missing'?null:report);
    await tester.pump();
    if(paused){
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    }else{
      // Allow the stale reply to be processed before restoring focus.
      await tester.pumpAndSettle();
    }
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    print('REPORT $result paused=$paused sheet=${content.evaluate().length} missing=${unavailable.evaluate().length} error=${failed.evaluate().length}');
    expect(content,findsNothing,reason:'A delayed diagnostics sheet must not open after losing focus');
    expect(bottom,findsNothing);
    expect(unavailable,findsNothing,reason:'Do not show a stale missing-report message');
    expect(failed,findsNothing,reason:'Do not show a stale native failure');
    expect(last,before);expect(renders,beforeRenders);expect(drafts,beforeDrafts);
    expect(find.byTooltip('Tools').hitTestable(),findsOneWidget);
    // A deliberate new request after resume must still work, including
    // the real report UI and accuracy details; stale results cannot lock it.
    await tool();expect(reports,2);
    expect(content,findsOneWidget);
    await tap(find.text('Colour accuracy'));
    expect(find.text('Very large'),findsOneWidget);
    expect(find.text('50.0%'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(bottom,findsNothing);
    expect(last,before);expect(renders,beforeRenders);expect(drafts,beforeDrafts);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
