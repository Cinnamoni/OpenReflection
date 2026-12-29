// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:math' as math;
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (reduced,power,large) in [(false,false,false),(true,false,true),(false,true,false)]){
    testWidgets('Museum wall browses multiple rows and preserves focus (reduced=$reduced,power=$power,large=$large)',(tester)async{
      f.size(tester,large?const Size(320,780):const Size(390,844),scale:large?2:1);
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      f.mock();const n=36;
      var proofs=0,thumbs=0;final writes=<String>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'projectTags':'{}','languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark',
            if(power)'renderBudget':'Power saving'};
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
      ScrollController controller()=>tester.widget<ListView>(prints).controller!;
      expect(wall,findsOneWidget);
      expect(find.byKey(const ValueKey('favourites-gallery-pages')),findsNothing);
      expect(position(),'1 of $n');
      expect(frame(0),findsOneWidget);expect(frame(1),findsOneWidget);
      // Distinct artwork is hung on multiple rows, not stacked in the
      // same middle slot of a single-row carousel.
      final first=tester.getRect(frame(0)),second=tester.getRect(frame(1));
      expect(second.top-first.top,greaterThan(first.height*.75));
      expect((second.center.dx-first.center.dx).abs(),lessThan(2));
      int visibleCount()=>[for(int i=0;i<n;i++)if(frame(i).evaluate().isNotEmpty&&
        tester.getRect(frame(i)).intersect(tester.getRect(prints)).width>30&&
        tester.getRect(frame(i)).intersect(tester.getRect(prints)).height>30)i].length;
      expect(visibleCount(),greaterThanOrEqualTo(4));
      expect(thumbs,lessThan(n),reason:'The wall decodes only nearby artworks');
      print('MUSEUM normal size=${tester.getSize(wall)} rows ${first.top}, ${second.top} visible=${visibleCount()} thumbs=$thumbs');
      // Tap a different print and advance through the next row with an arrow.
      await tap(frame(1));expect(position(),'2 of $n');
      final start=controller().offset;
      await tester.tap(find.byTooltip('Next photo'));await tester.pump();
      final movingWall=tester.widget<ListView>(prints);
      if(!reduced&&!power){
        await tester.pump(const Duration(milliseconds:16));
        final early=controller().offset;
        await tester.pump(const Duration(milliseconds:80));
        final later=controller().offset;
        expect(early,greaterThan(start));expect(later,greaterThan(early));
        expect(tester.widget<ListView>(prints),same(movingWall),reason:'Wall scroll does not replace the moving stage');
        await tester.pumpAndSettle();
        expect(controller().offset,greaterThan(later),reason:'The wall eases into its new column');
      }else{
        final snapped=controller().offset;
        await tester.pump(const Duration(milliseconds:100));
        expect(controller().offset,closeTo(snapped,.001));
      }
      expect(position(),'3 of $n');
      final before=controller().offset;
      // The same wall scrolls horizontally with a real drag.
      await tester.drag(prints,Offset(-math.min(600.0,controller().position.maxScrollExtent-before),0));
      await tester.pumpAndSettle();
      expect(controller().offset,greaterThan(before+100));
      expect(focused(),greaterThan(2));
      final chosen=focused();
      expect(frame(chosen),findsOneWidget);
      await tap(find.byTooltip('Full screen'));
      expect(wall,findsOneWidget,reason:'Full screen retains the room, not the single-row carousel');
      expect(focused(),chosen);expect(frame(chosen),findsOneWidget);
      expect(find.byTooltip('Focus Carousel'),findsOneWidget);
      expect(visibleCount(),greaterThanOrEqualTo(6),reason:'Full screen shows a larger wall of artwork');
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
      final priorSize=tester.view.physicalSize,priorController=controller();
      tester.view.physicalSize=const Size(640,360);await tester.pumpAndSettle();
      expect(focused(),chosen);expect(frame(chosen),findsOneWidget);
      expect(controller(),same(priorController),reason:'Changing wall geometry retains the scroll controller');
      tester.view.physicalSize=priorSize;await tester.pumpAndSettle();
      expect(focused(),chosen);expect(frame(chosen),findsOneWidget);
      await tap(find.byTooltip('Focus Carousel'));
      expect(wall,findsNothing);expect(focused(),chosen);
      final pages=find.byKey(const ValueKey('favourites-gallery-pages'));
      expect(tester.widget<PageView>(pages).controller!.page,closeTo(chosen.toDouble(),.001));
      await tap(find.byTooltip('Gallery room'));expect(focused(),chosen);
      expect(frame(chosen),findsOneWidget);
      // The focused print still opens the existing action sheet.
      await tap(find.byKey(ValueKey('record-favorite/f$chosen')));
      expect(find.text('Preview'),findsOneWidget);expect(proofs,0);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField),'Artwork code${100+chosen}x');await tester.pumpAndSettle();
      expect(wall,findsOneWidget);expect(position(),'1 of 1');expect(frame(chosen),findsOneWidget);
      // A filtered single print is centred, not left against an empty wall.
      expect(tester.getCenter(frame(chosen)).dx,closeTo(tester.getCenter(wall).dx,2));
      await tester.enterText(find.byType(TextField),'');await tester.pumpAndSettle();
      expect(focused(),chosen);expect(frame(chosen),findsOneWidget);
      expect(writes.where((m)=>['libraryTrash','libraryPurge','libraryPin','saveProject','projectTags','removeProject'].contains(m)),isEmpty);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
