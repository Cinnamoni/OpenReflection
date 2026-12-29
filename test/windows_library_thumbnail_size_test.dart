// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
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
  for(final (mode,reduced,moves,project) in [
    ('Full',false,true,false),('Off',false,false,false),('Full',true,false,false),('Minimal',false,false,false),
    ('Full',false,true,true)
  ])testWidgets('Windows thumbnail reflow is continuous and respects $mode reduced=$reduced project=$project',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    f.size(tester,const Size(1280,800));
    final thumbReads=<String,int>{},actions=<String>[];
    final prefix=project?'p':'s',kind=project?'project':'sent',collection=project?0:2;
    final artwork=[
      base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAQAAAAGCAIAAABrW6giAAAAEElEQVR4nGPYaW4IRwyUcgAt8hsZ1/E27QAAAABJRU5ErkJggg=='),
      base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAQAAAAGCAIAAABrW6giAAAAEElEQVR4nGPwqV4FRwyUcgA88SKZumM28AAAAABJRU5ErkJggg=='),
      base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAQAAAAGCAIAAABrW6giAAAAEUlEQVR4nGPYPd8Njhgo5QAA/JEnAYYf8CcAAAAASUVORK5CYII='),
      base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAQAAAAGCAIAAABrW6giAAAAEElEQVR4nGOwa02HIwZKOQA+QhvxQEU45wAAAABJRU5ErkJggg=='),
      base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAQAAAAGCAIAAABrW6giAAAAEUlEQVR4nGPYUDwHjhgo5QAAZOAp6Q/xT3MAAAAASUVORK5CYII='),
    ];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      actions.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':mode};
        case 'projects':return project?[for(int i=39;i>=0;i--)['p$i',1700000000000+i,null,100,1700000000000+i]]:[];
        case 'list':return [];
        case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[
          for(var i=0;i<40;i++){'kind':'sent','id':'s$i','date':1700000000000+i,
            'hash':'sent-$i','size':100},
        ]});
        case 'thumb':case 'projectThumb':
          final id=call.method=='projectThumb'?call.arguments as String:(call.arguments as Map)['name'] as String;
          thumbReads[id]=(thumbReads[id]??0)+1;return artwork[int.parse(id.substring(1))%artwork.length];
        case 'libraryBrowse':return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-home-library')));await tester.pumpAndSettle();
    if(!project){await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();}
    final grid=find.byWidgetPredicate((w)=>w is GridView&&w.key==ValueKey(collection));
    final menu=find.byKey(const ValueKey('windows-library-thumbnail-size'));
    final first=find.byKey(ValueKey('record-$kind/${prefix}39'));
    final second=find.byKey(ValueKey('record-$kind/${prefix}38'));
    final moveFirst=find.byKey(const ValueKey('windows-thumbnail-reflow-0'));
    final moveSecond=find.byKey(const ValueKey('windows-thumbnail-reflow-1'));
    // Wait for actual thumbnail decoding rather than measuring the
    // placeholder grid. The motion must retain already painted artwork.
    final initialImages=find.descendant(of:grid,matching:find.byType(Image));
    for(int i=0;i<10&&initialImages.evaluate().isEmpty;i++)await tester.pump();
    expect(initialImages,findsWidgets);
    for(final element in initialImages.evaluate().toList()){
      await tester.runAsync(()=>precacheImage((element.widget as Image).image,element));
    }
    await tester.pumpAndSettle();
    final before=tester.getRect(first),beforeSecond=tester.getRect(second);
    final beforeReads=thumbReads['${prefix}39'];expect(beforeReads,1);
    final materialBefore=tester.element(first);
    double scale(Finder f)=>tester.widget<Transform>(f).transform.storage[0];
    int columns()=> (tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount;
    double targetWidth()=> (tester.getSize(grid).width-24-8*(columns()-1))/columns();
    Future<void> choose(String label)async{
      await tester.tap(menu);await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckedPopupMenuItem<app.DesktopLibraryThumbnailSize>,label));
      await tester.pump();await tester.pump();
    }
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_THUMBNAIL_CAPTURE'];
      if(dir==null||!moves||project)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&const Size(1280,800));
        try{await File('$dir/$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    await capture('standard');
    await choose('Compact thumbnails');
    final compact=targetWidth();
    expect(find.descendant(of:first,matching:find.byIcon(Icons.hourglass_empty_rounded)),findsNothing,
      reason:'Previously painted artwork must remain visible while resizing its decode');
    expect(compact,lessThan(before.width));
    if(moves){
      expect(tester.getRect(first).width,closeTo(before.width,1),reason:'Cached card must start at its old size, not snap to target');
      expect(scale(moveFirst),greaterThan(1));
      expect(tester.getRect(second).left,closeTo(beforeSecond.left,1));
      await tester.pump(const Duration(milliseconds:60));
      expect(tester.getRect(first).width,inExclusiveRange(compact,before.width));
      expect(tester.getRect(second).left,lessThan(beforeSecond.left));
      await capture('moving');
    }else{
      expect(scale(moveFirst),1);
      expect(tester.getRect(first).width,closeTo(compact,1));
    }
    await tester.pumpAndSettle();
    expect(tester.getRect(first).width,closeTo(compact,1));
    await capture('compact');
    expect(scale(moveSecond),1);
    expect(tester.element(first),same(materialBefore),reason:'Do not replace mounted artwork on size changes');
    expect(thumbReads['${prefix}39'],beforeReads);
    await tester.longPress(first);await tester.pumpAndSettle();
    expect(find.text('1 selected'),findsOneWidget);
    await choose('Large thumbnails');
    final large=targetWidth();
    expect(large,greaterThan(compact));
    if(moves){
      expect(scale(moveFirst),lessThan(1));
      expect(tester.getRect(first).width,closeTo(compact,1));
      await tester.pump(const Duration(milliseconds:45));
      expect(tester.getRect(first).width,inExclusiveRange(compact,large));
      // An intervening pointer owns scrolling immediately but must not
      // accidentally select a record using moving paint geometry.
      final gesture=await tester.startGesture(tester.getRect(first).center);
      await tester.pump();
      await gesture.up();await tester.pumpAndSettle();
      expect(find.text('1 selected'),findsOneWidget);
    }else expect(scale(moveFirst),1);
    await tester.pumpAndSettle();
    expect(scale(moveFirst),1);
    expect(tester.getRect(first).width,closeTo(large,1));
    expect(find.text('1 selected'),findsOneWidget);
    expect(tester.element(first),same(materialBefore));
    expect(thumbReads['${prefix}39'],beforeReads);
    if(moves){
      await tester.tap(find.byTooltip('Clear selection'));await tester.pumpAndSettle();
      final oldColumns=columns(),controller=tester.widget<GridView>(grid).controller!;
      double stride()=> (tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount).mainAxisExtent!+8;
      controller.jumpTo(2.25*stride());await tester.pumpAndSettle();
      final anchor=2*oldColumns,record=find.byKey(ValueKey('record-$kind/$prefix${39-anchor}'));
      final oldRect=tester.getRect(record);
      await choose('Compact thumbnails');
      // The row anchor jumps to its new logical position, but the matched
      // card still begins its visible motion at the original location.
      expect(tester.getRect(record).top,closeTo(oldRect.top,1));
      expect(tester.getRect(record).left,closeTo(oldRect.left,1));
      await tester.pump(const Duration(milliseconds:50));
      await tester.pumpAndSettle();
      expect(controller.offset,closeTo((anchor~/columns()+.25)*stride(),1));
      expect(record,findsOneWidget);
      // Choose another density, then change the window during its reflow.
      await choose('Large thumbnails');await tester.pump(const Duration(milliseconds:30));
      tester.view.physicalSize=const Size(900,680);await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('windows-library-thumbnail-size')),findsOneWidget);
      expect(tester.widgetList<Transform>(find.byWidgetPredicate((w)=>w is Transform&&
        w.key.toString().contains('windows-thumbnail-reflow-'))).every((w)=>w.transform.isIdentity()),isTrue);
    }
    expect(actions.where((method)=>['render','draft','saveProject','libraryEdit','libraryPin'].contains(method)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });

}
