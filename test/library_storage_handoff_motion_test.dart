// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (mode,reduced,power,desktop) in [
    ('Full',false,false,false),('Full',false,true,true),
    ('Full',true,false,false),('Off',false,false,false),
    ('Minimal',false,false,true),('Adaptive',false,false,false),
    ('Adaptive',false,true,true),
  ])testWidgets('Library Storage opens one surface at a time ($mode,$reduced,$power,$desktop)',(tester)async{
    if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,desktop?const Size(980,680):const Size(390,844),scale:power?2:1);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    final writes=<String>[];
    int reads=0;
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':power?'Light':'Dark',
          'animationMode':mode,if(power)'renderBudget':'Power saving',
          if(power)'constrained':true,if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'projects':return [['a',1700000000000,f.png,100,1],['b',1699990000000,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{'a':{'name':'Sunflower study'},'b':{'name':'Ocean study'}},'photos':[],'trash':[]});
        case 'list':return [];
        case 'libraryStorage':reads++;return {'Projects':2097152,'Favourites':1048576,'Sent':524288,'Cache':0,'invalid':'ignored'};
        case 'libraryTrash':case 'libraryPurge':case 'libraryPin':case 'projectTags':case 'removeProject':case 'saveProject':writes.add(call.method);return true;
        case 'libraryBrowse':return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byTooltip(desktop?'Manage library (Ctrl+L)':'Manage library'));
    final photo=find.byKey(const ValueKey('record-project/a'));
    expect(photo,findsOneWidget);final rect=tester.getRect(photo);
    final menu=find.byTooltip('Project options');
    final body=find.text('Shared images count in each collection.',skipOffstage:false);
    final page=find.byType(app.Workspace,skipOffstage:false);
    final animate=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_STORAGE_CAPTURE'];
      if(dir==null||mode!='Full'||reduced)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${desktop?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Future<ModalRoute<dynamic>> openMenu()async{
      await tap(menu);
      final checked=find.byType(CheckedPopupMenuItem<String>);
      expect(checked,findsOneWidget);
      expect(tester.widget<CheckedPopupMenuItem<String>>(checked).checked,isFalse);
      return ModalRoute.of(tester.element(find.text('Storage')))!;
    }
    final popup=await openMenu();
    bool popupClosed=false;popup.completed.then((_)=>popupClosed=true);
    await capture('menu');
    await tester.tap(find.text('Storage'));await tester.pump();
    bool overlap=false;
    for(int i=0;i<40;i++){
      if(!popupClosed&&body.evaluate().isNotEmpty)overlap=true;
      if(i==3)await capture('menu-exit');
      if(popupClosed&&body.evaluate().isNotEmpty)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    expect(body,findsOneWidget);expect(reads,1);
    final sheet=ModalRoute.of(tester.element(body))!;
    final summary=find.byKey(const ValueKey('windows-library-storage-summary'));
    if(desktop){
      expect(summary,findsOneWidget);
      expect(tester.getSize(summary).width,lessThanOrEqualTo(460));
      for(final (key,value) in [('Projects','2.0 MB'),('Favourites','1.0 MB'),('Sent','0.5 MB'),('Cache','0.0 MB')]){
        final row=find.byKey(ValueKey('windows-storage-row-$key'));
        await tester.ensureVisible(row);await tester.pumpAndSettle();
        // The existing Windows language layer calls Sent 'Exported'.
        final label=find.descendant(of:row,matching:find.text(key=='Sent'?'Exported':key));
        final size=find.descendant(of:row,matching:find.text(value));
        expect(label,findsOneWidget);expect(size,findsOneWidget);
        if(power){
          expect(tester.getTopLeft(size).dy,greaterThan(tester.getBottomLeft(label).dy));
        }else{
          expect(tester.getCenter(size).dy,closeTo(tester.getCenter(label).dy,1));
          expect(tester.getTopRight(size).dx,closeTo(tester.getTopRight(row).dx,1));
        }
      }
      expect(find.byKey(const ValueKey('windows-storage-row-invalid')),findsNothing);
      if(!power){
        tester.view.physicalSize=const Size(560,680);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        final row=find.byKey(const ValueKey('windows-storage-row-Projects'));
        await tester.ensureVisible(row);await tester.pumpAndSettle();
        final label=find.descendant(of:row,matching:find.text('Projects'));
        final value=find.descendant(of:row,matching:find.text('2.0 MB'));
        expect(tester.getTopLeft(value).dy,greaterThan(tester.getBottomLeft(label).dy));
        expect(tester.takeException(),isNull);
        tester.view.physicalSize=const Size(980,680);
        tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
      }

      final close=find.descendant(of:summary,matching:find.widgetWithText(TextButton,'Close'));
      await tester.ensureVisible(close);await tester.pumpAndSettle();
      expect(close.hitTestable(),findsOneWidget);
    }else{
      expect(summary,findsNothing);
      final row=find.byKey(const ValueKey('android-storage-row-Projects'));
      final label=find.descendant(of:row,matching:find.text('Projects'));
      final value=find.descendant(of:row,matching:find.text('2.0 MB'));
      await tester.ensureVisible(row);await tester.pumpAndSettle();
      expect(tester.getCenter(value).dy,closeTo(tester.getCenter(label).dy,1));
      if(mode=='Full'&&!reduced){
        tester.view.physicalSize=const Size(320,780);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        await tester.ensureVisible(row);await tester.pumpAndSettle();
        expect(tester.getTopLeft(value).dy,greaterThanOrEqualTo(tester.getBottomLeft(label).dy));
        expect(tester.getRect(value).right,lessThanOrEqualTo(tester.getRect(row).right));
        expect(find.byKey(const ValueKey('android-storage-row-invalid')),findsNothing);
        expect(tester.takeException(),isNull);
        tester.view.physicalSize=const Size(390,844);
        tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
        expect(tester.getCenter(value).dy,closeTo(tester.getCenter(label).dy,1));
      }
    }
    bool sheetClosed=false;sheet.completed.then((_)=>sheetClosed=true);
    await capture('sheet');
    final go=find.ancestor(of:find.text('Photo library'),matching:find.byWidgetPredicate((w)=>w is FilledButton));
    await tester.ensureVisible(go);await tester.pumpAndSettle();
    expect(go.hitTestable(),findsOneWidget);
    await tester.tap(go);await tester.pump();
    bool sheetOverlap=false;
    for(int i=0;i<45;i++){
      if(!sheetClosed&&page.evaluate().isNotEmpty)sheetOverlap=true;
      if(i==3)await capture('sheet-exit');
      if(sheetClosed&&page.evaluate().isNotEmpty)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    print('STORAGE HANDOFF $mode reduced=$reduced desktop=$desktop popup=${popup.transitionDuration} menuOverlap=$overlap sheetOverlap=$sheetOverlap');
    expect(overlap,isFalse,reason:'Storage sheet must not mount before the popup exits');
    expect(sheetOverlap,isFalse,reason:'Storage settings must not mount over the exiting sheet');
    expect(popupClosed&&sheetClosed,isTrue);
    expect(popup.transitionDuration,animate?const Duration(milliseconds:140):Duration.zero);
    if(desktop){
      expect(sheet,isA<DialogRoute>());
      expect(sheet.transitionDuration,animate?const Duration(milliseconds:150):Duration.zero);
      expect(sheet.reverseTransitionDuration,sheet.transitionDuration);
    }else{
    expect((sheet as ModalBottomSheetRoute).sheetAnimationStyle?.duration,animate?const Duration(milliseconds:180):Duration.zero);
    expect(sheet.sheetAnimationStyle?.reverseDuration,animate?const Duration(milliseconds:140):Duration.zero);
    }
    expect(page,findsOneWidget);
    expect(tester.widget<app.Workspace>(page).storageOnly,isTrue);
    expect(tester.widget<app.Workspace>(page).initialCategory,'library');
    expect(ModalRoute.of(tester.element(page))!.transitionDuration,animate?const Duration(milliseconds:240):Duration.zero);
    // The same storage component from Settings uses the shared policy,
    // but does not add a redundant shortcut to its own page.
    final storageRow=find.descendant(of:page,matching:find.widgetWithText(ListTile,'Storage'));
    if(storageRow.evaluate().isEmpty){
      await tester.scrollUntilVisible(storageRow,180,scrollable:find.descendant(of:page,matching:find.byType(Scrollable)).first);
    }
    await tester.ensureVisible(storageRow);await tester.pumpAndSettle();
    expect(storageRow.hitTestable(),findsOneWidget);await tester.tap(storageRow);
    // Settings keeps its underlying loading indicator active until the
    // read-only sheet is dismissed; sample the actual route, not its ticker.
    await tester.pump();await tester.pump(const Duration(milliseconds:300));
    expect(body,findsOneWidget);
    final ownSheet=ModalRoute.of(tester.element(body))!;
    if(desktop){
      expect(ownSheet,isA<DialogRoute>());
      expect(ownSheet.transitionDuration,sheet.transitionDuration);
    }else{
      expect((ownSheet as ModalBottomSheetRoute).sheetAnimationStyle?.duration,animate?const Duration(milliseconds:180):Duration.zero);
    }
    expect(find.descendant(of:desktop?find.byKey(const ValueKey('windows-tool-dialog')):find.byType(BottomSheet),matching:find.text('Photo library')),findsNothing);
    if(desktop){
      final close=find.descendant(of:summary,matching:find.widgetWithText(TextButton,'Close'));
      await tester.ensureVisible(close);await tester.pump();await tester.tap(close);
    }else{await tester.binding.handlePopRoute();}
    await tester.pumpAndSettle();expect(body,findsNothing);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(photo,findsOneWidget);expect(tester.getRect(photo),rect);
    await openMenu();await tester.tap(find.text('Storage'));await tester.pumpAndSettle();
    expect(body,findsOneWidget);await tester.binding.handlePopRoute();await tester.pumpAndSettle();expect(body,findsNothing);
    expect(reads,3);expect(writes,isEmpty);
    if(animate){
      await openMenu();await tester.tap(find.text('Storage'));await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
      expect(body,findsNothing,reason:'Do not open a delayed sheet after leaving the app');
      final options=find.byWidgetPredicate((w)=>w is PopupMenuButton<String>&&w.tooltip=='Project options');
      expect(tester.widget<PopupMenuButton<String>>(options).enabled,isTrue);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
