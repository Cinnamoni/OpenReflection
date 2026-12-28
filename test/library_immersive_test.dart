// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final reduced in [false,true])testWidgets('Fullscreen Gallery opens a proof and preserves focus (reduced=$reduced)',(tester)async{
    f.size(tester,reduced?const Size(320,780):const Size(390,844));
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    if(reduced){
      tester.platformDispatcher.textScaleFactorTestValue=1.8;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
    f.mock();
    final writes=<String>[];
    var proofs=0;
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':reduced?'Light':'Dark'};
        case 'projects':return [
          ['a',30,f.png,100,1],['b',20,f.png,100,1],['c',10,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{
          'a':{'name':'Sunflower'},'b':{'name':'Kimono'},'c':{'name':'Landscape','star':true}},
          'photos':[
            {'kind':'favorite','id':'f1','project':'a','date':30,'hash':'one','size':100},
            {'kind':'favorite','id':'f2','project':'b','date':20,'hash':'two','size':100}
          ],'trash':[]});
        case 'list':return <String>[];
        case 'thumb':return f.png;
        case 'libraryProof':proofs++;return f.png;
        case 'librarySummaries':return '{}';
        default:writes.add(call.method);return null;
      }
    });
    app.main();await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Manage'));await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final toggle=find.byKey(const ValueKey('library-favourites-gallery-toggle'));
    final gallery=find.byKey(const ValueKey('library-favourites-gallery'));
    final pages=find.byKey(const ValueKey('favourites-gallery-pages'));
    final position=find.byKey(const ValueKey('favourites-gallery-position'));
    Finder record(String id)=>find.byKey(ValueKey('record-$id'));
    String? count()=>tester.widget<Text>(position).data;
    IconButton arrow(String tooltip)=>tester.widget<IconButton>(
      find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip==tooltip));
    Future<void> tab(String id)async{
      final target=find.byKey(ValueKey('home-$id'));
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      await tester.tap(target);await tester.pumpAndSettle();
    }
    expect(toggle,findsNothing);
    await tab('favourites');
    expect(gallery,findsNothing,reason:'Grid is the default');
    expect(record('favorite/f1'),findsOneWidget);
    expect(record('project/c'),findsOneWidget,reason:'Legacy starred editable projects remain visible');
    await tester.tap(toggle);await tester.pumpAndSettle();
    expect(gallery,findsOneWidget);
    expect(count(),'1 of 3');
    await tester.tap(find.byIcon(Icons.fullscreen));await tester.pumpAndSettle();
    expect(find.byType(TextField),findsNothing);
    await tester.tap(find.byTooltip('Next photo'));await tester.pumpAndSettle();
    expect(count(),'2 of 3');
    await tester.tap(record('favorite/f2'));await tester.pumpAndSettle();
    expect(proofs,1);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(count(),'2 of 3');
    expect(find.byType(TextField),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
