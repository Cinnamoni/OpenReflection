// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (reduced,power) in [(false,false),(true,false),(false,true)]){
    testWidgets('Home shelf paging respects motion settings and refresh does not move art (reduced=$reduced,power=$power)',(tester)async{
      f.size(tester,reduced?const Size(320,780):const Size(390,844),scale:reduced?2:1);
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      f.mock();
      final rows=[for(int i=0;i<20;i++)['p$i',1700000000000-i,f.png,100,1]];
      final pending=Completer<List<dynamic>?>();
      int projectReads=0,listReads=0,indexReads=0,thumbReads=0;
      final writes=<String>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'projectTags':'{}','languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':reduced?'Light':'Dark',if(power)'renderBudget':'Power saving'};
          case 'projects':
            projectReads++;
            if(projectReads==3)return pending.future;
            return rows;
          case 'libraryIndex':indexReads++;return jsonEncode({'tags':{},'photos':[],'trash':[]});
          case 'librarySummaries':return '{}';
          case 'list':listReads++;return [for(int i=0;i<20;i++)'f$i.e13'];
          case 'thumb':thumbReads++;return f.png;
          default:writes.add(call.method);return null;
        }
      });
      app.main();await tester.pumpAndSettle();
      Future<void> visible(Finder target)async{
        if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,120,scrollable:find.descendant(
          of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
      }
      ScrollPosition position(Finder gallery)=>tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
      Future<void> page({required bool saved})async{
        final gallery=find.byKey(ValueKey(saved?'home-saved-gallery':'home-project-gallery'));
        final next=find.byKey(ValueKey(saved?'home-saved-next':'home-recent-next'));
        final previous=find.byKey(ValueKey(saved?'home-saved-previous':'home-recent-previous'));
        await visible(next);
        final pos=position(gallery),before=pos.pixels,frame=tester.getRect(gallery);
        final reads=projectReads,lists=listReads;
        await tester.tap(next);await tester.pump();
        final first=pos.pixels;await tester.pump();await tester.pump(const Duration(milliseconds:55));
        final middle=pos.pixels;await tester.pumpAndSettle();
        final settled=pos.pixels;
        print('HOME reduced=$reduced power=$power saved=$saved before=$before first=$first middle=$middle settled=$settled');
        expect(settled,greaterThan(before));
        if(reduced||power){expect(first,settled);expect(middle,settled);}
        else{expect(first,before);expect(middle,inExclusiveRange(before,settled));}
        expect(tester.getRect(gallery),frame);
        expect(projectReads,reads);expect(listReads,lists);
        await tester.tap(previous);await tester.pumpAndSettle();
        expect(pos.pixels,before);
      }
      await page(saved:false);
      final recent=find.byKey(const ValueKey('home-recent'));
      final favourites=find.byKey(const ValueKey('home-favourites'));
      await visible(favourites);await tester.tap(favourites);await tester.pumpAndSettle();
      await page(saved:true);
      final sent=find.byKey(const ValueKey('home-sent'));
      await visible(sent);await tester.tap(sent);await tester.pumpAndSettle();
      await page(saved:true);
      final lists=listReads;
      await visible(recent);await tester.tap(recent);await tester.pumpAndSettle();
      await visible(favourites);await tester.tap(favourites);await tester.pumpAndSettle();
      expect(listReads,lists);
      await visible(recent);await tester.tap(recent);await tester.pumpAndSettle();
      final manage=find.text('Manage');
      await visible(manage);
      final gallery=find.byKey(const ValueKey('home-project-gallery'));
      final resume=find.byKey(const ValueKey('home-continue-project'));
      final firstCard=find.byKey(const ValueKey('home-open-project-p0'));
      final galleryBefore=tester.getRect(gallery),resumeBefore=tester.getRect(resume),cardBefore=tester.getRect(firstCard);
      final range=find.byKey(const ValueKey('home-recent-range')),rangeBefore=tester.widget<Text>(range).data;

      await tester.tap(manage);await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('record-project/p0')),findsOneWidget);
      final before=projectReads;
      await tester.binding.handlePopRoute();await tester.pump();
      await tester.pump(const Duration(milliseconds:500));await tester.pump();
      expect(projectReads,before+1);
      expect(find.byType(LinearProgressIndicator),findsOneWidget);
      expect(tester.widget<Semantics>(firstCard).properties.enabled,false);
      print('HOME reduced=$reduced power=$power refresh before=$galleryBefore actual=${tester.getRect(gallery)}');
      expect(tester.getRect(gallery),galleryBefore,reason:'Refresh must not move the Recent artwork on return from Library');
      expect(tester.getRect(resume),resumeBefore);expect(tester.getRect(firstCard),cardBefore);
      expect(tester.widget<Text>(range).data,rangeBefore);
      pending.complete(rows);await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator),findsNothing);
      expect(tester.widget<Semantics>(firstCard).properties.enabled,true);
      expect(tester.getRect(gallery),galleryBefore);expect(tester.getRect(firstCard),cardBefore);
      expect(tester.widget<Text>(range).data,rangeBefore);
      expect(projectReads,before+1);
      expect(writes.where((m)=>['saveProject','removeProject','projectTags','render','libraryTrash'].contains(m)),isEmpty);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
