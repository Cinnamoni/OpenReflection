// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power) in <(String?,bool,bool)>[
    ('Full',false,false),('Full',true,false),('Off',false,false),
    ('Minimal',false,false),('Adaptive',false,false),(null,false,true),
  ])testWidgets('Windows storage dialogs dismiss before the next action ($mode,$reduced,$power)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(980,680);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final schedules=<Map>[];
    int folders=0;
    String? picked='D:/new';
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Dark',
          if(mode!=null)'animationMode':mode,if(power)'constrained':true,if(power)'renderBudget':'Power saving'};
        case 'desktopStorageInfo':return {'workspace':'C:/current','cache':'C:/current/cache','portable':false};
        case 'chooseFolder':folders++;return picked;
        case 'desktopScheduleStorage':schedules.add(Map.of(call.arguments as Map));return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null,initialCategory:'library')));
    await tester.pumpAndSettle();
    Future<void> tap(Finder item)async{
      await tester.ensureVisible(item);await tester.pump();
      expect(item.hitTestable(),findsOneWidget);await tester.tap(item);await tester.pump();
    }
    final normal=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power||mode==null&&!power);
    final duration=normal?const Duration(milliseconds:150):Duration.zero;
    final dialog=find.byType(AlertDialog);
    Future<ModalRoute<dynamic>> open()async{
      await tap(find.widgetWithText(ListTile,'Desktop storage locations'));
      await tester.pumpAndSettle();expect(dialog,findsOneWidget);
      return ModalRoute.of(tester.element(dialog))!;
    }
    final confirm=find.text('Apply storage change on restart?');
    Future<void> choose(String label,{required bool folder,required bool cancelled})async{
      final route=await open();
      bool exited=false;route.completed.then((_)=>exited=true);
      final before=folders;
      await tap(find.widgetWithText(ListTile,label));
      bool overlap=false;
      for(int i=0;i<40;i++){
        if(!exited&&(folders>before||confirm.evaluate().isNotEmpty||dialog.evaluate().length>1))overlap=true;
        if(exited&&(cancelled||confirm.evaluate().isNotEmpty))break;
        await tester.pump(const Duration(milliseconds:10));
      }
      await tester.pumpAndSettle();
      print('STORAGE $mode reduced=$reduced power=$power folder=$folder duration=${route.transitionDuration} overlap=$overlap');
      expect(folders,before+(folder?1:0));
      expect(overlap,isFalse,reason:'Native choice or confirmation cannot overlap the storage dialog');
      expect(route.transitionDuration,duration);
      expect(confirm,cancelled?findsNothing:findsOneWidget);
    }
    picked=null;await choose('Choose cache folder',folder:true,cancelled:true);
    expect(schedules,isEmpty);
    await choose('Enable portable mode',folder:false,cancelled:false);
    final cancel=find.widgetWithText(TextButton,'Cancel');
    expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    if(mode=='Full'&&!reduced){
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    }else{await tap(cancel);}
    await tester.pumpAndSettle();
    expect(confirm,findsNothing);expect(schedules,isEmpty);
    picked='D:/new';await choose('Copy workspace to another folder',folder:true,cancelled:false);
    final second=ModalRoute.of(tester.element(dialog))!;
    bool exited=false;second.completed.then((_)=>exited=true);
    final apply=find.widgetWithText(FilledButton,'Apply on restart');
    expect(find.byKey(const ValueKey('windows-storage-restart-confirmation')),findsOneWidget);
    if(mode=='Off'){
      tester.view.physicalSize=const Size(640,320);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await tester.ensureVisible(apply);await tester.pumpAndSettle();
      expect(apply.hitTestable(),findsOneWidget);
      expect(tester.getRect(apply).bottom,lessThanOrEqualTo(320));
      expect(tester.takeException(),isNull);
    }
    await tap(apply);
    bool overlap=false;
    for(int i=0;i<40;i++){
      if(!exited&&schedules.isNotEmpty)overlap=true;
      if(exited&&schedules.isNotEmpty)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    if(mode=='Off'){
      tester.platformDispatcher.textScaleFactorTestValue=1;
      tester.view.physicalSize=const Size(980,680);
      await tester.pumpAndSettle();
    }
    expect(overlap,isFalse,reason:'Schedule change only after confirmation dismisses');
    expect(second.transitionDuration,duration);
    expect(schedules,[{'mode':'workspace','parent':'D:/new'}]);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
