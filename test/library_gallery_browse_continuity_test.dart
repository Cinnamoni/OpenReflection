// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  for(final (reduced,power,large) in [(false,false,false),(true,false,true),(false,true,false)]){
    testWidgets('Favourites grid and gallery keep the artwork in view (reduced=$reduced,power=$power,large=$large)',(tester)async{
      fixture.size(tester,large?const Size(320,780):const Size(390,844),scale:large?2:1);
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      fixture.mock();
      const n=40;
      final writes=<String>[];
      int proofs=0;
      final png=fixture.png;
      fixture.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'projectTags':'{}','languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark',
            if(power)'renderBudget':'Power saving'};
          case 'projects':return [for(int i=0;i<n;i++)['p$i',1700000000000-i*1000,png,100,1]];
          case 'libraryIndex':return jsonEncode({'tags':{for(int i=0;i<n;i++)'p$i':{'name':'Artwork $i'}},
            'photos':[for(int i=0;i<n;i++){'kind':'favorite','id':'f$i','project':'p$i',
              'date':1700000000000-i*1000,'hash':'hash$i','size':100}],'trash':[]});
          case 'list':return <String>[];
          case 'thumb':return png;
          case 'libraryProof':proofs++;return png;
          case 'librarySummaries':return '{}';
          default:writes.add(call.method);return null;
        }
      });
      app.main();await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Manage'));await tester.pumpAndSettle();
      await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
      final favourites=find.byKey(const ValueKey('home-favourites'));
      await tester.ensureVisible(favourites);await tester.pumpAndSettle();
      expect(favourites.hitTestable(),findsOneWidget);
      await tester.tap(favourites);await tester.pumpAndSettle();
      final grid=find.byType(GridView),toggle=find.byKey(const ValueKey('library-favourites-gallery-toggle'));
      final pages=find.byKey(const ValueKey('favourites-gallery-pages'));
      final position=find.byKey(const ValueKey('favourites-gallery-position'));
      Finder record(int index)=>find.byKey(ValueKey('record-favorite/f$index'));
      ScrollController gridController()=>tester.widget<GridView>(grid).controller!;
      PageController galleryController()=>tester.widget<PageView>(pages).controller!;
      double gridOffset()=>gridController().offset;
      List<int> visible(){
        final viewport=tester.getRect(grid);
        final full=[for(int i=0;i<n;i++)if(record(i).evaluate().isNotEmpty&&
          tester.getRect(record(i)).top>=viewport.top-.5&&tester.getRect(record(i)).bottom<=viewport.bottom+.5)i];
        if(full.isNotEmpty)return full;
        // On a large-text narrow screen one card can be taller than the
        // viewport. Use the artwork with the greatest visible portion.
        final portions={for(int i=0;i<n;i++)if(record(i).evaluate().isNotEmpty&&
          tester.getRect(record(i)).overlaps(viewport))i:tester.getRect(record(i)).intersect(viewport).height};
        if(portions.isEmpty)return [];
        final max=portions.values.reduce((a,b)=>a>b?a:b);
        return portions.keys.where((i)=>portions[i]!>=max-.5).toList();
      }
      Future<void> switchView()async{
        expect(toggle.hitTestable(),findsOneWidget);
        await tester.tap(toggle);await tester.pumpAndSettle();
      }
      Future<void> gridScroll(double fraction)async{
        final c=gridController();c.jumpTo(c.position.maxScrollExtent*fraction);await tester.pumpAndSettle();
      }
      Future<void> browse(int index)async{
        galleryController().jumpToPage(index);await tester.pumpAndSettle();
        expect(tester.widget<Text>(position).data,'${index+1} of $n');
      }
      await gridScroll(.72);
      final shown=visible(),oldOffset=gridOffset();
      expect(shown,isNotEmpty);expect(shown.first,greaterThan(0));
      await switchView();
      final focused=galleryController().page!.round();
      print('GALLERY HANDOFF firstVisible=${shown.first} focused=$focused oldOffset=$oldOffset');
      expect(shown,contains(focused),reason:'Opening Gallery should continue at already visible artwork');
      await switchView();
      expect(visible(),contains(focused));
      expect(gridOffset(),closeTo(oldOffset,.5),reason:'Do not reposition the grid if the focus is already visible');
      await switchView();
      expect(galleryController().page,closeTo(focused,.01));
      await browse(0);
      await switchView();
      print('GALLERY HANDOFF after moving to first: visible=${visible()} offset=${gridOffset()}');
      expect(visible(),contains(0),reason:'Grid must reveal the artwork the user just browsed');
      await gridScroll(.8);
      final newShown=visible();
      await switchView();
      expect(newShown,contains(galleryController().page!.round()),reason:'A later deliberate grid scroll supersedes old Gallery focus');
      await browse(n-1);
      if(!large&&!power){
        // The grid's column geometry may have changed while the Gallery
        // was open. Reveal by stable identity in the new viewport.
        tester.view.physicalSize=const Size(780,390);await tester.pumpAndSettle();
        expect(galleryController().page,closeTo(n-1,.01));
      }
      final priorSize=tester.view.physicalSize;
      final controller=galleryController();
      tester.view.physicalSize=const Size(640,360);await tester.pumpAndSettle();
      final bounds=tester.getRect(record(n-1));
      print('GALLERY landscape large=$large power=$power art=$bounds stage=${tester.getRect(pages)}');
      expect(bounds.height,greaterThanOrEqualTo(180),reason:'Leave enough landscape height for actual artwork');
      expect(galleryController(),same(controller),reason:'Rotation must not restart browsing');
      expect(galleryController().page,closeTo(n-1,.01));
      expect(toggle.hitTestable(),findsOneWidget);
      expect(find.byType(TextField).hitTestable(),findsOneWidget);
      expect(find.byTooltip('Sort and filter').hitTestable(),findsOneWidget);
      expect(find.byTooltip('Previous photo').hitTestable(),findsOneWidget);
      await tester.tap(find.byTooltip('Previous photo'));await tester.pumpAndSettle();
      expect(galleryController().page,closeTo(n-2,.01));
      expect(tester.widget<Text>(position).data,'${n-1} of $n');
      await tester.tap(find.byTooltip('Next photo'));await tester.pumpAndSettle();
      expect(galleryController().page,closeTo(n-1,.01));
      expect(tester.widget<Text>(position).data,'$n of $n');
      tester.view.physicalSize=priorSize;await tester.pumpAndSettle();
      expect(galleryController(),same(controller));
      await tester.longPress(record(n-1));await tester.pumpAndSettle();
      expect(pages,findsNothing);expect(find.text('1 selected'),findsOneWidget);
      expect(visible(),contains(n-1),reason:'Long press must reveal the newly selected item in the grid');
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(galleryController().page,closeTo(n-1,.01));
      expect(writes.where((m)=>['removeProject','libraryTrash','libraryPurge','libraryPin','saveProject','projectTags'].contains(m)),isEmpty);
      expect(proofs,0);expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
