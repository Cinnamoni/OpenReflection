// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power,large,contrast,desktop) in [
    ('Full',false,false,false,false,false),('Full',false,true,true,false,false),
    ('Full',true,false,false,false,false),('Off',false,false,false,false,false),
    ('Minimal',false,false,false,false,false),('Adaptive',false,false,false,false,false),
    ('Adaptive',false,true,false,false,false),(null,false,true,false,false,false),
    ('Full',false,false,false,true,false),('Full',false,false,false,false,true),
  ])testWidgets(desktop?'Compact Windows Editor keeps all tools without a mode switch':'Quick and Pro mode handoff changes palette only after the Tools sheet exits ($mode,$reduced,$power,$large,$contrast,$desktop)',(tester)async{
    if(desktop){
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    }
    tester.view.physicalSize=desktop?const Size(840,660):large?const Size(360,740):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final png=onePixelPng();
    int renders=0,drafts=0,saves=0;Map last={};bool pro=false;
    final writes=<bool>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],
          'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':pro,'appearance':large?'Light':'Dark',
          'highContrast':contrast,if(mode!=null)'animationMode':mode,
          if(power)'renderBudget':'Power saving',if(power)'constrained':true,
          if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'saveProject':saves++;return true;
        case 'snapshot':return png;
        case 'draft':drafts++;return {'texture':300};
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'setting':
          if(call.arguments['key']=='proEdit'){pro=call.arguments['value']==true;writes.add(pro);}
          return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    final tool=find.byTooltip('Tools');
    if(desktop){
      final before=(renders,drafts,saves);
      await tap(find.widgetWithText(TextButton,'Looks'));
      expect(find.byTooltip('Looks options'),findsOneWidget);
      await tap(tool);
      expect(find.byKey(const ValueKey('windows-tool-dialog')),findsNothing);
      expect(find.widgetWithText(MenuItemButton,'History'),findsOneWidget);
      expect(find.widgetWithText(MenuItemButton,'Tools'),findsNothing);
      for(final label in ['Quick Edit','Pro Edit','Switch to Quick Edit','Switch to Pro Edit']){
        expect(find.text(label),findsNothing);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
      await tap(tool);
      await tap(find.widgetWithText(MenuItemButton,'Options'));
      expect(find.byKey(const ValueKey('option-panel-Looks')),findsOneWidget);
      await tap(find.byKey(const ValueKey('option-done')));
      await tap(find.widgetWithText(TextButton,'Frame'));
      expect(find.byTooltip('Rotate').hitTestable(),findsOneWidget);
      expect(writes,isEmpty);
      expect((renders,drafts,saves),before);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
      return;
    }
    final quick=Theme.of(tester.element(tool)).colorScheme.primary;
    final proAccent=large?const Color(0xff16675f):const Color(0xff76d3c3);
    final quickOptions=find.byTooltip('Profile options'),proOptions=find.byTooltip('Looks options');
    await tap(find.widgetWithText(TextButton,'Profile'));
    expect(quickOptions,findsOneWidget);
    final reveal=find.byKey(const ValueKey('editor-options-reveal'));
    double opacity()=>tester.widget<Opacity>(reveal).opacity;
    Color palette()=>Theme.of(tester.element(tool)).colorScheme.primary;
    final proof=find.byWidgetPredicate((w)=>w is Texture&&w.textureId==1200);
    expect(proof,findsOneWidget);
    final artwork=tester.getRect(proof),control=tester.getRect(quickOptions);
    final before=Map.of(last),beforeRenders=renders,beforeDrafts=drafts,beforeSaves=saves;
    final animate=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power);
    void stable(){
      expect(tester.getRect(proof),artwork);
      expect(last,before);expect(renders,beforeRenders);expect(drafts,beforeDrafts);expect(saves,beforeSaves);
    }
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_MODE_CAPTURE'];
      if(dir==null||mode!='Full'||reduced||contrast||desktop)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Future<void> switchMode(bool next,{required bool changedOptions})async{
      final previous=next?quick:proAccent,destination=next?proAccent:quick;
      await tap(tool);
      final outgoing=desktop?find.byKey(const ValueKey('windows-tool-dialog'),skipOffstage:false):find.byType(BottomSheet,skipOffstage:false);
      final choice=find.text(next?'Switch to Pro Edit':'Switch to Quick Edit');
      await tester.ensureVisible(choice);await tester.pumpAndSettle();
      expect(palette(),previous);expect(outgoing,findsOneWidget);
      final initialWrites=writes.length;
      if(next&&changedOptions)await capture('before');
      await tester.tap(choice);await tester.pump();
      bool overlap=false;
      for(int i=0;i<24;i++){
        if(outgoing.evaluate().isNotEmpty){
          overlap|=palette()!=previous||writes.length!=initialWrites;
          if(i==2&&next&&changedOptions)await capture('exit');
          await tester.pump(const Duration(milliseconds:10));
          continue;
        }
        if(palette()==destination)break;
        await tester.pump();
      }
      print('MODE $mode reduced=$reduced power=$power contrast=$contrast $previous -> $destination overlapping=$overlap');
      expect(overlap,isFalse,reason:'Tools must retain its old palette until fully gone');
      expect(outgoing,findsNothing);expect(palette(),destination);
      expect(writes.length,initialWrites+1);expect(writes.last,next);
      if(changedOptions){
        if(!desktop)expect(find.byKey(const ValueKey('quick-profile-actions')),next?findsNothing:findsOneWidget);
        final visible=next?proOptions:quickOptions;
        expect(visible.hitTestable(),findsOneWidget);
        expect(next?quickOptions:proOptions,findsNothing);
        expect(tester.getRect(visible),control);
        expect(opacity(),animate&&!contrast?closeTo(.72,.02):1,
          reason:'Only the new visible control presentation should reveal');
        if(next)await capture('arrival');
        await tester.pump(const Duration(milliseconds:45));
        if(animate&&!contrast)expect(opacity(),inExclusiveRange(.72,1));
        else expect(opacity(),1);
      }else expect(opacity(),1,reason:'The unchanged framing controls need no reveal');
      stable();await tester.pumpAndSettle();expect(opacity(),1);
      if(next&&changedOptions)await capture('settled');
    }
    await switchMode(true,changedOptions:true);
    await switchMode(false,changedOptions:true);
    await tap(find.widgetWithText(TextButton,'Frame'));
    await switchMode(true,changedOptions:false);
    expect(find.byTooltip('Rotate').hitTestable(),findsOneWidget);
    expect(writes,[true,false,true]);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    if(desktop)debugDefaultTargetPlatformOverride=null;
  });
}
