// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (width,code,columns) in [(1200.0,'en',4),(1000.0,'ar',3)]){
    testWidgets('Android wide Home retains artwork at enlarged text ($width/$code)',(tester)async{
      f.size(tester,Size(width,1280),scale:2);
      f.mock(count:20,code:code,animationMode:'Off');
      app.main();await tester.pumpAndSettle();
      final dashboard=find.byKey(const ValueKey('home-dashboard'));
      final layout=find.byKey(const ValueKey('home-landscape-layout'));
      final choose=find.byKey(const ValueKey('home-choose-photo'));
      final collage=find.byKey(const ValueKey('home-create-collage'));
      final gallery=find.byKey(const ValueKey('home-project-gallery'));
      final range=find.byKey(const ValueKey('home-recent-range'));
      final next=find.byKey(const ValueKey('home-recent-next'));
      final vertical=find.descendant(of:dashboard,matching:find.byType(Scrollable)).first;
      Future<void> reveal(Finder finder)async{
        if(finder.hitTestable().evaluate().isEmpty){
          await tester.scrollUntilVisible(finder,130,scrollable:vertical);
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(finder);await tester.pumpAndSettle();
        expect(finder.hitTestable(),findsOneWidget);
      }
      expect(layout,findsOneWidget);
      expect(Directionality.of(tester.element(choose)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
      final creation=tester.getRect(choose),collageRect=tester.getRect(collage),art=tester.getRect(gallery);
      expect(creation.width,closeTo(336,1));
      expect(creation.height,greaterThanOrEqualTo(48));
      expect(collageRect.height,greaterThanOrEqualTo(48));
      expect(collageRect.top,greaterThanOrEqualTo(creation.bottom));
      expect(art.width,greaterThanOrEqualTo(600));
      if(code=='ar')expect(art.right,lessThan(creation.left));
      else expect(creation.right,lessThan(art.left));
      expect(tester.widget<Text>(range).data,'1–$columns / 20');
      final first=find.byKey(const ValueKey('home-open-project-a'));
      final last=find.byKey(ValueKey('home-open-project-p${columns-1}'));
      final firstBounds=tester.getRect(first),lastBounds=tester.getRect(last);
      if(code=='ar'){
        expect(firstBounds.right,closeTo(art.right,1));
        expect(lastBounds.left,closeTo(art.left,1));
      }else{
        expect(firstBounds.left,closeTo(art.left,1));
        expect(lastBounds.right,closeTo(art.right,1));
      }
      expect(firstBounds.width,greaterThanOrEqualTo(180));
      expect(tester.takeException(),isNull);

      f.calls.clear();
      await reveal(next);await tester.tap(next);await tester.pumpAndSettle();
      final anchor=find.byKey(ValueKey('home-open-project-p$columns'));
      expect(tester.widget<Text>(range).data,'${columns+1}–${columns*2} / 20');
      // Preserve the active artwork identity while moving to fallback
      // layouts; the larger rail is only used when the full shelf fits.
      for(final fallback in [const Size(800,1024),const Size(393,851)]){
        tester.view.physicalSize=fallback;
        await tester.pumpAndSettle();
        expect(layout,findsNothing);
        await reveal(gallery);
        expect(tester.widget<Text>(range).data!.startsWith('${columns+1}–'),isTrue);
        expect(anchor.hitTestable(),findsOneWidget);
        final bounds=tester.getRect(gallery);
        expect(bounds.width,lessThanOrEqualTo(fallback.width));
        final recent=find.byKey(const ValueKey('home-recent'));
        await reveal(recent);
        expect(tester.widget<Semantics>(recent).properties.selected,isTrue);
        expect(tester.takeException(),isNull);
      }
      expect(f.calls.where((c)=>const ['openProject','pick','draft','render','saveProject','projectTags','removeProject'].contains(c.method)),isEmpty);
    });
  }
}
