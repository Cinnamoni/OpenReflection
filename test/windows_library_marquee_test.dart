// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  test('Marquee clips to viewport, uses scroll offset and respects RTL and visible IDs',(){
    const ids=['a','b','c','d','e','f','g','h','i'];
    const g=app.DesktopLibraryMarqueeGeometry(viewport:Size(330,210),offset:110,
      padding:10,gap:10,tileWidth:100,tileHeight:100,columns:3);
    expect(g.hits(const Rect.fromLTWH(0,0,219,99),ids),['d','e']);
    expect(g.hits(const Rect.fromLTWH(-50,-100,60,400),ids),isEmpty);
    expect(g.hits(const Rect.fromLTWH(0,0,330,1000),ids),['d','e','f','g','h','i']);
    const rtl=app.DesktopLibraryMarqueeGeometry(viewport:Size(330,210),offset:110,
      padding:10,gap:10,tileWidth:100,tileHeight:100,columns:3,rtl:true);
    expect(rtl.hits(const Rect.fromLTWH(0,0,112,99),ids),['f']);
    const list=app.DesktopLibraryMarqueeGeometry(viewport:Size(330,210),offset:0,
      padding:10,gap:10,tileWidth:310,tileHeight:80,columns:1);
    expect(list.hits(const Rect.fromLTWH(1,5,200,160),ids),['a','b']);
  });

  testWidgets('Windows grid and list marquee select stable visible records, add and cancel without actions',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,const Size(1280,800));
    final calls=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[
          for(var i=0;i<24;i++){'kind':'sent','id':'s$i','date':1700000000000+i,
            'hash':'sent-$i','size':100},
        ]});
        case 'thumb':return f.png;
        case 'libraryBrowse':return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-home-library')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    final marquee=find.byKey(const ValueKey('windows-library-marquee'));
    final rectangle=find.byKey(const ValueKey('windows-library-marquee-rectangle'));
    Finder record(int id)=>find.byKey(ValueKey('record-sent/s$id'));
    bool selected(int id)=>find.descendant(of:record(id),matching:
      find.byWidgetPredicate((w)=>w is Semantics&&w.properties.selected==true)).evaluate().isNotEmpty;
    final second=tester.getRect(record(22));
    final start=tester.getTopLeft(marquee)+const Offset(3,3);
    final g=await tester.startGesture(start,kind:PointerDeviceKind.mouse,buttons:kPrimaryMouseButton);
    await g.moveTo(second.bottomRight-const Offset(5,5));await tester.pump();
    expect(rectangle,findsOneWidget);expect(find.text('2 selected'),findsNothing);
    await g.up();await tester.pumpAndSettle();
    expect(rectangle,findsNothing);expect(find.text('2 selected'),findsOneWidget);
    expect(selected(23),true);expect(selected(22),true);expect(selected(21),false);
    // Ctrl adds another tile from the actual gap before it.
    final third=tester.getRect(record(21));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    final add=await tester.startGesture(Offset(third.left-3,third.top-3),
      kind:PointerDeviceKind.mouse,buttons:kPrimaryMouseButton);
    await add.moveTo(third.center);await tester.pump();
    await add.up();await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);await tester.pumpAndSettle();
    expect(find.text('3 selected'),findsOneWidget);expect(selected(21),true);
    // Escape during a new drag must not clear the existing selection or
    // allow a late pointer-up to apply the interrupted rectangle.
    final cancel=await tester.startGesture(tester.getTopLeft(marquee)+const Offset(3,3),
      kind:PointerDeviceKind.mouse,buttons:kPrimaryMouseButton);
    await cancel.moveTo(tester.getCenter(record(23)));await tester.pump();
    expect(rectangle,findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
    await cancel.up();await tester.pumpAndSettle();
    expect(rectangle,findsNothing);expect(find.text('3 selected'),findsOneWidget);
    await tester.tap(find.byTooltip('Clear selection'));await tester.pumpAndSettle();

    final view=find.byKey(const ValueKey('windows-library-view'));
    await tester.tap(view);await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<app.DesktopLibraryView>,'List view'));await tester.pumpAndSettle();
    final listDrag=await tester.startGesture(tester.getTopLeft(marquee)+const Offset(3,3),
      kind:PointerDeviceKind.mouse,buttons:kPrimaryMouseButton);
    await listDrag.moveTo(tester.getCenter(record(22)));await tester.pump();
    expect(rectangle,findsOneWidget);await listDrag.up();await tester.pumpAndSettle();
    expect(find.text('2 selected'),findsOneWidget);expect(selected(23),true);expect(selected(22),true);
    expect(calls.where((c)=>['render','draft','saveProject','libraryEdit','libraryDelete','libraryPin','openProject'].contains(c)),isEmpty);
    await tester.tap(find.byTooltip('Clear selection'));await tester.pumpAndSettle();
    tester.view.physicalSize=const Size(390,844);await tester.pumpAndSettle();
    final narrowDrag=await tester.startGesture(tester.getTopLeft(marquee)+const Offset(3,3),
      kind:PointerDeviceKind.mouse,buttons:kPrimaryMouseButton);
    await narrowDrag.moveTo(tester.getCenter(record(23)));await tester.pump();
    expect(rectangle,findsNothing);await narrowDrag.up();await tester.pumpAndSettle();
    expect(find.textContaining(' selected'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
