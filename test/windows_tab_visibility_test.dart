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
  for(final brightness in Brightness.values){
    testWidgets('Selected desktop tabs remain legible and motion-safe in ${brightness.name}',(tester)async{
      var active='one',reduced=false,editing=false;
      var ids=['one','two','three'];
      late StateSetter update;
      await tester.pumpWidget(MaterialApp(theme:ThemeData(brightness:brightness),
        home:Scaffold(body:StatefulBuilder(builder:(ctx,set){
          update=set;
          return MediaQuery(data:MediaQuery.of(ctx).copyWith(disableAnimations:reduced),
            child:SizedBox(width:700,height:40,child:app.DesktopProjectTabs(
              ids:ids,active:active,title:(id)=>id,
              closeLabel:'Close tab',close:(id)=>set(()=>ids=ids.where((item)=>item!=id).toList()),
              select:(id)=>set(()=>active=id),continuousEdit:editing)));
        }))));
      final first=find.byKey(const ValueKey('windows-edit-tab-one'));
      final second=find.byKey(const ValueKey('windows-edit-tab-two'));
      final secondElement=tester.element(second),secondBounds=tester.getRect(second);
      int alpha(String id)=>tester.widget<ColoredBox>(
        find.byKey(ValueKey('windows-tab-indicator-$id'))).color.alpha;
      expect(alpha('one'),255);expect(alpha('two'),0);
      final button=tester.widget<TextButton>(first),colors=Theme.of(tester.element(first)).colorScheme;
      expect(button.onPressed,isNull);
      expect(button.style!.foregroundColor!.resolve({WidgetState.disabled}),colors.onSurface);
      await tester.tap(second);await tester.pump();await tester.pump(const Duration(milliseconds:35));
      expect(alpha('two'),inExclusiveRange(0,255));
      expect(alpha('one'),inExclusiveRange(0,255));
      expect(tester.getRect(second),secondBounds);
      expect(tester.element(second),same(secondElement));
      update(()=>reduced=true);await tester.pump();
      expect(alpha('one'),0);expect(alpha('two'),255);
      expect(tester.widget<Semantics>(find.byKey(const ValueKey('two'))).properties.selected,true);
      await tester.pump(const Duration(milliseconds:200));
      expect(alpha('two'),255);
      update((){reduced=false;editing=true;active='three';});await tester.pump();
      expect(alpha('two'),0);expect(alpha('three'),255);
      update((){editing=false;active='two';});await tester.pumpAndSettle();
      expect(alpha('two'),255);
      await tester.tap(find.byKey(const ValueKey('windows-close-tab-one')));await tester.pumpAndSettle();
      expect(first,findsNothing);expect(tester.element(second),same(secondElement));
      expect(alpha('two'),255);
    });
  }
  testWidgets('A remounted editor shows its selected tab immediately and settles', (tester)async{
    var active='one',reduced=false;
    late StateSetter update;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(ctx,set){
      update=set;
      return MediaQuery(data:MediaQuery.of(ctx).copyWith(disableAnimations:reduced),
        child:SizedBox(width:700,height:40,child:app.DesktopProjectTabs(
          key:ValueKey(active),ids:const ['one','two'],active:active,title:(id)=>id,
          select:(id)=>set(()=>active=id),close:null,closeLabel:'Close tab',
          revealSelectionOnMount:true)));
    }))));
    int alpha(String id)=>tester.widget<ColoredBox>(
      find.byKey(ValueKey('windows-tab-indicator-$id'))).color.alpha;
    await tester.pumpAndSettle();expect(alpha('one'),255);
    await tester.tap(find.byKey(const ValueKey('windows-edit-tab-two')));
    await tester.pump();
    final initial=alpha('two');
    expect(initial,inExclusiveRange(0,255));
    expect(alpha('one'),0);
    await tester.pump(const Duration(milliseconds:35));
    expect(alpha('two'),greaterThan(initial));
    update(()=>reduced=true);await tester.pump();
    expect(alpha('two'),255);
    await tester.tap(find.byKey(const ValueKey('windows-edit-tab-one')));await tester.pump();
    expect(alpha('one'),255);expect(alpha('two'),0);
  });
}
