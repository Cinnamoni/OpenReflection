// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power,large,desktop) in [
    ('Full',false,false,false,false),('Full',false,true,true,false),
    ('Full',true,false,false,false),('Off',false,false,false,false),
    ('Minimal',false,false,false,false),('Adaptive',false,false,false,false),
    ('Adaptive',false,true,false,false),('Full',false,false,false,true),
  ])testWidgets('Theme picker retains the old material until its exit ($mode,$reduced,$power,$large,$desktop)',(tester)async{
    if(desktop){
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    }
    tester.view.physicalSize=desktop?const Size(980,660):large?const Size(360,740):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final prior=app.appearance.value;addTearDown(()=>app.appearance.value=prior);
    String saved='Dark';final writes=<String>[];
    bool refuse=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off'],'defaultColor':0,
          'Dither':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'hardware':'skipper','presets':'{}','appearance':saved,
          'animationMode':mode,if(power)'renderBudget':'Power saving',if(power)'constrained':true,
          if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'setAppearance':
          writes.add(call.arguments as String);if(refuse)return false;
          saved=call.arguments as String;return true;
        case 'projects':case 'list':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder item)async{
      await tester.ensureVisible(item.last);await tester.pumpAndSettle();
      await tester.tap(item.last);await tester.pumpAndSettle();
    }
    await tap(find.byTooltip(desktop?'Settings (Ctrl+Comma)':'Settings').first);
    await tap(find.byKey(const ValueKey('settings-category-appearance')));
    final theme=find.text('Theme');
    final sheet=desktop?find.byKey(const ValueKey('windows-form-dialog'),skipOffstage:false):find.byType(BottomSheet,skipOffstage:false);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_THEME_CAPTURE'];
      if(dir==null||mode!='Full'||reduced||desktop)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'large':'phone'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Future<void> change(String next,{bool fail=false})async{
      final previous=app.appearance.value,before=writes.length;
      final originalColor=Theme.of(tester.element(theme.first)).scaffoldBackgroundColor;
      await tap(theme);
      expect(sheet,findsOneWidget);
      final option=find.widgetWithText(ListTile,next).last;
      await tester.ensureVisible(option);await tester.pumpAndSettle();
      if(next=='Light'&&!fail)await capture('before');
      await tester.tap(option);await tester.pump();
      bool overlap=false;
      for(int i=0;i<25;i++){
        if(sheet.evaluate().isNotEmpty){
          overlap|=app.appearance.value!=previous||writes.length!=before;
          if(i==3&&next=='Light'&&!fail)await capture('exit');
          await tester.pump(const Duration(milliseconds:10));
        }else{
          if(writes.length>before)break;
          await tester.pump();
        }
      }
      print('THEME $mode reduced=$reduced power=$power $previous -> $next overlap=$overlap');
      expect(overlap,isFalse,reason:'The outgoing picker should retain its original theme until fully gone');
      await tester.pumpAndSettle();
      expect(sheet,findsNothing);
      expect(writes.length,before+1);
      expect(app.appearance.value,fail?previous:next);
      expect(saved,fail?previous:next);
      final color=Theme.of(tester.element(theme.first)).scaffoldBackgroundColor;
      if(fail)expect(color,originalColor);
      else if(next=='OLED')expect(color,Colors.black);
      else if(next=='Light')expect(Theme.of(tester.element(theme.first)).brightness,Brightness.light);
      if(next=='Light'&&!fail)await capture('settled');
    }
    await change('Light');
    await change('OLED');
    await change('Dark');
    // A selected row or dismissal is not another write.
    await tap(theme);await tap(find.widgetWithText(ListTile,'Dark').last);
    expect(writes,['Light','OLED','Dark']);
    await tap(theme);await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(writes,['Light','OLED','Dark']);expect(app.appearance.value,'Dark');
    refuse=true;await change('Light',fail:true);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    if(desktop)debugDefaultTargetPlatformOverride=null;
  });
}
