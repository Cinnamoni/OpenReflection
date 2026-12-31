// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Mixer cannot apply a changed colour before its proof is available',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final pending=Completer<Uint8List?>();
    final proofs=<Map>[];Map last={};int renders=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return png;
        case 'optionPreview':
          if(call.arguments['previewChannel']=='mixer'){
            proofs.add(Map.of(call.arguments as Map));
            if(proofs.length==2)return pending.future;
          }
          return png;
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':return true;
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{await tester.ensureVisible(f.last);await tester.pumpAndSettle();await tester.tap(f.last);await tester.pumpAndSettle();}
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text(app.tr('Color')));await tap(find.byTooltip('Colour options'));
    final panel=find.byKey(const ValueKey('option-panel-Color'));
    for(final label in ['Advanced colour','Mixer']){
      final target=find.text(label);
      if(target.hitTestable().evaluate().isEmpty){await tester.scrollUntilVisible(target,180,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);}
      await tap(target);
    }
    final route=find.widgetWithText(AppBar,'Mixer');
    final apply=find.widgetWithText(TextButton,'Apply');
    expect(route,findsOneWidget);expect(proofs,hasLength(1));
    final before=Map.of(last),count=renders;
    final oldApply=tester.widget<TextButton>(apply).onPressed!;
    tester.widget<Slider>(find.byType(Slider).first).onChanged!(30);
    // Even before the pending state is painted, the old callback must not
    // commit the unverified edit (e.g. an immediately following tap).
    oldApply();await tester.pump(const Duration(milliseconds:120));await tester.pump();
    expect(route,findsOneWidget);expect(last,before);expect(renders,count);
    expect(proofs,hasLength(2));expect(proofs.last['mix0'],30);
    expect(tester.widget<TextButton>(apply).onPressed,isNull);
    pending.complete(null);await tester.pumpAndSettle();
    expect(find.text('Retry preview'),findsOneWidget);
    expect(tester.widget<TextButton>(apply).onPressed,isNull);
    expect(last,before);expect(renders,count);
    await tap(find.text('Retry preview'));
    expect(proofs,hasLength(3));expect(proofs.last,proofs[1]);
    expect(tester.widget<TextButton>(apply).onPressed,isNotNull);
    await tap(apply);
    expect(route,findsNothing);expect(last['mix0'],30);expect(renders,count+1);
    for(final entry in before.entries){if(entry.key!='mix0')expect(last[entry.key],entry.value);}
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
