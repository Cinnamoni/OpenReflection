// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final route in ['editor','settings','opening']){
    testWidgets('Legacy saved look validates creative finish IDs without discarding valid edits ($route)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      final legacy=route=='settings'?{'Texture':2,'Filter':-1,'Brightness':13}:{'Texture':99,'Filter':2,'Brightness':13};
      final saved=jsonEncode({'Legacy':legacy,'Valid':{'Texture':1,'Filter':1,'Brightness':8},'Partial':{'Brightness':11}});
      final renders=<Map>[],previews=<Map>[],presetWrites=<Object?>[];
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off','Linen',''],'Filter':['Natural','Gallery',''],
            'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','appearance':'Dark','proEdit':true,'presets':saved,
            'defaultProfile':route=='opening'?'look:Legacy':'Default'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':last=Map.of(call.arguments as Map);renders.add(last);return {'texture':33,'thumb':png};
          case 'draft':return {'texture':22};
          case 'optionPreview':previews.add(Map.of(call.arguments as Map));return png;
          case 'snapshot':return png;
          case 'smartImage':return [];
          case 'saveProject':case 'releaseSource':return true;
          case 'presets':presetWrites.add(call.arguments);return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        expect(f.last.hitTestable(),findsOneWidget);
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      Future<void> chooseLook(String name)async{
        if(route=='settings'){
          await tap(find.widgetWithText(TextButton,'Done'));
          await tap(find.text('Settings'));
          final item=find.text('Saved looks');
          if(item.evaluate().isEmpty)await tester.scrollUntilVisible(item,160,scrollable:find.byType(Scrollable).first);
          await tap(item);
        }else{
          // Pro Edit calls this section Looks.
          await tap(find.text('Looks'));await tap(find.byTooltip('Looks options'));
          final item=find.text('Saved looks');
          if(item.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(item,160,
            scrollable:find.descendant(of:find.byKey(const ValueKey('option-panel-Looks')),matching:find.byType(Scrollable)).first);
          await tap(item);
        }
        final nameFinder=find.text(name);
        if(nameFinder.evaluate().isEmpty)await tester.scrollUntilVisible(nameFinder,150,scrollable:find.byType(Scrollable).last);
        await tap(nameFinder);
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      if(route!='opening'){
        await tap(find.text('Fill'));expect(last['fill'],1);
        await chooseLook('Legacy');
      }
      print('LEGACY route=$route final Texture=${last['Texture']} Filter=${last['Filter']} Brightness=${last['Brightness']}');
      expect(last['Texture'],0);expect(last['Filter'],0);
      expect(last['Brightness'],13);expect(last['Color'],1);
      expect(last['fill'],route=='opening'?0:1);
      expect(tester.takeException(),isNull);
      if(route!='opening'){
        // Valid explicit IDs and omitted IDs have different meanings.
        await chooseLook('Valid');
        expect(last['Texture'],1);expect(last['Filter'],1);expect(last['Brightness'],8);
        await chooseLook('Partial');
        expect(last['Texture'],1);expect(last['Filter'],1);expect(last['Brightness'],11);
        expect(last['fill'],1);
      }
      expect(presetWrites,isEmpty,reason:'Applying a legacy look must not rewrite or delete its stored recipe.');
      for(final args in [...renders,...previews]){
        expect(args['Texture'],anyOf(0,1),reason:'No invalid texture ID may reach the renderer.');
        expect(args['Filter'],anyOf(0,1),reason:'No invalid filter ID may reach the renderer.');
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
