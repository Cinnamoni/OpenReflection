// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (reduced,power,large,mode) in [(false,false,false,null),(true,false,true,null),(false,true,false,null),(false,true,false,'Adaptive')]){
    testWidgets('Museum cluster follows two-axis browsing and preserves focus (reduced=$reduced,power=$power,large=$large,mode=$mode)',(tester)async{
      f.size(tester,large?const Size(320,780):const Size(390,844),scale:large?2:1);
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      f.mock();const n=96;
      var proofs=0,thumbs=0;final writes=<String>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'projectTags':'{}','languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark',
            if(power)'renderBudget':'Power saving',if(mode!=null)'animationMode':mode,'motionConstrained':false};
          case 'projects':return [for(int i=0;i<n;i++)['p$i',100-i,f.png,100,1]];
          case 'libraryIndex':return jsonEncode({'tags':{for(int i=0;i<n;i++)'p$i':{'name':'Artwork code${100+i}x'}},
            'photos':[for(int i=0;i<n;i++){'kind':'favorite','id':'f$i','project':'p$i','date':100-i,
              'hash':'h$i','size':100}],'trash':[]});
          case 'list':return [];
          case 'thumb':thumbs++;return f.png;
          case 'libraryProof':proofs++;return f.png;
          case 'librarySummaries':return '{}';
          default:writes.add(call.method);return null;
        }
      });
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder finder)async{
        await tester.ensureVisible(finder);await tester.pumpAndSettle();
        expect(finder.hitTestable(),findsOneWidget);
        await tester.tap(finder);await tester.pumpAndSettle();
      }
      await tap(find.text('Manage'));await tap(find.byKey(const ValueKey('home-favourites')));
      await tap(find.byKey(const ValueKey('library-favourites-gallery-toggle')));
      await tap(find.byTooltip('Gallery room'));
      final wall=find.byKey(const ValueKey('museum-gallery-wall'));
      final prints=find.byKey(const ValueKey('museum-gallery-prints'));
      Finder frame(int i)=>find.byKey(ValueKey('museum-print-favorite/f$i'));
      final count=find.byKey(const ValueKey('favourites-gallery-position'));
      String? position()=>tester.widget<Text>(count).data;
      int focused()=>int.parse(position()!.split(' ').first)-1;
      dynamic lens()=>tester.widget<Flow>(prints).delegate;
      ValueNotifier<Offset> camera()=>lens().camera as ValueNotifier<Offset>;
      Offset offset()=>camera().value;
      double pitch()=>lens().pitch as double;
      final motion=!reduced&&(!power||mode!=null);
      expect(wall,findsOneWidget);
      expect(find.byKey(const ValueKey('favourites-gallery-pages')),findsNothing);
      expect(position(),'1 of $n');
      expect(frame(0),findsOneWidget);expect(frame(1),findsOneWidget);
      // The centre artwork is surrounded by staggered neighbours on
      // both axes, not arranged in a single row or vertical strip.
      final first=tester.getRect(frame(0)),right=tester.getRect(frame(1)),below=tester.getRect(frame(2));
      expect(first.center.dx,closeTo(tester.getCenter(prints).dx,1));
      expect(first.center.dy,closeTo(tester.getCenter(prints).dy,1));
      expect(right.center.dx-first.center.dx,greaterThan(60));
      expect(right.center.dy,closeTo(first.center.dy,1));
      expect(below.center.dy-first.center.dy,greaterThan(60));
      expect(below.center.dx-first.center.dx,greaterThan(20));
      expect(right.width,motion?lessThan(first.width*.9):closeTo(first.width,1));
      int visibleCount()=>[for(int i=0;i<n;i++)if(frame(i).evaluate().isNotEmpty&&
        tester.getRect(frame(i)).intersect(tester.getRect(prints)).width>20&&
        tester.getRect(frame(i)).intersect(tester.getRect(prints)).height>20)i].length;
      expect(visibleCount(),greaterThanOrEqualTo(7));
      expect(thumbs,lessThan(n),reason:'Only nearby framed artwork is decoded');
      expect(tester.widget<Flow>(prints).children.length,lessThanOrEqualTo(64));
      final initialThumbs=thumbs;
      print('MUSEUM normal size=${tester.getSize(wall)} centre=${first.size} side=${right.size} visible=${visibleCount()} thumbs=$thumbs');
      await tap(find.byTooltip('Next photo'));expect(position(),'2 of $n');
      expect(tester.getCenter(frame(1)),tester.getCenter(prints));
      final start=offset(),steadyCamera=camera();
      await tester.tap(find.byTooltip('Next photo'));await tester.pump();
      final beforeElement=tester.element(frame(1)),incomingElement=tester.element(frame(2));
      if(motion){
        await tester.pump(const Duration(milliseconds:16));
        final early=offset();
        await tester.pump(const Duration(milliseconds:80));
        final later=offset();
        expect((early-start).distance,greaterThan(0));
        expect((later-start).distance,greaterThan((early-start).distance));
        expect(position(),'2 of $n',reason:'Focus does not jump to the incoming image mid-motion');
        expect(camera(),same(steadyCamera));
        expect(tester.element(frame(1)),same(beforeElement));
        expect(tester.element(frame(2)),same(incomingElement),reason:'Repainting does not replace the artwork');
        if(mode=='Adaptive'){
          final dynamic studio=tester.state(find.byType(app.Studio,skipOffstage:false));
          final slow=ui.FrameTiming(vsyncStart:0,buildStart:0,buildFinish:100000,
            rasterStart:100000,rasterFinish:120000,rasterFinishWallTime:120000);
          studio.trackPreviewFrames(List<ui.FrameTiming>.filled(4,slow));await tester.pump();
          expect(studio.motionConserve,isTrue);
          expect((offset()-later).distance,lessThan(.002),reason:'Adaptive pressure never snaps the artwork cluster');
        }
        await tester.pumpAndSettle();
        expect((offset()-start).distance,greaterThan((later-start).distance),reason:'Ease into the next print');
      }else{
        final snapped=offset();
        await tester.pump(const Duration(milliseconds:100));
        expect((offset()-snapped).distance,lessThan(.001));
      }
      expect(position(),'3 of $n');
      expect(thumbs-initialThumbs,lessThanOrEqualTo(24),
        reason:'Moving between nearby prints must not thrash the bounded thumbnail cache');
      // The same cluster follows a held horizontal and vertical drag
      // continuously; selection and action chrome wait for the landing.
      final before=offset();
      final gesture=await tester.startGesture(tester.getCenter(prints));
      await gesture.moveBy(const Offset(-24,0));await tester.pump(const Duration(milliseconds:16));
      await gesture.moveBy(Offset(-pitch()*.67,0));await tester.pump(const Duration(milliseconds:16));
      final horizontal=offset();
      expect(horizontal.dx,greaterThan(before.dx+.45));
      expect(horizontal.dy,closeTo(before.dy,.002));
      await gesture.moveBy(Offset(0,-pitch()*.9));await tester.pump(const Duration(milliseconds:100));
      expect(offset().dy,greaterThan(horizontal.dy+.6));
      expect(position(),'3 of $n');
      await gesture.up();await tester.pumpAndSettle();
      expect(focused(),isNot(2));
      expect(thumbs,lessThan(n));
      expect(tester.widget<Flow>(prints).children.length,lessThanOrEqualTo(64));
      print('MUSEUM after arrows and real two-axis pan thumbs=$thumbs initial=$initialThumbs');
      final chosen=focused();
      expect(frame(chosen),findsOneWidget);
      await tap(find.byTooltip('Full screen'));
      expect(wall,findsOneWidget,reason:'Full screen retains the room, not the single-row carousel');
      expect(focused(),chosen);expect(frame(chosen),findsOneWidget);
      expect(find.byTooltip('Focus Carousel'),findsOneWidget);
      expect(visibleCount(),greaterThanOrEqualTo(7),reason:'Full screen shows artwork around the focus');
      print('MUSEUM fullscreen size=${tester.getSize(wall)} visible=${visibleCount()} focused=$chosen');
      if(!power&&!reduced&&Platform.environment['MUSEUM_PREVIEW']!=null){
        final path=Platform.environment['MUSEUM_PREVIEW']!;
        final view=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        await tester.runAsync(()async{
          final image=await view.toImage(tester.getRect(find.byType(Scaffold).last),pixelRatio:1);
          try{await File(path).writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
          finally{image.dispose();}
        });
      }
      await tap(find.byTooltip('Close'));expect(wall,findsOneWidget);expect(focused(),chosen);
      final priorSize=tester.view.physicalSize,priorCamera=camera(),priorOffset=offset();
      tester.view.physicalSize=const Size(640,360);await tester.pumpAndSettle();
      expect(focused(),chosen);expect(frame(chosen),findsOneWidget);
      expect(camera(),same(priorCamera),reason:'Changing geometry retains the camera');
      expect(offset(),priorOffset);
      expect(tester.widget<Flow>(prints).children.length,lessThanOrEqualTo(64));
      tester.view.physicalSize=priorSize;await tester.pumpAndSettle();
      expect(focused(),chosen);expect(frame(chosen),findsOneWidget);
      await tap(find.byTooltip('Focus Carousel'));
      expect(wall,findsNothing);expect(focused(),chosen);
      final pages=find.byKey(const ValueKey('favourites-gallery-pages'));
      expect(tester.widget<PageView>(pages).controller!.page,closeTo(chosen.toDouble(),.001));
      await tap(find.byTooltip('Gallery room'));expect(focused(),chosen);
      expect(frame(chosen),findsOneWidget);
      expect(find.descendant(of:frame(chosen),matching:find.byTooltip('Unfavourite')),findsNothing,
        reason:'The artwork is not obscured by an embedded touch target');
      expect(find.byTooltip('Unfavourite').hitTestable(),findsOneWidget,
        reason:'The focused print still has an accessible action in the toolbar');
      // The focused print now opens a larger view on demand. The
      // contextual sheet still exposes the associated record's actions.
      expect(proofs,0);
      await tester.tap(find.byKey(ValueKey('record-favorite/f$chosen')));
      await tester.pump();await tester.pump(const Duration(milliseconds:400));
      expect(find.byKey(const ValueKey('museum-artwork-detail')),findsOneWidget);
      expect(proofs,1);
      await tester.tap(find.byKey(const ValueKey('museum-artwork-options')));
      await tester.pump();await tester.pump(const Duration(milliseconds:300));
      expect(find.text('Unfavourite'),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pump(const Duration(milliseconds:400));
      expect(find.byKey(const ValueKey('museum-artwork-detail')),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(focused(),chosen);
      await tester.enterText(find.byType(TextField),'Artwork code${100+chosen}x');await tester.pumpAndSettle();
      expect(wall,findsOneWidget);expect(position(),'1 of 1');expect(frame(chosen),findsOneWidget);
      // A filtered single print is centred, not left against an empty wall.
      expect(tester.getCenter(frame(chosen)).dx,closeTo(tester.getCenter(wall).dx,2));
      expect(tester.getCenter(frame(chosen)).dy,closeTo(tester.getCenter(wall).dy,2));
      await tester.enterText(find.byType(TextField),'');await tester.pumpAndSettle();
      expect(focused(),chosen);expect(frame(chosen),findsOneWidget);
      expect(writes.where((m)=>['libraryTrash','libraryPurge','libraryPin','saveProject','projectTags','removeProject'].contains(m)),isEmpty);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
