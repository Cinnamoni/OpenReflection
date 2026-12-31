// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (viewport,scale,code,desktop) in [
    (const Size(393,851),1.0,'en',false),
    (const Size(320,780),2.0,'ar',false),
    (const Size(393,851),1.0,'ar',true),
    (const Size(1440,960),2.0,'en',true),
  ])testWidgets('Home project context names identify their artwork ($code/$scale/$desktop)',(tester)async{
    if(desktop){
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    }
    final semantics=tester.ensureSemantics();
    try{
      final names=code=='ar'?['دراسة عباد الشمس','كيمونو باستيل']:['Sunflower study','Pastel kimono'];
      f.size(tester,viewport,scale:scale);
      f.mock(code:code,animationMode:'Off',customTags:{
        'a':{'name':names[0]},'b':{'name':names[1]},
      });
      app.main();await tester.pumpAndSettle();
      final dashboard=find.byKey(const ValueKey('home-dashboard'));
      final vertical=find.descendant(of:dashboard,matching:find.byType(Scrollable)).first;
      final generic=app.tr('Project options');
      for(final (id,name) in [('a',names[0]),('b',names[1])]){
        final menu=find.byKey(ValueKey('home-project-actions-$id'));
        if(menu.hitTestable().evaluate().isEmpty){
          await tester.scrollUntilVisible(menu,130,scrollable:vertical);
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(menu);await tester.pumpAndSettle();
        expect(menu.hitTestable(),findsOneWidget);
        final expected='$generic: $name';
        final button=find.descendant(of:menu,matching:find.byType(PopupMenuButton<String>));
        expect(tester.widget<PopupMenuButton<String>>(button).tooltip,expected);
        final tooltip=find.descendant(of:menu,matching:find.byTooltip(expected));
        expect(tooltip,findsOneWidget);
        final data=tester.getSemantics(tooltip).getSemanticsData();
        expect(data.tooltip,expected);
        expect(data.hasAction(SemanticsAction.tap),isTrue);
        expect(tester.getSize(menu).width,greaterThanOrEqualTo(48));
        expect(tester.getSize(menu).height,greaterThanOrEqualTo(48));
      }
      // Select the second independently named artwork's menu. The title is
      // user data, not a translated string; only the action label is localised.
      final menu=find.byKey(const ValueKey('home-project-actions-b'));
      f.calls.clear();
      await tester.tap(menu);await tester.pumpAndSettle();
      expect(find.text(names[1]),findsOneWidget);
      expect(find.text(names[0]),findsNothing);
      expect(find.text(app.tr('Rename')),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(find.text(app.tr('Rename')),findsNothing);
      expect(menu.hitTestable(),findsOneWidget);
      expect(f.calls.where((c)=>const ['openProject','pick','render','draft','saveProject','projectTags','removeProject','duplicateProject'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }finally{
      semantics.dispose();
      if(desktop)debugDefaultTargetPlatformOverride=null;
    }
  });
}
