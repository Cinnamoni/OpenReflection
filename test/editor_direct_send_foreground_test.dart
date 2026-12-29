// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final stage in ['save success','save failure','snapshot failure','snapshot success'])
  for(final background in [AppLifecycleState.inactive,AppLifecycleState.paused])
  testWidgets('Tools Send respects foreground ($stage,$background)',(tester)async{
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    final png=onePixelPng(),saveGate=Completer<bool>(),snapshotGate=Completer<Uint8List?>();
    final saveStage=stage.startsWith('save'),success=stage.endsWith('success');
    bool holdSave=false,holdSnapshot=false;
    int snapshots=0,sends=0,renders=0,delayedSaves=0;
    Map last={};String? saved;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Dark','confirmSend':false};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'draft':return {'texture':22};
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'saveProject':
          final state=(call.arguments as Map)['state'] as String;
          if(holdSave){delayedSaves++;if(!await saveGate.future)return false;}
          saved=state;return true;
        case 'snapshot':snapshots++;return holdSnapshot?snapshotGate.future:png;
        case 'send':sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();expect(f.last.hitTestable(),findsOneWidget);
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    Future<void> direct()async{
      await tap(find.byTooltip('Tools'));await tap(find.widgetWithText(ListTile,'Send'));
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    expect(jsonDecode(saved!)['edit']['fill'],0);
    if(saveStage){holdSave=true;await tap(find.text('Fill'));}
    else{await tap(find.text('Fill'));await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();holdSnapshot=true;}
    expect(last['fill'],1);
    final before=snapshots,renderCount=renders;
    await direct();
    if(saveStage){expect(delayedSaves,greaterThan(0));expect(snapshots,before);}
    else{expect(snapshots,before+1);}
    expect(sends,0);expect(find.byType(app.Review),findsNothing);
    tester.binding.handleAppLifecycleStateChanged(background);await tester.pump();
    holdSnapshot=false;
    if(saveStage)saveGate.complete(success);else snapshotGate.complete(success?png:Uint8List(0));
    await tester.pump();await tester.pump(const Duration(milliseconds:300));
    print('DIRECT send $stage $background snapshots=$before->$snapshots sends=$sends');
    expect(sends,0);expect(find.byType(app.Review),findsNothing);
    expect(find.text('Could not save project. Please try again.',skipOffstage:false),findsNothing);
    expect(find.text('Preview unavailable',skipOffstage:false),findsNothing);
    if(saveStage)expect(snapshots,before,reason:'Do not start encoding after foreground loss during save');
    holdSave=false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
    expect(find.byType(app.Review),findsNothing);expect(sends,0);
    expect(find.text('Could not save project. Please try again.'),findsNothing);
    expect(find.text('Preview unavailable'),findsNothing);
    expect(last['fill'],1);expect(renders,renderCount);
    // Returning to the app leaves an editable photo. A new, deliberate
    // Send can use its acknowledged save or successfully completed cache.
    await direct();
    expect(jsonDecode(saved!)['edit']['fill'],1);
    expect(sends,1);expect(find.byType(app.Review),findsOneWidget);
    expect(snapshots,before+(stage=='snapshot failure'?2:1));
    expect(renders,renderCount);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
