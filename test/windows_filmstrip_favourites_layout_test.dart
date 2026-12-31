// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'windows_original_render_compare_test.dart' show fullFrame;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows filmstrip favourites checklist preserves target framing and choices ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const target='1700000000000';
    final png=onePixelPng(),frame=fullFrame(),calls=<MethodCall>[],saved=<String,String>{};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
        case 'projects':return [[target,1700000000000,png],for(final id in saved.keys)[id,1700000000001,png]];
        case 'list':case 'smartImage':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return frame;
        case 'saveProject':
          final args=call.arguments as Map;saved[args['id'] as String]=args['state'] as String;return true;
        case 'draft':return {'texture':300};
        case 'render':return {'texture':1200,'thumb':png};
        case 'libraryEdit':return jsonEncode({'Profile':1,'Brightness':-20,'zoom':2,'rotation':90,'Dither':1});
        case 'libraryPin':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> settle()async{
      await tester.pump();await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    }
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await settle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await settle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    final source=saved.keys.single;
    expect(source,isNot(target));
    await tap(find.byKey(const ValueKey('windows-section-Adjust')));
    await tap(find.byTooltip('${app.tr("Brightness")} +1'));
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    final apply=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Apply')));
    Finder group(String name)=>find.byKey(ValueKey('windows-favourites-group-$name'));
    Future<void> open()async{
      final card=find.byKey(const ValueKey('windows-filmstrip-card-$target'));
      expect(card.hitTestable(),findsOneWidget);
      await tester.tap(card,buttons:kSecondaryMouseButton);await settle();
      await tap(find.text('${app.tr("Prepare favourites")} (1)'));
      expect(dialog,findsOneWidget);
      expect(find.text(app.tr('Keep each project’s framing and save new images to Favourites.')),findsOneWidget);
    }
    calls.clear();
    await open();
    expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await settle();
    expect(dialog,findsNothing);
    expect(calls.where((c)=>['saveProject','libraryEdit','libraryPin','render','draft'].contains(c.method)),isEmpty);
    await open();
    const groups=['Profile and dithering','Tone and colour','Filters'];
    for(final name in groups){
      final item=tester.widget<CheckboxListTile>(group(name));
      expect(item.value,isTrue);expect(item.controlAffinity,ListTileControlAffinity.leading);
    }
    tester.view.physicalSize=const Size(500,370);tester.platformDispatcher.textScaleFactorTestValue=2;
    await settle();expect(tester.takeException(),isNull);
    for(final name in groups)await tap(group(name));
    await tester.ensureVisible(apply);await settle();
    expect(tester.widget<FilledButton>(apply).onPressed,isNull);
    expect(calls.where((c)=>c.method=='libraryPin'),isEmpty);
    await tap(group('Tone and colour'));await tap(apply);
    expect(dialog,findsNothing);
    final read=calls.where((c)=>c.method=='libraryEdit').single;
    expect(read.arguments,target);
    final pin=calls.where((c)=>c.method=='libraryPin').single.arguments as Map;
    expect(pin['id'],target);expect(pin['kind'],'project');
    final edit=pin['edit'] as Map;
    expect(edit['zoom'],2);expect(edit['rotation'],90);
    expect(edit['Profile'],1);expect(edit['Dither'],1);expect(edit['Brightness'],1);
    expect(calls.where((c)=>c.method=='saveProject').every((c)=>(c.arguments as Map)['id']==source),isTrue);
    expect(calls.where((c)=>['render','draft'].contains(c.method)),isEmpty);
    tester.view.physicalSize=const Size(1440,900);tester.platformDispatcher.textScaleFactorTestValue=1;
    await settle();expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
