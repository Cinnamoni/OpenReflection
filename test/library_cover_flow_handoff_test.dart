// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  for(final full in [false,true])testWidgets('Cover Flow keeps the moving stage mounted across focus handoff (fullscreen=$full)',(tester)async{
    fixture.size(tester,full?const Size(320,780):const Size(390,844),scale:full?1.8:1);
    fixture.mock();
    int proofs=0,thumbs=0;
    final messenger=fixture.messenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':full?'Light':'Dark'};
        case 'projects':return [for(int i=0;i<4;i++)['p$i',100-i,fixture.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{for(int i=0;i<4;i++)'p$i':{'name':'Artwork $i'}},
          'photos':[for(int i=0;i<4;i++){'kind':'favorite','id':'f$i','project':'p$i','date':100-i,
            'hash':'h$i','size':100}],'trash':[]});
        case 'list':return [];
        case 'thumb':thumbs++;return fixture.png;
        case 'libraryProof':proofs++;return fixture.png;
        case 'librarySummaries':return '{}';
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
      await tester.tap(f);await tester.pumpAndSettle();
    }
    await tap(find.text('Manage'));await tap(find.byKey(const ValueKey('home-favourites')));
    await tap(find.byKey(const ValueKey('library-favourites-gallery-toggle')));
    if(full)await tap(find.byTooltip('Full screen'));
    final pages=find.byKey(const ValueKey('favourites-gallery-pages'));
    final count=find.byKey(const ValueKey('favourites-gallery-position'));
    final pageController=tester.widget<PageView>(pages).controller!;
    Finder tile(int i)=>find.byKey(ValueKey('record-favorite/f$i'));
    final startThumbs=thumbs;
    String? position()=>tester.widget<Text>(count).data;
    double page()=>pageController.page!;
    // Sample the actual arrow-driven frame clock. The lazy PageView
    // should not be rebuilt at the instant nearest-page identity changes.
    await tester.tap(find.byTooltip('Next photo'));await tester.pump();
    final stage=tester.widget<PageView>(pages);
    final first= tester.element(tile(0)),second=tester.element(tile(1));
    var crossed=false;
    for(int i=0;i<20;i++){
      await tester.pump(const Duration(milliseconds:16));
      if(page()>.5&&page()<.95)crossed=true;
      if(page()<.95){
        expect(tester.widget<PageView>(pages),same(stage),
          reason:'No wholesale gallery rebuild at mid-motion page=${page()}');
        expect(tester.element(tile(0)),same(first));
        expect(tester.element(tile(1)),same(second));
      }
    }
    expect(crossed,isTrue);
    await tester.pumpAndSettle();
    expect(position(),'2 of 4');
    expect(page(),closeTo(1,.001));
    // A held touch crosses the same midpoint and can reverse without
    // changing the child delegate or the source artwork.
    final gesture=await tester.startGesture(tester.getCenter(pages));
    await gesture.moveBy(const Offset(-24,0));await tester.pump(const Duration(milliseconds:16));
    final touchStage=tester.widget<PageView>(pages);
    final stride=pageController.position.viewportDimension*pageController.viewportFraction;
    await gesture.moveBy(Offset(-stride*.44,0));await tester.pump(const Duration(milliseconds:16));
    expect(page(),inExclusiveRange(1.25,1.5));
    await gesture.moveBy(Offset(-stride*.13,0));await tester.pump(const Duration(milliseconds:16));
    expect(page(),inExclusiveRange(1.5,1.75));
    expect(tester.widget<PageView>(pages),same(touchStage),
      reason:'A swipe must not rebuild/reposition the stage when it passes another photo');
    await gesture.moveBy(Offset(stride*.12,0));await tester.pump(const Duration(milliseconds:16));
    expect(page(),lessThan(1.5));expect(tester.widget<PageView>(pages),same(touchStage));
    await gesture.moveBy(Offset(-stride*.43,0));await tester.pump(const Duration(milliseconds:100));
    await gesture.up();await tester.pumpAndSettle();expect(position(),'3 of 4');
    expect(page(),closeTo(2,.001));
    expect(proofs,0);expect(thumbs,lessThanOrEqualTo(startThumbs+4));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
