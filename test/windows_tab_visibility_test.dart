// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final direction in TextDirection.values){
    testWidgets('Windows active tab follows switches and resize in $direction',(tester)async{
      final ids=List.generate(24,(i)=>'project-$i');
      var active=ids.first,width=740.0;
      var switches=0;
      late StateSetter update;
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:Directionality(
        textDirection:direction,child:StatefulBuilder(builder:(ctx,set){
          update=set;
          return SizedBox(width:width,height:40,child:app.DesktopProjectTabs(
            ids:ids,active:active,title:(id)=>'A long project name for $id',
            closeLabel:'Close tab',close:(_)=>fail('Unexpected close'),
            select:(id)=>set((){active=id;switches++;})));
        })))));
      await tester.pumpAndSettle();
      void visible(){
        final bounds=tester.getRect(find.byType(app.DesktopProjectTabs));
        for(final key in ['windows-edit-tab-$active','windows-close-tab-$active']){
          final rect=tester.getRect(find.byKey(ValueKey(key)));
          expect(rect.left,greaterThanOrEqualTo(bounds.left-.01));
          expect(rect.right,lessThanOrEqualTo(bounds.right+.01));
        }
      }
      visible();
      update(()=>active=ids.last);
      await tester.pumpAndSettle();visible();
      update(()=>width=385);
      await tester.pumpAndSettle();visible();
      expect(switches,0);
      await tester.tap(find.byKey(const ValueKey('windows-tab-list')));
      await tester.pumpAndSettle();
      final item=find.byKey(ValueKey('windows-tab-menu-${ids[19]}'));
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);await tester.pumpAndSettle();
      expect(active,ids[19]);expect(switches,1);visible();
      update(()=>active=ids.first);
      await tester.pumpAndSettle();visible();
      expect(tester.takeException(),isNull);
    });
  }
}
