// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  test('Desktop rows have a bounded fixed extent and adapt to large text',(){
    final list=app.DesktopLibraryView.list;
    final details=app.DesktopLibraryView.details;
    expect(list.rowHeight(1),80);
    expect(details.rowHeight(1),96);
    expect(details.rowHeight(2),greaterThan(list.rowHeight(2)));
    expect(details.rowHeight(2),greaterThan(details.rowHeight(1)));
  });

  for(final desktop in [true,false]){
    testWidgets('Library desktop views preserve records and browse actions ($desktop)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      f.size(tester,desktop?const Size(1280,800):const Size(390,844));
      final calls=<String>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'projects':case 'list':return [];
          case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[
            for(var i=0;i<80;i++){'kind':'sent','id':'s$i','date':1700000000000+i,
              'hash':'sent-$i','size':1048576,'album':'Field studies'},
            for(var i=0;i<4;i++){'kind':'favorite','id':'f$i','date':1700000000000+i,
              'hash':'favorite-$i','size':100},
          ]});
          case 'thumb':return f.png;
          case 'libraryBrowse':return true;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      Future<void> openLibrary()async{
        final entry=desktop?find.byKey(const ValueKey('windows-home-library')):find.byTooltip('Manage library');
        await tester.tap(entry);await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
      }
      await openLibrary();
      final grid=find.byWidgetPredicate((w)=>w is GridView&&w.key==const ValueKey(2));
      SliverGridDelegateWithFixedCrossAxisCount geometry()=>tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      ScrollController controller()=>tester.widget<GridView>(grid).controller!;
      double stride()=>geometry().mainAxisExtent!+geometry().mainAxisSpacing;
      final menu=find.byKey(const ValueKey('windows-library-view'));
      final sizeMenu=find.byKey(const ValueKey('windows-library-thumbnail-size'));
      if(!desktop){
        expect(menu,findsNothing);
        expect(geometry().crossAxisCount,4);
      }else{
        expect(menu,findsOneWidget);
        final standard=geometry().crossAxisCount;
        expect(geometry().mainAxisSpacing,geometry().crossAxisSpacing);
        // Density is measured against the artwork pane, excluding the navigation rail.
        expect(standard,app.DesktopLibraryThumbnailSize.standard.columns(tester.getSize(grid).width-24,1));
        await tester.tap(sizeMenu);await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(CheckedPopupMenuItem<app.DesktopLibraryThumbnailSize>,'Compact thumbnails'));await tester.pumpAndSettle();
        final compact=geometry().crossAxisCount;
        expect(compact,greaterThan(standard));
        controller().jumpTo(2.25*stride());await tester.pumpAndSettle();
        final anchor=2*compact;
        calls.clear();
        Future<void> choose(String label)async{
          await tester.tap(menu);await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(CheckedPopupMenuItem<app.DesktopLibraryView>,label));await tester.pumpAndSettle();
        }
        await choose('List view');
        expect(geometry().crossAxisCount,1);
        expect(geometry().mainAxisExtent,80);
        expect(sizeMenu,findsNothing);
        expect(controller().offset,closeTo((anchor+.25)*stride(),1));
        expect(find.textContaining('Album: Field studies'),findsNothing);
        final row=find.byKey(ValueKey('record-sent/s${79-anchor-1}'));
        expect(row,findsOneWidget);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.tap(row);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(find.text('1 selected'),findsOneWidget);
        await choose('Detailed');
        expect(geometry().crossAxisCount,1);
        expect(geometry().mainAxisExtent,96);
        expect(find.text('1 selected'),findsOneWidget);
        expect(find.textContaining('Size: 1.0 MB'),findsWidgets);
        expect(find.textContaining('Album: Field studies'),findsWidgets);
        await tester.tap(find.byTooltip('Clear selection'));await tester.pumpAndSettle();
        // The existing record action sheet, not a separate details workflow.
        await tester.tap(row);await tester.pumpAndSettle();
        expect(find.text('Export PNG'),findsOneWidget);
        await tester.pageBack();await tester.pumpAndSettle();
        expect(calls.where((c)=>['render','draft','saveProject','libraryBrowse','libraryEdit','libraryPin'].contains(c)),isEmpty);
        // View choice is independent of the grid density and the collection.
        await choose('Grid view');
        expect(geometry().crossAxisCount,compact);
        expect(sizeMenu,findsOneWidget);
        await choose('Detailed');
        await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
        final favourites=find.byWidgetPredicate((w)=>w is GridView&&w.key==const ValueKey(1));
        expect((tester.widget<GridView>(favourites).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount,standard);
        await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
        expect(geometry().crossAxisCount,1);
        await tester.pageBack();await tester.pumpAndSettle();
        await openLibrary();
        expect(geometry().crossAxisCount,1);
        // Large text rows grow, narrow windows temporarily retain mobile layout.
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(geometry().mainAxisExtent,greaterThan(96));
        tester.platformDispatcher.textScaleFactorTestValue=1;
        tester.view.physicalSize=const Size(390,844);
        await tester.pumpAndSettle();
        expect(menu,findsNothing);
        expect(geometry().crossAxisCount,4);
        tester.view.physicalSize=const Size(1280,800);
        await tester.pumpAndSettle();
        expect(geometry().crossAxisCount,1);
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }
}
