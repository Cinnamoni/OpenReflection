// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final rtl in [false,true]){
    testWidgets('Windows stack keyboard navigation scrolls and returns to the cover (rtl=$rtl)', (tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      f.size(tester,const Size(1150,680),scale:1.5);
      addTearDown(()=>app.selectAppLanguage('en'));
      f.mock(code:rtl?'ar':'en',count:40,animationMode:'Off',libraryIndex:jsonEncode({
        'tags':{},'trash':[],'photos':[],
        'stacks':{'0':[['project/a','project/b',for(int i=2;i<40;i++)'project/p$i']]},
      }));
      app.main();await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('windows-home-library')));await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('windows-home-library')));await tester.pumpAndSettle();
      Future<void> key(LogicalKeyboardKey k)async{
        await tester.sendKeyEvent(k);await tester.pumpAndSettle();
      }
      final cover=find.byKey(const ValueKey('record-project/a'));
      final before=tester.getRect(cover);
      await key(rtl?LogicalKeyboardKey.arrowLeft:LogicalKeyboardKey.arrowRight);
      await key(LogicalKeyboardKey.enter);
      final folder=find.byKey(const ValueKey('stack-folder'));
      expect(tester.getSize(folder).width,greaterThan(460));
      expect(FocusManager.instance.primaryFocus?.debugLabel,'Stack artwork 0');
      await key(rtl?LogicalKeyboardKey.arrowLeft:LogicalKeyboardKey.arrowRight);
      expect(FocusManager.instance.primaryFocus?.debugLabel,'Stack artwork 1');
      await key(LogicalKeyboardKey.end);
      expect(find.byKey(const ValueKey('stack-item-project/p39')).hitTestable(),findsOneWidget);
      expect(FocusManager.instance.primaryFocus?.debugLabel,'Stack artwork 39');
      await key(LogicalKeyboardKey.home);
      expect(FocusManager.instance.primaryFocus?.debugLabel,'Stack artwork 0');
      await key(LogicalKeyboardKey.escape);
      expect(folder,findsNothing);
      expect(tester.getRect(cover),before);
      await key(LogicalKeyboardKey.enter);
      expect(folder,findsOneWidget);
      tester.view.physicalSize=const Size(790,520);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      expect(tester.getSize(folder).width,lessThan(790));
      await key(LogicalKeyboardKey.contextMenu);
      expect(find.text(app.tr('Unstack')),findsOneWidget);
      await key(LogicalKeyboardKey.escape);
      expect(find.text(app.tr('Unstack')),findsNothing);
      expect(folder,findsOneWidget);
      await key(LogicalKeyboardKey.end);
      expect(find.byKey(const ValueKey('stack-item-project/p39')).hitTestable(),findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }
  testWidgets('A large stack scrolls at 200% text without moving the Library', (tester)async{
    f.size(tester,const Size(320,700),scale:2);
    f.mock(code:'en',count:20,animationMode:'Off',libraryIndex:jsonEncode({
      'tags':{'a':{'name':'Sunflower study'}},'trash':[],'photos':[],
      'stacks':{'0':[['project/a','project/b',for(int i=2;i<20;i++)'project/p$i']]},
    }));
    final semantics=tester.ensureSemantics();
    try{
      app.main();await tester.pumpAndSettle();
      final launch=find.byKey(const ValueKey('home-library-heading-action'));
      final vertical=find.descendant(of:find.byKey(const ValueKey('home-dashboard')),
        matching:find.byType(Scrollable)).first;
      if(launch.evaluate().isEmpty)await tester.scrollUntilVisible(launch,120,scrollable:vertical);
      await tester.ensureVisible(launch);await tester.pumpAndSettle();
      await tester.tap(launch);await tester.pumpAndSettle();
      final cover=find.byKey(const ValueKey('record-project/a'));
      final before=tester.getRect(cover);
      await tester.tap(cover);await tester.pumpAndSettle();
      final grid=find.byKey(const ValueKey('stack-folder-grid'));
      final first=find.byKey(const ValueKey('stack-item-project/a'));
      expect(tester.getSemantics(first).label,contains('Sunflower study'));
      final menu=find.byKey(const ValueKey('stack-options-project/a'));
      expect(tester.getSize(menu),const Size.square(48));
      final last=find.byKey(const ValueKey('stack-item-project/p19'));
      await tester.scrollUntilVisible(last,180,scrollable:find.descendant(of:grid,matching:find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      expect(last.hitTestable(),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(grid,findsNothing);
      expect(tester.getRect(cover),before);
      await tester.pumpWidget(const SizedBox.shrink());
    }finally{semantics.dispose();}
  });
  for(final desktop in [true,false]){
    for(final variants in [false,true]){
    final scenario=variants?'Choose and delete only one Variation':'Drag onto a photo, expand, reopen and unstack';
    testWidgets('$scenario ($desktop)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      addTearDown(()=>app.selectAppLanguage('en'));
      f.size(tester,desktop?const Size(1280,800):const Size(390,844));
      Map stacks={};
      final deleted=<String>[],prepared=<String>[];
      final moves=<Map>[];
      final browse=<Map>[];
      final tags={
        'p1':{'name':'Alpha proof','album':'Field studies'},
        'p2':{'name':'Bravo proof','album':'Field studies'},
        'p3':{'name':'Gamma proof','album':'Night scenes'},
      };
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{

        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':'en','projectTags':jsonEncode(tags)};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'projects':return [
            for(var i=1;i<=3;i++)if(!deleted.contains('p$i'))['p$i',1700000000000+i,f.png,1048576,1],
          ];
          case 'list':return [];
          case 'desktopBatchQueue':return null;
          case 'libraryStacks':stacks=jsonDecode(call.arguments as String);return true;
          case 'projectThumb':case 'homeOriginal':return f.png;
          case 'libraryEdit':prepared.add(call.arguments as String);return jsonEncode(app.editorDefaults(1));
          case 'libraryTrash':deleted.add(call.arguments['id'] as String);return 'undo';
          case 'libraryIndex':return jsonEncode({'stacks':stacks,
            if(variants)'originals':{'p2':'p3','p3':'p3'},'tags':tags,'trash':[
            {'kind':'project','id':'d1','token':'deleted-proof','date':1700000000100,
              'tags':{'name':'Deleted proof'},'size':100},
          ],'photos':[
            for(var i=1;i<=3;i++){'kind':'sent','id':'s$i','project':'p$i','date':1700000000010+i,
              'hash':'sent-$i','size':1048576},
            {'kind':'favorite','id':'f1','project':'p3','date':1700000000020,
              'hash':'favorite-1','size':100},
          ],'browse':{'2':{'order':'Name','filters':{'Sent':'Sent'}}}});
          case 'libraryAlbum':moves.add(call.arguments as Map);return true;
          case 'thumb':return f.png;
          case 'libraryBrowse':browse.add(jsonDecode(call.arguments as String) as Map);return true;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      final entry=desktop?find.byKey(const ValueKey('windows-home-library')):find.byTooltip('Manage library');
      await tester.tap(entry);await tester.pumpAndSettle();

      Finder record(int i)=>find.byKey(ValueKey('record-project/p$i'));
      if(variants){
        expect(record(1),findsOneWidget);
        expect(record(2),findsNothing);
        expect(record(3),findsOneWidget);
        await tester.tap(record(3));await tester.pumpAndSettle();
        expect(find.text('Variations'),findsOneWidget);
        expect(find.byKey(const ValueKey('variation-project/p3')),findsOneWidget);
        expect(prepared,isEmpty);
        await tester.tap(find.byKey(const ValueKey('variation-project/p2')));
        await tester.pumpAndSettle();
        expect(prepared,['p2']);
        expect(find.text('Edit'),findsWidgets);
        expect(find.text('Preview'),findsWidgets);
        await tester.drag(find.text('Preview').last,const Offset(0,-420));await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Delete').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete').last);await tester.pumpAndSettle();
        expect(deleted,isEmpty);
        await tester.tap(find.widgetWithText(FilledButton,'Delete').last);await tester.pumpAndSettle();
        expect(deleted,['p2']);
        expect(record(3),findsOneWidget);
        expect(record(1),findsOneWidget);
        expect(find.byTooltip('Variations'),findsNothing);
      }else{
      final badge=find.byKey(const ValueKey('stack-project/p2'));
      Future<void> drop(int source)async{
        final start=tester.getCenter(record(source)),end=tester.getCenter(record(2));
        final drag=await tester.startGesture(start,kind:desktop?PointerDeviceKind.mouse:PointerDeviceKind.touch);
        await drag.moveTo(Offset.lerp(start,end,.4)!);
        await tester.pump();
        await drag.moveTo(end);
        await tester.pump();
        expect(find.text('Stack images'),findsOneWidget);
        await drag.up();await tester.pumpAndSettle();
      }
      await drop(3);
      expect(stacks,{'0':[['project/p2','project/p3']]});
      expect(moves,isEmpty);
      expect(record(3),findsNothing);
      expect(badge,findsOneWidget);
      await tester.enterText(find.byType(TextField),'Gamma');
      await tester.pumpAndSettle();
      expect(record(3),findsOneWidget);
      expect(record(2),findsNothing);
      await tester.enterText(find.byType(TextField),'');
      await tester.pumpAndSettle();
      await drop(1);
      expect(stacks,{'0':[['project/p2','project/p3','project/p1']]});
      await tester.tap(record(2));await tester.pumpAndSettle();
      expect(record(3),findsNothing);
      expect(find.byKey(const ValueKey('stack-item-project/p3')),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(badge,findsOneWidget);
      await tester.pageBack();await tester.pumpAndSettle();
      await tester.tap(entry);await tester.pumpAndSettle();
      expect(record(3),findsNothing);
      await tester.tap(badge);await tester.pumpAndSettle();
      Future<void> choose(int member,String action)async{
        if(find.byKey(const ValueKey('stack-folder')).evaluate().isEmpty){
          await tester.tap(badge);await tester.pumpAndSettle();
        }
        if(desktop&&member==1){
          await tester.tap(find.byKey(ValueKey('stack-item-project/p$member')),buttons:kSecondaryMouseButton,
            kind:PointerDeviceKind.mouse);
        }else{
          await tester.tap(find.byKey(ValueKey('stack-options-project/p$member')));
        }
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(action));
        await tester.tap(find.text(action));await tester.pumpAndSettle();
      }
      await choose(1,'Remove from stack');
      expect(stacks,{'0':[['project/p2','project/p3']]});
      expect(record(1),findsOneWidget);
      await choose(3,'Unstack');
      expect(stacks,{'0':[]});
      expect(badge,findsNothing);
      expect(record(3),findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
      await tester.pumpAndSettle();
    });
    }
  }
}
