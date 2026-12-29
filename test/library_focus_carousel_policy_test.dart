// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final mode in ['Adaptive','Minimal','Full','Off'])testWidgets(
    'Focus Carousel honours $mode without a midpoint identity switch',(tester)async{
    f.size(tester,const Size(390,844));
    f.mock();int proofs=0;
    final writes=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Dark',
          'renderBudget':'Power saving','motionConstrained':false,'animationMode':mode};
        case 'projects':return [for(int i=0;i<4;i++)['p$i',100-i,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{for(int i=0;i<4;i++)'p$i':{'name':'Artwork $i'}},
          'photos':[for(int i=0;i<4;i++){'kind':'favorite','id':'f$i','project':'p$i','date':100-i,
            'hash':'h$i','size':100}],'trash':[]});
        case 'list':return [];
        case 'thumb':return f.png;
        case 'libraryProof':proofs++;return f.png;
        case 'librarySummaries':return '{}';
        default:writes.add(call.method);return null;
      }
    });
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.text('Manage'));await tap(find.byKey(const ValueKey('home-favourites')));
    await tap(find.byKey(const ValueKey('library-favourites-gallery-toggle')));
    final pages=find.byKey(const ValueKey('favourites-gallery-pages'));
    final count=find.byKey(const ValueKey('favourites-gallery-position'));
    final c=tester.widget<PageView>(pages).controller!;
    final dynamic studio=tester.state(find.byType(app.Studio,skipOffstage:false));
    expect(studio.economy,isTrue,reason:'Rendering budget remains independently Power saving');
    String? position()=>tester.widget<Text>(count).data;
    double page()=>c.page!;
    Finder record(int i)=>find.byKey(ValueKey('record-favorite/f$i'));
    double scale(int i)=>tester.widget<Transform>(find.byKey(
      ValueKey('favourites-gallery-transform-favorite/f$i'))).transform.entry(0,0);
    Finder heart(int i)=>find.descendant(of:record(i),matching:find.byTooltip('Unfavourite'));
    final beforeWrites=List.of(writes);
    await tester.tap(find.byTooltip('Next photo'));await tester.pump();
    if(mode=='Off'){
      expect(page(),closeTo(1,.001));expect(position(),'2 of 4');
    }else{
      await tester.pump(const Duration(milliseconds:80));
      final before=page();
      expect(before,inExclusiveRange(.15,.8),reason:'Even Minimal uses a basic navigation glide');
      expect(position(),'1 of 4');
      expect(heart(0).hitTestable(),findsNothing);
      expect(heart(1).hitTestable(),findsNothing);
      if(mode=='Adaptive'){
        final beforeScale=scale(1);
        final firstElement=tester.element(record(0)),secondElement=tester.element(record(1));
        final slow=ui.FrameTiming(vsyncStart:0,buildStart:0,buildFinish:100000,
          rasterStart:100000,rasterFinish:120000,rasterFinishWallTime:120000);
        studio.trackPreviewFrames(List<ui.FrameTiming>.filled(4,slow));
        await tester.pump();
        expect(studio.motionConserve,isTrue,reason:'Actual Adaptive policy has degraded to Minimal');
        expect(page(),closeTo(before,.002),reason:'Pressure must not snap the arrow to its destination');
        expect(scale(1),closeTo(beforeScale,.001),reason:'No pose jump when pressure changes');
        expect(tester.element(record(0)),same(firstElement));
        expect(tester.element(record(1)),same(secondElement));
        await tester.pump(const Duration(milliseconds:16));
        expect(page(),greaterThan(before));
      }
      await tester.pumpAndSettle();
      expect(page(),closeTo(1,.001));expect(position(),'2 of 4');
      expect(heart(1).hitTestable(),findsOneWidget);
      if(mode=='Adaptive'){
        final gesture=await tester.startGesture(tester.getCenter(pages));
        final stride=c.position.viewportDimension*c.viewportFraction;
        await gesture.moveBy(const Offset(-24,0));await tester.pump(const Duration(milliseconds:16));
        await gesture.moveBy(Offset(-stride*.44,0));await tester.pump(const Duration(milliseconds:16));
        final held=page();
        expect(held,inExclusiveRange(1.25,1.6));
        final healthy=ui.FrameTiming(vsyncStart:0,buildStart:0,buildFinish:1000,
          rasterStart:1000,rasterFinish:2000,rasterFinishWallTime:2000);
        studio.trackPreviewFrames(List<ui.FrameTiming>.filled(24,healthy));
        await tester.pump();
        expect(studio.motionConserve,isFalse,reason:'Actual Adaptive policy recovers to Full');
        expect(page(),closeTo(held,.002),reason:'Policy recovery cannot reposition a held swipe');
        await gesture.moveBy(Offset(-stride*.28,0));await tester.pump(const Duration(milliseconds:100));
        expect(position(),'2 of 4',reason:'The next photo is not active until the glide settles');
        await gesture.up();await tester.pumpAndSettle();
        expect(page(),closeTo(2,.001));expect(position(),'3 of 4');
      }
    }
    expect(proofs,0);expect(writes,beforeWrites);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
