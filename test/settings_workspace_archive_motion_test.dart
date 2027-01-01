// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power,desktop) in <(String?,bool,bool,bool)>[
    ('Full',false,false,false),('Full',false,false,true),
    ('Full',true,false,false),('Off',false,false,true),
    ('Minimal',false,false,false),('Adaptive',false,false,true),(null,false,true,false),
  ])testWidgets('Workspace archive confirmation finishes before native picker ($mode,$reduced,$power,$desktop)',(tester)async{
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final calls=<MethodCall>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':desktop?'Light':'Dark',
        if(mode!=null)'animationMode':mode,if(power)'constrained':true,if(power)'renderBudget':'Power saving'};
      if(call.method=='workspaceSave'||call.method=='workspaceRestore'){calls.add(call);return false;}
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(desktop?Brightness.light:Brightness.dark),
      home:const app.Workspace(null,null,initialCategory:'library',homeLibrary:true)));
    await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pump();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pump();await tester.pump(const Duration(milliseconds:350));
    }
    final normal=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power||mode==null&&!power);
    for(final restore in [false,true]){
      final action=find.widgetWithText(ListTile,restore?'Restore workspace':'Back up workspace');
      await tap(action);expect(find.byType(AlertDialog),findsOneWidget);
      final cancel=find.widgetWithText(TextButton,'Cancel');
      await tap(cancel);expect(calls,hasLength(restore?1:0));
      await tap(action);
      if(restore){
        for(final label in ['LUT','Settings'])await tap(find.widgetWithText(CheckboxListTile,label));
      }
      final dialog=find.byType(AlertDialog);
      final route=ModalRoute.of(tester.element(dialog))!;
      bool exited=false;route.completed.then((_)=>exited=true);
      final go=find.widgetWithText(FilledButton,'Continue');
      await tester.ensureVisible(go);await tester.pump();
      await tester.tap(go);await tester.pump();
      bool overlap=false;
      final expected=restore?2:1;
      for(int i=0;i<40;i++){
        if(!exited&&calls.length==expected)overlap=true;
        if(exited&&calls.length==expected)break;
        await tester.pump(const Duration(milliseconds:10));
      }
      await tester.pumpAndSettle();
      print('ARCHIVE $mode reduced=$reduced power=$power desktop=$desktop restore=$restore duration=${route.transitionDuration} overlap=$overlap');
      expect(calls,hasLength(expected));
      expect(calls.last.method,restore?'workspaceRestore':'workspaceSave');
      expect(calls.last.arguments,restore?['projects','favourites','sent','collages']:['projects','favourites','sent','collages','lut','settings']);
      expect(overlap,isFalse,reason:'Do not launch the native archive picker beneath the exiting dialog');
      expect(route.transitionDuration,normal?const Duration(milliseconds:150):Duration.zero);
      expect(dialog,findsNothing);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
