// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power,desktop) in <(String?,bool,bool,bool)>[
    ('Full',false,false,false),('Full',false,false,true),('Full',true,false,false),
    ('Off',false,false,true),('Minimal',false,false,false),('Adaptive',false,false,true),(null,false,true,false),
  ])testWidgets('Phone NFC remote honors motion and stops immediately ($mode,$reduced,$power,$desktop)',(tester)async{
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(390,844);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final calls=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      return switch(call.method){
        'settings'=>{'presets':'{}','hardware':'skipper','appearance':desktop?'Light':'Dark',
          if(mode!=null)'animationMode':mode,if(power)'constrained':true,if(power)'renderBudget':'Power saving'},
        'tapPaired'=>true,'tapAddresses'=>'192.168.0.10',
        'tapStatus'=>desktop?'Waiting for phone tap':'Tap Skipper now',
        _=>true,
      };
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    bool completed=false;
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(desktop?Brightness.light:Brightness.dark),
      home:Scaffold(body:Builder(builder:(ctx)=>TextButton(onPressed:()async{
        await app.showPhoneTap(ctx,conserveMotion:power&&mode==null);completed=true;
      },child:const Text('Open'))))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));await tester.pumpAndSettle();
    final dialog=find.byType(Dialog);expect(dialog,findsOneWidget);
    final route=ModalRoute.of(tester.element(dialog))!;
    final start=find.text(desktop?'Wait for tap':'Start NFC');
    await tester.ensureVisible(start);await tester.pump();await tester.tap(start);await tester.pump();
    await tester.pump(const Duration(milliseconds:250));
    expect(calls,contains(desktop?'tapStartFast':'tapStart'));
    bool exited=false;route.completed.then((_)=>exited=true);
    final stop=find.text('Stop and close');await tester.ensureVisible(stop);await tester.pump();await tester.tap(stop);await tester.pump();
    expect(calls.where((c)=>c=='tapStop'),hasLength(1),reason:'Native cancellation must not wait for a visual exit');
    bool early=false;
    for(int i=0;i<40;i++){
      if(!exited&&completed)early=true;
      if(exited&&completed)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    final normal=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power||mode==null&&!power);
    print('PHONE MOTION $mode reduced=$reduced power=$power desktop=$desktop duration=${route.transitionDuration} callerEarly=$early');
    expect(early,isFalse,reason:'The caller remains blocked until the dialog is fully dismissed');
    expect(route.transitionDuration,normal?const Duration(milliseconds:150):Duration.zero);
    expect(calls.where((c)=>c=='tapStop'),hasLength(1));expect(exited&&completed,isTrue);
    expect(dialog,findsNothing);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
