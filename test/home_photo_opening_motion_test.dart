// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final shelf in ['recent','favourites','sent']){
    for(final (mode,reduced,navigation) in [('Full',false,false),('Off',false,false),('Full',true,false),('Full',false,true),('Full',true,true),('Minimal',false,false)]){
      testWidgets('Home $shelf artwork opens once (mode=$mode,reduced=$reduced,navigation=$navigation)',(tester)async{
        f.size(tester,const Size(390,844));
        tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced,accessibleNavigation:navigation);
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        f.mock(animationMode:mode,renderBudget:'Power saving');
        app.main();await tester.pumpAndSettle();
        final recent=shelf=='recent';
        if(!recent){
          await tester.tap(find.byKey(ValueKey('home-$shelf')));await tester.pumpAndSettle();
        }
        final selected=find.byKey(ValueKey(recent?'home-open-project-a':
          'home-saved-photo-${shelf=='favourites'?'a':'c'}.e13'));
        await tester.ensureVisible(selected);await tester.pumpAndSettle();
        await tester.tap(selected);
        final transform=find.byKey(const ValueKey('home-photo-opening-transform'));
        final opacity=find.byKey(const ValueKey('home-photo-opening-opacity'));
        // Pump without advancing the fake clock until the native handoff
        // has mounted the destination. Saved PNGs decode on the IO thread.
        for(int i=0;i<8;i++)await tester.pump();
        if(!recent){
          final artwork=find.byKey(const ValueKey('transfer-artwork'));
          expect(artwork,findsOneWidget);
          final provider=tester.widget<Image>(artwork).image;
          await tester.runAsync(()=>precacheImage(provider,tester.element(artwork)));
          await tester.pump();await tester.pump();
        }
        expect(transform,findsOneWidget);
        double scale()=>tester.widget<Transform>(transform).transform.storage[0];
        double alpha()=>tester.widget<Opacity>(opacity).opacity;
        final first=scale();
        if(mode=='Full'&&!reduced){
          expect(first,inInclusiveRange(.85,.96));
          expect(alpha(),lessThan(1));
          await tester.pump(const Duration(milliseconds:65));
          expect(scale(),greaterThan(first));
          expect(scale(),lessThan(1));
          final beforeStall=scale();
          await tester.pump(const Duration(milliseconds:450));
          expect(scale(),greaterThan(beforeStall));
          expect(scale(),lessThan(1),reason:'A single slow frame must not skip the entrance.');
        }else{
          expect(first,1);expect(alpha(),1);
        }
        await tester.pumpAndSettle();
        expect(scale(),1);expect(alpha(),1);
        await tester.pump(const Duration(milliseconds:350));
        expect(scale(),1,reason:'Preview or native settings updates must not replay the entrance.');
        final reads=f.calls.where((c)=>c.method==(recent?'openProject':'saved'));
        expect(reads.length,1);
        expect(tester.takeException(),isNull);
      });
    }
  }
}
