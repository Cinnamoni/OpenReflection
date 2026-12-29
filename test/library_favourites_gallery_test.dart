// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final reduced in [false,true])testWidgets('Favourites Gallery shares library records and actions (reduced=$reduced)',(tester)async{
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
    final nextTransform=find.byKey(const ValueKey('favourites-gallery-transform-favorite/f2'));
    final transform=tester.widget<Transform>(nextTransform).transform;
    // Artwork remains flat in both modes. Reduced motion keeps the
    // cropped neighbour without a decorative scale change.
    expect(transform.entry(3,2),0);
    expect(transform.entry(0,2),0);
    expect(transform.entry(2,3),0);
    expect(transform.entry(0,0),closeTo(reduced ? 1 : .92,.001));
    final centre=tester.widget<Transform>(find.byKey(
      const ValueKey('favourites-gallery-transform-favorite/f1'))).transform;
    expect(centre.entry(0,2),0);
    expect(centre.entry(2,3),0);
    final sideBounds=tester.getRect(record('favorite/f2'));
    final centreBounds=tester.getRect(record('favorite/f1'));
    expect(sideBounds.width,closeTo(centreBounds.width*(reduced ? 1 : .92),.5));
    final stage=tester.getRect(pages);
    final peek=sideBounds.intersect(stage).width;
    expect(peek,inExclusiveRange(16,stage.width*.18),
      reason:'Only a cropped preview of the neighbouring artwork is visible');
    expect(centreBounds.width/stage.width,inExclusiveRange(.72,.81),
      reason:'Give the active artwork most of the viewport');
    expect(arrow('Previous photo').onPressed,isNull);
    await tester.tap(find.byTooltip('Next photo'));await tester.pumpAndSettle();
    expect(count(),'2 of 3');
    // Dragging drives the same index; a settled card opens the existing actions.
    await tester.drag(pages,const Offset(-210,0));await tester.pumpAndSettle();
    expect(count(),'3 of 3');
    expect(arrow('Next photo').onPressed,isNull);
    await tester.tap(find.byTooltip('Previous photo'));await tester.pumpAndSettle();
    await tester.tap(record('favorite/f2'));await tester.pumpAndSettle();
    expect(find.text('Preview'),findsOneWidget);
    expect(find.text('Unfavourite'),findsOneWidget);
    expect(proofs,0,reason:'Browsing and opening actions never requests a full proof');
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(count(),'2 of 3');
    // Grid and tab switches preserve the focused stable ID.
    await tester.tap(toggle);await tester.pumpAndSettle();
    expect(gallery,findsNothing);
    expect(record('favorite/f2'),findsOneWidget);
    await tester.tap(toggle);await tester.pumpAndSettle();
    expect(count(),'2 of 3');
    await tab('sent');
    expect(toggle,findsNothing);
    await tab('favourites');
    expect(count(),'2 of 3');
    // A filtered collection re-centres the same image, not its old position.
    await tester.enterText(find.byType(TextField),'Kimono');await tester.pumpAndSettle();
    expect(count(),'1 of 1');
    expect(record('favorite/f2'),findsOneWidget);
    await tester.enterText(find.byType(TextField),'missing');await tester.pumpAndSettle();
    expect(gallery,findsNothing);
    expect(find.text('No matching projects'),findsOneWidget);
    await tester.enterText(find.byType(TextField),'');await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();await tester.pumpAndSettle();
    expect(count(),'2 of 3');
    await tester.longPress(record('favorite/f2'));await tester.pumpAndSettle();
    expect(gallery,findsNothing);
    expect(find.text('1 selected'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(gallery,findsOneWidget);
    expect(count(),'2 of 3');
    expect(writes.where((m)=>['removeProject','libraryTrash','libraryPurge','libraryPin','saveProject','projectTags'].contains(m)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
