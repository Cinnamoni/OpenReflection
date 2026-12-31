// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  for(final code in ['en','ar'])testWidgets(
      'Android colour comparison exposes readable A and B names at enlarged text ($code)',(tester)async{
    tester.view.physicalSize=const Size(393,851);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(()=>app.selectAppLanguage('en'));
    final png=onePixelPng();
    const names=['Off','Skipper','Paperlesspaper DKE 13.3','Enhanced Official'];
    final calls=<String>[];
    final proofs=<Map>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'catalog':return {'languageCode':code,'Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':names,'Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,
          'languageCode':code,'animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'setting':case 'saveProject':return true;
        case 'snapshot':case 'optionPreview':return png;
        case 'inkProof':
          proofs.add(Map.of(call.arguments as Map));
          return {'texture':call.arguments['proofSlot']=='a'?91:92};
        case 'render':return {'texture':1200,'width':1200,'prepared':true,'thumb':png};
        case 'draft':return {'texture':300};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text(app.tr('Color')));
    await tap(find.byTooltip(app.tr('Compare colours')));
    expect(find.byType(app.ColourComparison),findsOneWidget);
    await tester.pump(const Duration(seconds:1));await tester.pumpAndSettle();
    expect(proofs,hasLength(2));
    final a=find.byKey(const ValueKey('colour-a'));
    final b=find.byKey(const ValueKey('colour-b'));
    final artwork=find.byWidgetPredicate((w)=>w is Texture&&w.textureId==92);
    final viewport=find.ancestor(of:artwork,matching:find.byWidgetPredicate(
      (w)=>w is GestureDetector&&w.onScaleStart!=null)).first;
    List<String> editorCalls()=>calls.where((method)=>
      ['render','draft','saveProject','refreshProof','inkProof'].contains(method)).toList();
    bool row()=> (tester.getRect(a).center.dy-tester.getRect(b).center.dy).abs()<1;
    expect(row(),isTrue);
    expect(tester.getRect(a).width,lessThan(200));
    final stable=editorCalls();

    tester.view.physicalSize=const Size(320,780);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(row(),isFalse);
    expect(tester.getRect(a).bottom,lessThan(tester.getRect(b).top));
    expect(tester.getRect(a).width,greaterThan(280));
    expect(tester.getRect(b).width,greaterThan(280));
    expect(Directionality.of(tester.element(a)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
    expect(tester.getRect(viewport).height,greaterThan(100));
    await tester.pump(const Duration(seconds:1));await tester.pumpAndSettle();
    expect(editorCalls(),stable);
    expect(proofs,hasLength(2));

    final measured= tester.getRect(viewport);
    for(final (field,id,slot) in [(a,2,'a'),(b,3,'b')]){
      final label=app.catalogDisplayName('Color',names[id]);
      await tap(field);
      await tap(find.text(label).hitTestable().last);
      expect(proofs.last['Color'],id);
      expect(proofs.last['proofSlot'],slot);
      final title=find.descendant(of:field,matching:find.text(label)).hitTestable();
      expect(title,findsOneWidget);
      final paragraph=tester.renderObject<RenderParagraph>(title);
      expect(paragraph.didExceedMaxLines,isFalse);
      expect(find.ancestor(of:title,matching:find.byTooltip(label)),findsOneWidget);
      expect(tester.getRect(viewport),measured,
        reason:'Selecting a different table cannot change the proof geometry');
      expect(tester.takeException(),isNull);
    }
    expect(proofs,hasLength(4));
    final selected=editorCalls();
    expect(selected.where((m)=>m!='inkProof'),stable.where((m)=>m!='inkProof'));

    tester.view.physicalSize=const Size(393,851);
    tester.platformDispatcher.textScaleFactorTestValue=1;
    await tester.pumpAndSettle();
    expect(row(),isTrue);
    expect(tester.widget<DropdownButtonFormField<int>>(a).initialValue,2);
    expect(tester.widget<DropdownButtonFormField<int>>(b).initialValue,3);
    expect(editorCalls(),selected);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
