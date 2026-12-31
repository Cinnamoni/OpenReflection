// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  testWidgets('Settings applies a partial saved look without changing unspecified colour or framing',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map last={};
    final renders=<Map>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {
          'Profile':['Default','Anime','Cel Shade','Skipper Balanced'],'Color':[
            'Off',...List<String>.filled(39,''),'Skipper'],'defaultColor':40,'languageCode':'en',
          'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[1],
          'projectTags':'{}',
        };
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':jsonEncode({
          'Warm proof':{'Brightness':13,'fill':0,'Border':50},
        })};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [11,800,1000,1];
        case 'render':last=Map.of(call.arguments as Map);renders.add(last);return {'texture':33,'thumb':png};
        case 'draft':return {'texture':22};
        case 'snapshot':return png;
        case 'saveProject':case 'releaseSource':return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
      await tester.pumpAndSettle();
      expect(f.hitTestable(),findsOneWidget);
      await tester.tap(f);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Fill'));
    expect(last['fill'],1);
    final before=Map.of(last);
    expect(before['Color'],40);
    expect(before['Brightness'],isNot(13));
    await tap(find.widgetWithText(TextButton,'Done'));
    expect(find.text('Send photo'),findsOneWidget);
    Future<void> applyLook()async{
      await tap(find.text('Settings'));
      expect(find.widgetWithText(AppBar,'Settings'),findsOneWidget);
      final saved=find.text('Saved looks');
      if(saved.evaluate().isEmpty){
        await tester.scrollUntilVisible(saved,160,scrollable:find.byType(Scrollable).first);
      }
      await tap(saved);
      expect(find.widgetWithText(AppBar,'Saved looks'),findsOneWidget);
      await tap(find.text('Warm proof'));
    }
    await applyLook();
    expect(tester.takeException(),isNull);
    expect(last['Brightness'],13);
    for(final e in before.entries){
      if(e.key!='Brightness'&&!(e.key as String).startsWith('mix'))expect(last[e.key],e.value,reason:'Preserve ${e.key}');
    }
    expect(find.widgetWithText(TextButton,'Done'),findsOneWidget);
    await tap(find.byTooltip('Undo'));
    expect(last,before);
    await tap(find.byTooltip('Redo'));
    expect(last['Brightness'],13);
    // Applying an already matching recipe must also return to the editor.
    await tap(find.widgetWithText(TextButton,'Done'));
    final count=renders.length;
    await applyLook();
    expect(tester.takeException(),isNull);
    expect(find.widgetWithText(TextButton,'Done'),findsOneWidget);
    expect(last['Brightness'],13);
    expect(renders.length,count,reason:'Matching look needs no new render');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for(final language in ['en','ar'])testWidgets('Windows saved look name form retains input and saves only a confirmed recipe ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    app.selectAppLanguage(language);
    addTearDown((){debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');});
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    Map presets={'Existing':{'Brightness':2}};
    final writes=<Map>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','appearance':'Dark','animationMode':'Off','presets':jsonEncode(presets)};
      if(call.method=='presets'){presets=Map.of(jsonDecode(call.arguments as String));writes.add(Map.of(presets));return true;}
      return null;
    });
    final edit=<String,num>{'Brightness':13,'Color':1,'fill':1,'Border':42,'@local':7};
    await tester.pumpWidget(MaterialApp(builder:(_,child)=>Directionality(
      textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:app.Workspace(edit,onePixelPng(),initialCategory:'looks')));
    await tester.pumpAndSettle();
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final field=find.byKey(const ValueKey('windows-look-name'));
    // Settings keeps its loading indicator active while the name form is
    // open. Advance the visible route, not the indefinite background spinner.
    Future<void> frame()async{
      await tester.pump();await tester.pump(const Duration(milliseconds:450));
    }
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await frame();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await frame();
    }
    Finder save()=>find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Save')));
    Future<void> open()async{
      await tap(find.text(app.tr('Save current look')));
      expect(field,findsOneWidget);
      expect(tester.widget<FilledButton>(save()).onPressed,isNull);
      expect(tester.widget<TextField>(field).decoration!.labelText,app.tr('Preset name'));
    }
    await open();
    await tester.enterText(field,'Warm daylight');await frame();
    expect(tester.widget<FilledButton>(save()).onPressed,isNotNull);
    tester.view.physicalSize=const Size(560,390);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await frame();
    expect(tester.takeException(),isNull);
    expect(tester.widget<TextField>(field).controller!.text,'Warm daylight');
    await tap(find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel'))));
    expect(writes,isEmpty);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.view.physicalSize=const Size(1280,900);await tester.pumpAndSettle();
    await open();
    expect(tester.widget<TextField>(field).controller!.text,isEmpty);
    await tester.enterText(field,'  Warm daylight  ');await frame();
    await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();
    expect(writes.single,{'Existing':{'Brightness':2},'Warm daylight':{'Brightness':13,'Color':1}});
    expect(find.text('Warm daylight'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });

}
