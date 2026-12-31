// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (width,scale,code,desktop) in [
    (393.0,1.0,'en',false),
    (393.0,1.0,'ar',false),
    (320.0,2.0,'ar',false),
    (393.0,1.0,'ar',true),
  ])testWidgets('Recent context action follows Android trailing edge ($width/$scale/$code/$desktop)',(tester)async{
    if(desktop){
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    }
    try{
      f.size(tester,Size(width,851),scale:scale);
      f.mock(code:code,animationMode:'Off');
      app.main();await tester.pumpAndSettle();
      final dashboard=find.byKey(const ValueKey('home-dashboard'));
      final art=find.byKey(const ValueKey('home-open-project-a'));
      final menu=find.byKey(const ValueKey('home-project-actions-a'));
      final vertical=find.descendant(of:dashboard,matching:find.byType(Scrollable)).first;
      if(menu.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(menu,130,scrollable:vertical);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(menu);await tester.pumpAndSettle();
      expect(menu.hitTestable(),findsOneWidget);
      expect(Directionality.of(tester.element(art)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
      final bounds=tester.getRect(art),action=tester.getRect(menu);
      expect(action.width,greaterThanOrEqualTo(48));
      expect(action.height,greaterThanOrEqualTo(48));
      expect(action.bottom,closeTo(bounds.bottom,1));
      if(!desktop&&code=='ar'){
        expect(action.left,closeTo(bounds.left,1));
      }else{
        expect(action.right,closeTo(bounds.right,1));
      }
      f.calls.clear();
      await tester.tap(menu);await tester.pumpAndSettle();
      expect(find.text(app.tr('Rename')),findsOneWidget);
      expect(find.text(app.tr('Duplicate')),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(find.text(app.tr('Rename')),findsNothing);
      expect(menu.hitTestable(),findsOneWidget);
      expect(f.calls.where((c)=>const ['openProject','pick','render','draft','saveProject','projectTags','removeProject','duplicateProject'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }finally{
      if(desktop)debugDefaultTargetPlatformOverride=null;
    }
  });
}
