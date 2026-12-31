// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power,desktop) in <(String?,bool,bool,bool)>[
    ('Full',false,false,false),('Full',false,true,true),
    ('Full',true,false,false),('Off',false,false,false),('Minimal',false,false,true),
    ('Adaptive',false,false,false),(null,false,true,false),
  ])testWidgets('Export look chooser closes before handing off to the system ($mode,$reduced,$power,$desktop)',(tester)async{
    if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    const recipe={'Profile':0,'Color':1,'Dither':0,'Texture':0,'Filter':0,'Brightness':12};
    final exported=<Map>[],writes=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'hardware':'skipper','presets':jsonEncode({'Warm proof':recipe}),
          'appearance':desktop?'Light':'Dark',if(mode!=null)'animationMode':mode,
          if(power)'renderBudget':'Power saving',if(power)'constrained':true};
        case 'exportLook':exported.add(jsonDecode(call.arguments as String) as Map);return true;
        case 'presets':case 'profileManager':writes.add(call.method);return true;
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
    await tap(find.byKey(const ValueKey('settings-category-looks')));
    final action=find.widgetWithText(ListTile,'Export .orlook');
    final bottom=(desktop?find.byKey(const ValueKey('windows-form-dialog')):find.byType(BottomSheet));
    Future<ModalRoute<dynamic>> openPicker()async{
      if(action.evaluate().isEmpty)await tester.scrollUntilVisible(action,130,scrollable:find.byType(Scrollable).first);
      await tester.ensureVisible(action);await tester.pumpAndSettle();
      await tester.tap(action);await tester.pump();await tester.pump(const Duration(milliseconds:350));
      expect(bottom,findsOneWidget);
      return ModalRoute.of(tester.element(bottom))!;
    }
    final normal=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power||mode==null&&!power);
    await openPicker();
    final surface=bottom;
    final routeForTiming=ModalRoute.of(tester.element(surface))!;
    final controller=desktop?null:tester.widget<BottomSheet>(surface).animationController!;
    final duration=desktop?routeForTiming.transitionDuration:controller!.duration;
    final reverse=desktop?routeForTiming.reverseTransitionDuration:controller!.reverseDuration;
    print('EXPORT LOOK $mode $reduced $power $desktop ${duration}/${reverse}');
    expect(duration,normal?Duration(milliseconds:desktop?150:180):Duration.zero);
    expect(reverse,normal?Duration(milliseconds:desktop?150:140):Duration.zero);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(exported,isEmpty);expect(writes,isEmpty);expect(bottom,findsNothing);
    final route=await openPicker();
    bool exited=false;route.completed.then((_)=>exited=true);
    final name=find.descendant(of:bottom,matching:find.text('Warm proof'));
    await tester.ensureVisible(name);await tester.pump();
    expect(name.hitTestable(),findsOneWidget);await tester.tap(name);await tester.pump();
    bool overlap=false;
    for(int i=0;i<40;i++){
      if(!exited&&exported.isNotEmpty)overlap=true;
      if(exited&&exported.isNotEmpty)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    expect(overlap,isFalse,reason:'Native export chooser must not appear beneath the outgoing picker');
    expect(exported,[{'format':'orlook-1','name':'Warm proof','settings':recipe}]);
    expect(writes,isEmpty);expect(bottom,findsNothing);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
