// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (viewport,scale,code,stars) in [
    (const Size(393,851),1.0,'en',true),
    (const Size(360,780),1.25,'en',false),
    (const Size(320,780),2.0,'ar',true),
  ]){
    testWidgets('Home saved photo selection is independently reachable ($viewport, $code, $stars)',(tester)async{
      f.size(tester,viewport,scale:scale);
      final kind=stars?'favorite':'sent';
      final names=stars?['a.e13','b.e13']:['c.e13','d.e13'];
      final target=names[1];
      f.mock(code:code,libraryIndex:jsonEncode({'tags':{},'trash':[],'photos':[
        for(final name in names){'kind':kind,'id':name,'date':1700000000000,'hash':name,'size':100}
      ]}));
      app.main();await tester.pumpAndSettle();
      // At 200% text the creation actions can push the lazily built
      // collection row below the initial viewport. Reach it as a user would.
      final scroll=find.descendant(of:find.byKey(const ValueKey('home-dashboard')),
        matching:find.byType(Scrollable)).first;
      Future<void> reveal(Finder target)async{
        if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,120,scrollable:scroll);
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
      }
      final tab=find.byKey(ValueKey(stars?'home-favourites':'home-sent'));
      await reveal(tab);await tester.tap(tab);await tester.pumpAndSettle();
      final photo=find.byKey(ValueKey('home-saved-photo-$target'));
      final select=find.byKey(ValueKey('home-select-saved-$target'));
      await reveal(select);
      final bounds=tester.getRect(select),art=tester.getRect(photo);
      expect(bounds.size,const Size(48,48));
      expect(bounds.top,closeTo(art.top,1));
      if(code=='ar'){expect(bounds.left,closeTo(art.left,1));}
      else{expect(bounds.right,closeTo(art.right,1));}
      expect(tester.widget<IconButton>(select).tooltip,'${app.tr('Select')}: ${app.tr('Saved photo')} 2');
      await tester.tapAt(Offset(bounds.center.dx,bounds.bottom-4));await tester.pumpAndSettle();
      final selected=find.byKey(ValueKey('record-$kind/$target'));
      expect(selected,findsOneWidget);
      expect(find.descendant(of:selected,matching:find.byWidgetPredicate((w)=>w is Semantics&&w.properties.selected==true)),findsOneWidget);
      final other=find.byKey(ValueKey('record-$kind/${names.first}'));
      expect(find.descendant(of:other,matching:find.byWidgetPredicate((w)=>w is Semantics&&w.properties.selected==true)),findsNothing);
      expect(f.calls.where((c)=>['saved','render','saveProject','projectTags','remove','removeProject'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }
}
