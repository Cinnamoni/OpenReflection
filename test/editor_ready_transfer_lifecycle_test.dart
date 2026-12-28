// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (confirm,background) in [(false,false),(true,false),(false,true),(true,true)])
  testWidgets('Ready snapshot cannot open or start Transfer while inactive (confirm=$confirm,paused=$background)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),gate=Completer<Uint8List>();
    int snapshots=0,sends=0;
    final saves=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}','confirmSend':confirm};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [11,800,1000,1];
        case 'draft':return {'texture':22};
        case 'render':return {'texture':33,'thumb':png};
        case 'snapshot':snapshots++;return gate.future;
        case 'saveProject':saves.add(Map.of(call.arguments as Map));return true;
        case 'releaseSource':return true;
        case 'send':sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton,'Done'));await tester.pumpAndSettle();
    final send=find.byKey(const ValueKey('gallery-send'));
    expect(send,findsOneWidget);
    await tester.tap(send);await tester.pumpAndSettle();
    expect(snapshots,1);expect(sends,0);
    expect(find.text('Preparing…'),findsOneWidget);
    // The delayed snapshot can finish after a call, system overlay or
    // app switch takes focus. Do not present a route or start NFC then.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    if(background){
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    }
    await tester.pump();
    gate.complete(png);
    await tester.pump();await tester.pump(const Duration(milliseconds:300));
    print('READY lifecycle confirm=$confirm paused=$background beforeResume sends=$sends review=${find.byType(app.Review).evaluate().length}');
    expect(sends,0);expect(find.byType(app.Review),findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    print('READY lifecycle afterResume sends=$sends review=${find.byType(app.Review).evaluate().length}');
    expect(sends,0);
    expect(find.byType(app.Review),findsNothing);
    expect(send.hitTestable(),findsOneWidget);
    expect(find.text('Preparing…'),findsNothing);
    expect(saves,isNotEmpty);
    // The approved edit remains ready and the user can explicitly retry.
    await tester.tap(send);await tester.pumpAndSettle();
    expect(find.byType(app.Review),findsOneWidget);
    if(confirm){expect(sends,0);await tester.tap(find.byKey(const ValueKey('transfer-primary')));await tester.pumpAndSettle();}
    expect(sends,1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Ready waits for a fresh foreground tap if its project save finishes while inactive',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),gate=Completer<bool>();
    bool hold=false;int delayed=0,snapshots=0,sends=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off',...List<String>.filled(38,''),'My Frame','Skipper'],
          'defaultColor':40,'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}','confirmSend':false,'measured':true};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [11,800,1000,1];
        case 'draft':return {'texture':22};
        case 'render':return {'texture':33,'thumb':png};
        case 'snapshot':snapshots++;return png;
        case 'saveProject':if(hold){delayed++;return gate.future;}return true;
        case 'releaseSource':return true;
        case 'send':sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      if(target.hitTestable().evaluate().isEmpty)await tester.ensureVisible(target.last);
      await tester.pumpAndSettle();expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.widgetWithText(TextButton,'Done'));
    await tap(find.text('Settings'));
    final camera=find.text('Camera calibration');
    if(camera.evaluate().isEmpty)await tester.scrollUntilVisible(camera,150,scrollable:find.byType(Scrollable).first);
    await tap(camera);hold=true;
    await tap(find.text('Use My Calibration on this photo'));
    final send=find.byKey(const ValueKey('gallery-send')),before=snapshots;
    await tap(send);
    print('READY delayed save count=$delayed snapshots=$before->$snapshots');
    expect(delayed,greaterThan(0));expect(snapshots,before);expect(sends,0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();hold=false;gate.complete(true);
    await tester.pump();await tester.pump(const Duration(milliseconds:300));
    expect(snapshots,before);expect(sends,0);expect(find.byType(app.Review),findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
    expect(send.hitTestable(),findsOneWidget);
    await tap(send);expect(snapshots,before+1);expect(sends,1);
    expect(find.byType(app.Review),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
