// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' show SemanticsAction;
import 'package:flutter/semantics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (reduced,power,large) in [(false,false,false),(true,false,false),(false,true,false),(false,false,true)])testWidgets('Gallery focus chrome follows the artwork (reduced=$reduced,power=$power,large=$large)',(tester)async{
    f.size(tester,large?const Size(320,780):const Size(390,844));
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    if(large){
      tester.platformDispatcher.textScaleFactorTestValue=2;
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
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark',if(power)'renderBudget':'Power saving'};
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
    final semantics=tester.ensureSemantics();
    try{
    final controller=tester.widget<PageView>(pages).controller!;
    Matrix4 pose(String id)=>tester.widget<Transform>(find.byKey(
      ValueKey('favourites-gallery-transform-$id'))).transform;
    final originalSide=pose('favorite/f2');
    expect(originalSide.entry(0,0),closeTo(reduced||power ? 1 : .92,.001));
    expect(originalSide.entry(0,2),0);
    expect(originalSide.entry(2,3),0);
    expect(pose('favorite/f1').entry(0,0),1);
    final sizeBefore=tester.getSize(record('favorite/f1'));
    final beforeWrites=List.of(writes);
    Finder heart(String id)=>find.descendant(of:record(id),matching:find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Unfavourite'));
    bool hasHeartSemantics(SemanticsNode node){
      if(node.getSemanticsData().tooltip=='Unfavourite')return true;
      var found=false;
      node.visitChildren((child){found|=hasHeartSemantics(child);return !found;});
      return found;
    }
    double opacity(String id){
      final marker=heart(id);
      if(marker.evaluate().isEmpty)return 0;
      final fades=find.ancestor(of:marker,matching:find.byType(Opacity));
      return fades.evaluate().fold<double>(1.0,(value,element)=>value*(element.widget as Opacity).opacity);
    }
    Future<void> page(double index)async{
      controller.jumpTo(controller.position.viewportDimension*controller.viewportFraction*index);
      await tester.pump();await tester.pump();
    }
    final values=<double>[];
    values.add(opacity('favorite/f1'));
    await page(.25);values.add(opacity('favorite/f1'));
    if(reduced||power){
      expect(pose('favorite/f1').entry(0,0),1);
      expect(pose('favorite/f2').entry(0,0),1);
    }else{
      expect(pose('favorite/f1').entry(0,0),lessThan(1));
      expect(pose('favorite/f2').entry(0,0),inExclusiveRange(originalSide.entry(0,0),1));
    }
    // Reversing towards the same artwork restores its badge continuously.
    await page(.1);final reversed=opacity('favorite/f1');
    await page(.25);expect(opacity('favorite/f1'),closeTo(values[1],.001));
    if(!reduced&&!power)expect(reversed,inExclusiveRange(values[1],1));
    await page(.48);values.add(opacity('favorite/f1'));
    if(!reduced&&!power){
      expect(heart('favorite/f1').hitTestable(),findsNothing);
      expect(hasHeartSemantics(tester.getSemantics(record('favorite/f1'))),isFalse);
    }
    await page(.52);values.add(opacity('favorite/f2'));
    if(!reduced&&!power){
      expect(heart('favorite/f2').hitTestable(),findsNothing);
      expect(hasHeartSemantics(tester.getSemantics(record('favorite/f2'))),isFalse);
    }
    await page(.75);values.add(opacity('favorite/f2'));
    await page(1);await tester.pumpAndSettle();
    values.add(opacity('favorite/f2'));
    print('GALLERY focus opacity $values');
    expect(count(),'2 of 3');
    expect(pose('favorite/f1').entry(0,0),closeTo(reduced||power ? 1 : .92,.001));
    expect(pose('favorite/f1').entry(0,2),0);
    expect(pose('favorite/f2').entry(0,0),1);
    expect(pose('favorite/f2').entry(2,3),0);
    expect(tester.getSize(record('favorite/f2')),sizeBefore);
    expect(tester.getSize(heart('favorite/f2')),const Size(48,48));
    expect(find.byTooltip('Unfavourite').hitTestable(),findsOneWidget);
    final heartSemantics=tester.getSemantics(heart('favorite/f2')).getSemanticsData();
    expect(heartSemantics.tooltip,'Unfavourite');
    expect(heartSemantics.hasAction(SemanticsAction.tap),isTrue);
    expect(proofs,0);
    expect(writes,beforeWrites);
    if(reduced||power){
      expect(values,[1,1,1,0,0,1],reason:'Reduced motion keeps the settled chrome until the next photo arrives');
    }else{
      expect(values.first,1);expect(values.last,1);
      expect(values[1],inExclusiveRange(0,1));expect(values[4],closeTo(values[1],.01));
      expect(values[2],lessThan(.05));expect(values[3],lessThan(.05));
    }
    await tester.tap(record('favorite/f2'));await tester.pumpAndSettle();
    expect(find.text('Preview'),findsOneWidget);
    expect(proofs,0);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    }finally{semantics.dispose();}
  });
}
