// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  test('Desktop thumbnail sizes are responsive, accessible and bounded',(){
    final sizes=app.DesktopLibraryThumbnailSize.values;
    for(final size in sizes){
      expect(size.columns(80,1),1);
      expect(size.columns(20000,1),lessThanOrEqualTo(size.limit));
      expect(size.columns(1280,2),lessThan(size.columns(1280,1)));
    }
    for(final width in [960.0,1280.0,1920.0,3840.0]){
      expect(sizes[0].columns(width,1),greaterThan(sizes[1].columns(width,1)));
      expect(sizes[1].columns(width,1),greaterThan(sizes[2].columns(width,1)));
    }
  });

  for(final desktop in [true,false]){
    testWidgets('Library grid size controls are desktop-only and preserve browse state ($desktop)',(tester)async{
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
              'hash':'sent-$i','size':100},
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
      final menu=find.byKey(const ValueKey('windows-library-thumbnail-size'));
      if(!desktop){
        expect(menu,findsNothing);
        expect(geometry().crossAxisCount,4);
      }else{
        expect(menu,findsOneWidget);
        final standard=geometry().crossAxisCount;
        // Density is measured against the artwork pane, excluding the navigation rail.
        expect(standard,app.DesktopLibraryThumbnailSize.standard.columns(tester.getSize(grid).width-24,1));
        final oldStride=stride();
        controller().jumpTo(2.25*oldStride);await tester.pumpAndSettle();
        final anchor=2*standard;
        calls.clear();
        Future<void> choose(String label)async{
          await tester.tap(menu);await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(CheckedPopupMenuItem<app.DesktopLibraryThumbnailSize>,label));await tester.pumpAndSettle();
        }
        await choose('Compact thumbnails');
        final compact=geometry().crossAxisCount;
        expect(compact,greaterThan(standard));
        expect(controller().offset,closeTo((anchor~/compact+.25)*stride(),1));
        final index=(controller().offset/stride()).floor()*compact+compact;
        final card=find.byKey(ValueKey('record-sent/s${79-index}'));
        expect(card,findsOneWidget);
        await tester.longPress(card);await tester.pumpAndSettle();
        expect(find.text('1 selected'),findsOneWidget);
        await choose('Large thumbnails');
        expect(geometry().crossAxisCount,lessThan(standard));
        expect(find.text('1 selected'),findsOneWidget);
        expect(calls.where((c)=>['render','draft','saveProject','libraryBrowse','libraryEdit','libraryPin'].contains(c)),isEmpty);
        await tester.tap(find.byTooltip('Clear selection'));await tester.pumpAndSettle();
        final large=geometry().crossAxisCount;
        // A different collection retains its own default sizing.
        await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
        final favourites=find.byWidgetPredicate((w)=>w is GridView&&w.key==const ValueKey(1));
        expect((tester.widget<GridView>(favourites).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount,standard);
        await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
        expect(geometry().crossAxisCount,large);
        // The current session remembers the choice when Library is reopened.
        await tester.pageBack();await tester.pumpAndSettle();
        await openLibrary();
        expect(geometry().crossAxisCount,large);
        controller().jumpTo(2.25*stride());await tester.pumpAndSettle();
        final resizeAnchor=2*large;
        tester.view.physicalSize=const Size(390,844);
        await tester.pumpAndSettle();
        expect(menu,findsNothing);
        expect(geometry().crossAxisCount,4);
        expect(controller().offset,closeTo((resizeAnchor~/4+.25)*stride(),1));
        tester.view.physicalSize=const Size(1280,800);
        await tester.pumpAndSettle();
        expect(geometry().crossAxisCount,large);
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }
}
