// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power,desktop) in <(String?,bool,bool,bool)>[
    ('Full',false,false,false),('Full',false,true,true),
    ('Full',true,false,false),('Off',false,false,false),
    ('Minimal',false,false,true),('Adaptive',false,false,false),
    ('Adaptive',false,true,true),(null,false,true,false),
  ])testWidgets('History limit sheet has consistent motion and preserves its choice ($mode,$reduced,$power,$desktop)',(tester)async{
    if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=power?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    var limit=24;final writes=<int>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off'],'defaultColor':0,
          'Dither':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'hardware':'skipper','presets':'{}','appearance':desktop?'Light':'Dark',
          'sentLimit':limit,if(mode!=null)'animationMode':mode,
          if(power)'renderBudget':'Power saving',if(power)'constrained':true,
          if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'sentLimit':limit=call.arguments as int;writes.add(limit);return true;
        case 'projects':case 'list':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder item)async{
      if(item.evaluate().isEmpty)await tester.scrollUntilVisible(item,130,scrollable:find.byType(Scrollable).first);
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      expect(item.hitTestable(),findsOneWidget);await tester.tap(item);await tester.pumpAndSettle();
    }
    await tap(find.byTooltip(desktop?'Settings (Ctrl+Comma)':'Settings').first);
    await tap(find.byKey(const ValueKey('settings-category-library')));
    final row=find.widgetWithText(ListTile,desktop?'Export history limit':'Sent history limit');
    final bottom=(desktop?find.byKey(const ValueKey('windows-tool-dialog')):find.byType(BottomSheet));
    final expected=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power);
    await tap(row);
    expect(bottom,findsOneWidget);
    final surface=bottom;
    final routeForTiming=ModalRoute.of(tester.element(surface))!;
    final controller=desktop?null:tester.widget<BottomSheet>(surface).animationController!;
    final duration=desktop?routeForTiming.transitionDuration:controller!.duration;
    final reverse=desktop?routeForTiming.reverseTransitionDuration:controller!.reverseDuration;
    print('HISTORY LIMIT $mode $reduced $power $desktop ${duration}/${reverse}');
    expect(duration,expected?Duration(milliseconds:desktop?150:180):Duration.zero);
    expect(reverse,expected?Duration(milliseconds:desktop?150:140):Duration.zero);
    expect(tester.widget<RadioListTile<int>>(find.widgetWithText(RadioListTile<int>,'24')).groupValue,24);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(writes,isEmpty);expect(bottom,findsNothing);
    await tap(row);
    final sheetRoute=ModalRoute.of(tester.element(bottom))!;
    bool closed=false;sheetRoute.completed.then((_)=>closed=true);
    final selected=find.widgetWithText(RadioListTile<int>,'48');
    await tester.ensureVisible(selected);await tester.pumpAndSettle();
    await tester.tap(selected);await tester.pump();
    bool overlap=false;
    for(int i=0;i<30;i++){
      if(!closed&&writes.isNotEmpty)overlap=true;
      if(closed&&writes.isNotEmpty)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    expect(overlap,isFalse,reason:'Do not refresh settings while the outgoing picker is visible');
    expect(writes,[48]);expect(limit,48);expect(bottom,findsNothing);
    expect(find.descendant(of:row,matching:find.text('48')),findsOneWidget);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
