// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final shelf in ['recent','favourites','sent']){
    for(final (mode,reduced,navigation) in [('Full',false,false),('Off',false,false),('Full',true,false),('Full',false,true),('Full',true,true),('Minimal',false,false)]){
      testWidgets('Home $shelf navigates as one opaque page (mode=$mode,reduced=$reduced,navigation=$navigation)',(tester)async{
        f.size(tester,const Size(390,844));
        tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced,accessibleNavigation:navigation);
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        f.mock(animationMode:mode,renderBudget:'Power saving');
        app.main();await tester.pumpAndSettle();
        final recent=shelf=='recent',full=mode=='Full'&&!reduced;
        if(!recent){
          await tester.tap(find.byKey(ValueKey('home-$shelf')));await tester.pumpAndSettle();
        }
        final selected=find.byKey(ValueKey(recent?'home-open-project-a':
          'home-saved-photo-${shelf=='favourites'?'a':'c'}.e13'));
        await tester.ensureVisible(selected);await tester.pumpAndSettle();
        final home=find.byKey(const ValueKey('home-dashboard'));
        final surface=find.byKey(const ValueKey('studio-home-surface'));
        final before=tester.getRect(home);
        await tester.tap(selected);
        final page=find.byKey(const ValueKey('home-page-opening-translation'));
        final scale=find.byKey(const ValueKey('editor-artwork-scale'));
        for(int i=0;i<8;i++)await tester.pump();
        if(!recent){
          // The saved PNG is decoded while Home is still on screen.
          expect(home,findsOneWidget);
          for(int i=0;i<8&&find.byType(app.Review).evaluate().isEmpty;i++){
            await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:40)));
            await tester.pump();
          }
          expect(find.byType(app.Review),findsOneWidget);
          final artwork=find.byKey(const ValueKey('transfer-artwork'));
          expect(artwork,findsOneWidget);
          final slide=find.ancestor(of:find.byType(app.Review),matching:find.byType(SlideTransition)).first;
          double dx()=>tester.widget<SlideTransition>(slide).position.value.dx;
          final first=dx();
          if(full){
            expect(first,inInclusiveRange(.5,1));
            await tester.pump(const Duration(milliseconds:64));
            expect(dx(),lessThan(first));expect(dx(),greaterThan(0));
          }else{expect(first,0);}
          await tester.pumpAndSettle();
          expect(dx(),0);
        }else{
          expect(page,findsOneWidget);
          double dx()=>tester.widget<FractionalTranslation>(page).translation.dx;
          double artworkScale()=>tester.widget<Transform>(scale).transform.storage[0];
          final first=dx();
          expect(artworkScale(),1,reason:'Artwork is already at its final scale');
          if(full){
            expect(first,inInclusiveRange(.85,1));
            expect(surface,findsOneWidget);
            expect(tester.getRect(home),before,reason:'The departing Home has no layout jump');
            await tester.pump(const Duration(milliseconds:65));
            expect(dx(),lessThan(first));expect(dx(),greaterThan(0));
            expect(surface,findsOneWidget);
            expect(artworkScale(),1);
            final beforeStall=dx();
            await tester.pump(const Duration(milliseconds:450));
            expect(dx(),lessThan(beforeStall));
            expect(dx(),greaterThan(0),reason:'One slow frame must not skip the page entrance');
            expect(surface,findsOneWidget);
          }else{expect(first,0);}
          await tester.pumpAndSettle();
          expect(dx(),0);expect(artworkScale(),1);
          expect(surface,findsNothing,reason:'Detach the old page when the new page covers it');
          await tester.pump(const Duration(milliseconds:350));
          expect(dx(),0,reason:'Preview or settings updates cannot replay navigation');
        }
        final reads=f.calls.where((c)=>c.method==(recent?'openProject':'saved'));
        expect(reads.length,1);
        expect(tester.takeException(),isNull);
      });
    }
  }
  for(final fails in [false,true])testWidgets('Byte-backed Home stays visible until the first proof or retry (failure=$fails)',(tester)async{
    f.size(tester,const Size(390,844));
    final draft=Completer<Map?>(),render=Completer<Map?>();
    f.mock(animationMode:'Full',workingSource:[-1,800,1000,1],draftReply:draft,renderReply:render);
    app.main();await tester.pumpAndSettle();
    final home=find.byKey(const ValueKey('home-dashboard'));
    final page=find.byKey(const ValueKey('home-page-opening-translation'));
    final before=tester.getRect(home);
    await tester.tap(find.byKey(const ValueKey('home-open-project-a')));
    for(int i=0;i<8;i++)await tester.pump();
    await tester.pump(const Duration(milliseconds:400));
    expect(home,findsOneWidget);expect(tester.getRect(home),before);
    expect(page,findsNothing,reason:'Do not spend the transition on a spinner');
    expect(find.byKey(const ValueKey('editor-byte-proof')),findsNothing);
    expect(f.calls.where((c)=>c.method=='openProject').length,1);
    if(fails){
      draft.complete(null);render.complete(null);await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Preview unavailable'),findsWidgets);
      expect(home,findsNothing);
    }else{
      draft.complete({'bytes':f.png});await tester.pump();
      for(int i=0;i<12&&page.evaluate().isEmpty;i++){
        await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:40)));
        await tester.pump();
      }
      expect(page,findsOneWidget);expect(home,findsOneWidget);
      expect(find.byKey(const ValueKey('editor-byte-proof')),findsOneWidget);
      expect(tester.widget<FractionalTranslation>(page).translation.dx,greaterThan(0));
      render.complete({'bytes':f.png,'thumb':f.png});
      await tester.pumpAndSettle();
      expect(home,findsNothing);expect(find.byKey(const ValueKey('editor-byte-proof')),findsOneWidget);
      expect(tester.widget<FractionalTranslation>(page).translation.dx,0);
    }
    expect(tester.takeException(),isNull);
  });

}
